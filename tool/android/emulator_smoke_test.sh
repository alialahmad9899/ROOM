#!/usr/bin/env bash
set -Eeuo pipefail

PACKAGE_NAME="com.orbitai.app"
DATABASE_NAME="orbit_ai.db"
DEBUG_APK="build/app/outputs/flutter-apk/app-debug.apk"
SMOKE_APK="$RUNNER_TEMP/orbit-ai-release/app-release-x64-smoke.apk"
DIAG_DIR="$RUNNER_TEMP/orbit-ai-emulator-diagnostics"
STARTUP_TIMEOUT_SECONDS=120
POLL_INTERVAL_SECONDS=3
mkdir -p "$DIAG_DIR"

collect_diagnostics() {
  adb logcat -d -v time > "$DIAG_DIR/logcat.txt" 2>&1 || true
  adb shell dumpsys activity activities > "$DIAG_DIR/activities.txt" 2>&1 || true
  adb shell dumpsys package "$PACKAGE_NAME" > "$DIAG_DIR/package.txt" 2>&1 || true
  adb shell run-as "$PACKAGE_NAME" ls -laR . > "$DIAG_DIR/app-files.txt" 2>&1 || true
  adb shell screencap -p /sdcard/orbit-ai-smoke-failure.png >/dev/null 2>&1 || true
  adb pull /sdcard/orbit-ai-smoke-failure.png "$DIAG_DIR/screen.png" >/dev/null 2>&1 || true
}

on_exit() {
  status=$?
  if [[ "$status" -ne 0 ]]; then
    echo "Collecting emulator diagnostics..."
    collect_diagnostics
  fi
  exit "$status"
}
trap on_exit EXIT

echo "Connected Android devices:"
adb devices -l
adb wait-for-device

if [[ ! -s "$DEBUG_APK" || ! -s "$SMOKE_APK" ]]; then
  echo "Debug APK or signed x86_64 Release smoke APK was not found or is empty."
  exit 1
fi

echo "Stage 1/2: installing Debug APK for direct SQLite integrity inspection..."
adb install -r "$DEBUG_APK"

echo "Clearing old log entries and launching ORBIT AI Debug..."
adb logcat -c
adb shell monkey -p "$PACKAGE_NAME" 1

echo "Waiting up to ${STARTUP_TIMEOUT_SECONDS}s for Flutter startup and SQLite initialization..."
elapsed=0
database_path=""
app_pid=""
while (( elapsed < STARTUP_TIMEOUT_SECONDS )); do
  startup_error="$(adb logcat -d -v time | grep -F 'ORBIT_AI_STARTUP_FAILURE:' || true)"
  if [[ -n "$startup_error" ]]; then
    echo "ORBIT AI reported a startup failure:"
    printf '%s\n' "$startup_error"
    adb logcat -d -v time | grep -F -A 12 'ORBIT_AI_STARTUP_FAILURE:' || true
    exit 1
  fi

  startup_ready="$(adb logcat -d -v time | grep -F 'ORBIT_AI_STARTUP_READY:' || true)"
  app_pid="$(adb shell pidof "$PACKAGE_NAME" | tr -d '\r' | xargs || true)"

  # A database file can appear before sqflite finishes onCreate/onUpgrade and
  # sets PRAGMA user_version. Wait for the app's post-open readiness marker.
  if [[ -n "$startup_ready" && -n "$app_pid" ]]; then
    for candidate in "databases/$DATABASE_NAME" "app_flutter/$DATABASE_NAME"; do
      if adb shell run-as "$PACKAGE_NAME" test -f "$candidate"; then
        database_path="$candidate"
        break
      fi
    done
    if [[ -n "$database_path" ]]; then
      echo "ORBIT AI reported database startup readiness."
      break
    fi
  fi

  sleep "$POLL_INTERVAL_SECONDS"
  elapsed=$((elapsed + POLL_INTERVAL_SECONDS))
  echo "Startup still in progress (${elapsed}s elapsed)..."
done

if [[ -z "$app_pid" ]]; then
  echo "ORBIT AI process did not remain alive after launch."
  adb logcat -d -v time -s AndroidRuntime:E flutter:E
  exit 1
fi
echo "ORBIT AI process is alive: $app_pid"

if [[ -z "$database_path" ]]; then
  echo "ORBIT AI did not report completed database initialization within ${STARTUP_TIMEOUT_SECONDS}s."
  adb logcat -d -v time | grep -E -i 'flutter|sqflite|sqlite|orbit_ai|exception|fatal' | tail -n 160 || true
  adb shell run-as "$PACKAGE_NAME" find . -name "$DATABASE_NAME" -type f -print || true
  exit 1
fi

adb shell run-as "$PACKAGE_NAME" ls -l "$database_path"
echo "SQLite database exists: $database_path"

# Stop the debug app cleanly before inspecting a stable copy of its database.
adb shell am force-stop "$PACKAGE_NAME"
DB_DIAG_DIR="$DIAG_DIR/database-check"
mkdir -p "$DB_DIAG_DIR"
DB_COPY="$DB_DIAG_DIR/$DATABASE_NAME"
adb exec-out run-as "$PACKAGE_NAME" cat "$database_path" > "$DB_COPY"
WAL_COPY="${DB_COPY}-wal"
adb exec-out run-as "$PACKAGE_NAME" cat "${database_path}-wal" \
  > "$WAL_COPY" 2>/dev/null || rm -f "$WAL_COPY"

python - "$DB_COPY" <<'PY'
import sqlite3
import sys

database_path = sys.argv[1]
connection = sqlite3.connect(database_path)
try:
    integrity = connection.execute("PRAGMA integrity_check").fetchone()[0]
    if integrity != "ok":
        raise SystemExit(f"SQLite integrity_check failed: {integrity}")

    version = connection.execute("PRAGMA user_version").fetchone()[0]
    if version != 7:
        raise SystemExit(f"Expected SQLite schema v7, found v{version}")

    tables = {
        row[0]
        for row in connection.execute(
            "SELECT name FROM sqlite_master WHERE type = 'table'"
        )
    }
    required_tables = {
        "market_candles",
        "market_sync_state",
        "strategy_candidates",
        "strategy_candidate_events",
        "market_latest_quotes",
    }
    missing_tables = required_tables - tables
    if missing_tables:
        raise SystemExit(f"Required SQLite tables missing: {sorted(missing_tables)}")

    def primary_key_columns(table_name):
        rows = connection.execute(f"PRAGMA table_info({table_name})").fetchall()
        return [
            row[1]
            for row in sorted(rows, key=lambda row: row[5])
            if row[5] > 0
        ]

    expected_candle_key = [
        "instrument_id",
        "source_id",
        "interval_code",
        "open_time_ms",
    ]
    expected_cursor_key = [
        "instrument_id",
        "source_id",
        "interval_code",
    ]
    if primary_key_columns("market_candles") != expected_candle_key:
        raise SystemExit("market_candles primary key does not match SQLite v4")
    if primary_key_columns("market_sync_state") != expected_cursor_key:
        raise SystemExit("market_sync_state primary key does not match SQLite v6")
    if primary_key_columns("strategy_candidates") != ["candidate_id"]:
        raise SystemExit("strategy_candidates primary key does not match SQLite v6")
    if primary_key_columns("strategy_candidate_events") != ["event_id"]:
        raise SystemExit("strategy_candidate_events primary key does not match SQLite v6")
    if primary_key_columns("market_latest_quotes") != [
        "instrument_id",
        "source_id",
    ]:
        raise SystemExit("market_latest_quotes primary key is invalid")
    quote_columns = {
        row[1] for row in connection.execute("PRAGMA table_info(market_latest_quotes)")
    }
    required_quote_columns = {
        "symbol",
        "bid",
        "ask",
        "as_of_ms",
        "received_at_ms",
        "is_live",
    }
    missing_quote_columns = required_quote_columns - quote_columns
    if missing_quote_columns:
        raise SystemExit(f"market_latest_quotes columns missing: {sorted(missing_quote_columns)}")
    candidate_columns = {
        row[1] for row in connection.execute("PRAGMA table_info(strategy_candidates)")
    }
    required_candidate_columns = {
        "entry_reached_at_ms",
        "outcome_status",
        "entry_zone_lower_bound",
        "entry_zone_upper_bound",
    }
    missing_candidate_columns = required_candidate_columns - candidate_columns
    if missing_candidate_columns:
        raise SystemExit(
            f"SQLite v6 candidate columns missing: {sorted(missing_candidate_columns)}"
        )

    candle_count = connection.execute(
        "SELECT COUNT(*) FROM market_candles"
    ).fetchone()[0]
    print(
        "SQLite smoke check passed: schema v7, integrity ok, "
        f"{candle_count} persisted candle rows."
    )
finally:
    connection.close()
PY

runtime_log="$(adb logcat -d -v time)"
app_crash="$(grep -B 8 -A 20 -F "Process: $PACKAGE_NAME" <<<"$runtime_log" || true)"
if grep -q "FATAL EXCEPTION" <<<"$app_crash"; then
  echo "A fatal Android exception was recorded for ORBIT AI:"
  printf '%s\n' "$app_crash"
  exit 1
fi

echo "Stage 2/2: replacing Debug with the signed x86_64 Release APK..."
adb shell am force-stop "$PACKAGE_NAME"
adb uninstall "$PACKAGE_NAME"
adb install -r "$SMOKE_APK"
adb logcat -c
adb shell monkey -p "$PACKAGE_NAME" 1

release_elapsed=0
release_pid=""
release_ready=""
while (( release_elapsed < STARTUP_TIMEOUT_SECONDS )); do
  release_error="$(adb logcat -d -v time | grep -F 'ORBIT_AI_STARTUP_FAILURE:' || true)"
  if [[ -n "$release_error" ]]; then
    echo "ORBIT AI Release reported a startup failure:"
    printf '%s\n' "$release_error"
    adb logcat -d -v time | grep -F -A 12 'ORBIT_AI_STARTUP_FAILURE:' || true
    exit 1
  fi

  release_ready="$(adb logcat -d -v time | grep -F 'ORBIT_AI_STARTUP_READY: sqlite_version=7' || true)"
  release_pid="$(adb shell pidof "$PACKAGE_NAME" | tr -d '\r' | xargs || true)"
  if [[ -n "$release_ready" && -n "$release_pid" ]]; then
    break
  fi

  sleep "$POLL_INTERVAL_SECONDS"
  release_elapsed=$((release_elapsed + POLL_INTERVAL_SECONDS))
  echo "Release startup still in progress (${release_elapsed}s elapsed)..."
done

if [[ -z "$release_pid" || -z "$release_ready" ]]; then
  echo "Signed Release APK did not reach the SQLite v6 startup-ready marker."
  adb logcat -d -v time | grep -E -i 'flutter|sqflite|sqlite|orbit_ai|exception|fatal' | tail -n 160 || true
  exit 1
fi

sleep 8
release_pid_after="$(adb shell pidof "$PACKAGE_NAME" | tr -d '\r' | xargs || true)"
if [[ -z "$release_pid_after" ]]; then
  echo "ORBIT AI Release process exited shortly after startup."
  exit 1
fi

runtime_log="$(adb logcat -d -v time)"
release_crash="$(grep -B 8 -A 20 -F "Process: $PACKAGE_NAME" <<<"$runtime_log" || true)"
if grep -q "FATAL EXCEPTION" <<<"$release_crash"; then
  echo "A fatal Android exception was recorded for ORBIT AI Release:"
  printf '%s\n' "$release_crash"
  exit 1
fi

echo "ORBIT AI Debug SQLite integrity check and signed Release x86_64 startup both passed."

#!/usr/bin/env bash
set -Eeuo pipefail

PACKAGE_NAME="com.orbitai.app"
DATABASE_NAME="orbit_ai.db"
DEBUG_APK="build/app/outputs/flutter-apk/app-debug.apk"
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

echo "Installing debug APK..."
adb install -r "$DEBUG_APK"

echo "Clearing old log entries and launching ORBIT AI..."
adb logcat -c
adb shell monkey -p "$PACKAGE_NAME" 1

echo "Waiting up to ${STARTUP_TIMEOUT_SECONDS}s for Flutter startup and SQLite initialization..."
elapsed=0
database_path=""
while (( elapsed < STARTUP_TIMEOUT_SECONDS )); do
  startup_error="$(adb logcat -d -v time | grep -F 'ORBIT_AI_STARTUP_FAILURE:' || true)"
  if [[ -n "$startup_error" ]]; then
    echo "ORBIT AI reported a startup failure:"
    printf '%s\n' "$startup_error"
    adb logcat -d -v time | grep -F -A 12 'ORBIT_AI_STARTUP_FAILURE:' || true
    exit 1
  fi

  app_pid="$(adb shell pidof "$PACKAGE_NAME" | tr -d '\r' | xargs || true)"
  if [[ -n "$app_pid" ]]; then
    for candidate in "databases/$DATABASE_NAME" "app_flutter/$DATABASE_NAME"; do
      if adb shell run-as "$PACKAGE_NAME" test -f "$candidate"; then
        database_path="$candidate"
        break
      fi
    done
  fi

  if [[ -n "$database_path" ]]; then
    break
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
  echo "SQLite database was not created within ${STARTUP_TIMEOUT_SECONDS}s."
  adb logcat -d -v time | grep -E -i 'flutter|sqflite|sqlite|orbit_ai|exception|fatal' | tail -n 160 || true
  adb shell run-as "$PACKAGE_NAME" find . -name "$DATABASE_NAME" -type f -print || true
  exit 1
fi

adb shell run-as "$PACKAGE_NAME" ls -l "$database_path"
echo "SQLite database exists: $database_path"

runtime_log="$(adb logcat -d -v time)"
app_crash="$(grep -B 8 -A 20 -F "Process: $PACKAGE_NAME" <<<"$runtime_log" || true)"
if grep -q "FATAL EXCEPTION" <<<"$app_crash"; then
  echo "A fatal Android exception was recorded for ORBIT AI:"
  printf '%s\n' "$app_crash"
  exit 1
fi

echo "ORBIT AI Android emulator smoke test passed."

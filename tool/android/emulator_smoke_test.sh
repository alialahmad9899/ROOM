#!/usr/bin/env bash
set -Eeuo pipefail

PACKAGE_NAME="com.orbitai.app"
DATABASE_NAME="orbit_ai.db"
DEBUG_APK="build/app/outputs/flutter-apk/app-debug.apk"

echo "Connected Android devices:"
adb devices -l
adb wait-for-device

echo "Installing debug APK..."
adb install -r "$DEBUG_APK"

echo "Launching ORBIT AI..."
adb shell monkey -p "$PACKAGE_NAME" 1
sleep 12

app_pid="$(adb shell pidof "$PACKAGE_NAME" | tr -d '\r' | xargs || true)"
if [[ -z "$app_pid" ]]; then
  echo "ORBIT AI process did not remain alive after launch."
  adb logcat -d -v time -s AndroidRuntime:E flutter:E
  exit 1
fi
echo "ORBIT AI process is alive: $app_pid"

echo "Checking private application data..."
adb shell run-as "$PACKAGE_NAME" ls -la

database_path="$(
  adb shell run-as "$PACKAGE_NAME" find . -name "$DATABASE_NAME" -type f -print -quit \
    | tr -d '\r'
)"
if [[ -z "$database_path" ]]; then
  echo "Database $DATABASE_NAME was not created."
  adb shell run-as "$PACKAGE_NAME" find . -maxdepth 4 -type f
  adb logcat -d -v time -s AndroidRuntime:E flutter:E SQLiteLog:W
  exit 1
fi

adb shell run-as "$PACKAGE_NAME" test -f "$database_path"
echo "SQLite database exists: $database_path"

runtime_log="$(adb logcat -d -v time -s AndroidRuntime:E)"
if grep -q "FATAL EXCEPTION" <<<"$runtime_log"; then
  echo "A fatal Android exception was recorded:"
  printf '%s\n' "$runtime_log"
  exit 1
fi

echo "ORBIT AI Android emulator smoke test passed."

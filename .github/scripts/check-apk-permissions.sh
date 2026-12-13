#!/usr/bin/env bash
# Fails if the APK asks for the internet permission (or other permissions
# this app has no business having). Run from anywhere: check-apk-permissions.sh app.apk
set -euo pipefail
apk="$1"
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
aapt2=$(ls -d "$sdk"/build-tools/*/aapt2 2>/dev/null | sort -V | tail -n 1)
if [ -z "$aapt2" ]; then
  echo "::error::aapt2 not found under $sdk/build-tools"
  exit 1
fi
perms=$("$aapt2" dump permissions "$apk")
echo "Permissions requested by $(basename "$apk"):"
echo "$perms"
forbidden='android.permission.(INTERNET|ACCESS_NETWORK_STATE|ACCESS_WIFI_STATE|READ_CONTACTS|ACCESS_FINE_LOCATION|ACCESS_COARSE_LOCATION|RECORD_AUDIO|CAMERA|READ_PHONE_STATE)'
if echo "$perms" | grep -Eq "$forbidden"; then
  echo "::error::The APK requests a permission it must not have (see above)."
  exit 1
fi
echo "OK: no internet or personal-data permissions."

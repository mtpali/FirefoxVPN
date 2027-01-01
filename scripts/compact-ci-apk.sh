#!/usr/bin/env bash
# Only process this workflow's disposable debug-key builds. Keep externally
# signed APKs intact. Recompress before signing and verify identical contents.
set -euo pipefail
apk="$1"
if [[ -f app/android/key.properties ]]; then exit 0; fi
sdk="$(find "$ANDROID_HOME/build-tools" -type f -name apksigner | sort -V | tail -n 1)"
align="$(dirname "$sdk")/zipalign"
key="${ANDROID_USER_HOME:-$HOME/.android}/debug.keystore"
if [[ ! -f "$key" ]]; then
  echo "No CI test key found, keeping the APK as built."
  exit 0
fi
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
"$align" -f -z -P 16 4 "$apk" "$work/aligned.apk"
"$sdk" sign --ks "$key" --ks-key-alias androiddebugkey --ks-pass pass:android --key-pass pass:android \
  --v1-signing-enabled false --v2-signing-enabled true --v3-signing-enabled false --v4-signing-enabled false \
  --out "$work/signed.apk" "$work/aligned.apk"
"$align" -c -P 16 4 "$work/signed.apk"
certificate() {
  "$sdk" verify --print-certs "$1" | grep 'certificate SHA-256 digest:'
}
before="$(certificate "$apk")"
after="$(certificate "$work/signed.apk")"
[[ -n "$before" && "$before" == "$after" ]]
python3 - "$apk" "$work/signed.apk" <<'PY'
from zipfile import ZipFile
from sys import argv
with ZipFile(argv[1]) as original, ZipFile(argv[2]) as result:
    assert sorted(original.namelist()) == sorted(result.namelist())
    for name in original.namelist():
        assert original.read(name) == result.read(name), name
PY
old=$(stat -c %s "$apk")
new=$(stat -c %s "$work/signed.apk")
echo "Original APK $old bytes, compressed APK $new bytes"
if (( new < old )); then
  mv "$work/signed.apk" "$apk"
fi

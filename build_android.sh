#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="${TMPDIR:-/tmp}/ah_ai_android_build"
rm -rf "$WORK"
mkdir -p "$WORK"
cd "$WORK"
flutter create --platforms=android --org com.ahai --project-name ah_ai .
cp "$HERE/pubspec.yaml" "$WORK/pubspec.yaml"
cp -R "$HERE/lib/." "$WORK/lib/"
rm -rf "$WORK/test"
python3 - <<'PYCODE'
from pathlib import Path
p = Path("android/app/src/main/AndroidManifest.xml")
s = p.read_text()
needle = '<manifest xmlns:android="http://schemas.android.com/apk/res/android">'
if 'android.permission.INTERNET' not in s:
    s = s.replace(needle, needle + '\n    <uses-permission android:name="android.permission.INTERNET" />')
if 'android.permission.RECORD_AUDIO' not in s:
    s = s.replace(needle, needle + '\n    <uses-permission android:name="android.permission.RECORD_AUDIO" />')
s = s.replace('android:label="ah_ai"', 'android:label="AH AI"')
if 'android:usesCleartextTraffic' not in s:
    s = s.replace('<application', '<application android:usesCleartextTraffic="false"', 1)
p.write_text(s)
PYCODE
# Permit local HTTP only in debug builds; release builds keep cleartext traffic disabled.
mkdir -p android/app/src/debug
cat > android/app/src/debug/AndroidManifest.xml <<'EOF'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application android:usesCleartextTraffic="true" />
</manifest>
EOF
flutter pub get
flutter analyze
flutter build apk --release
mkdir -p "$HERE/build_output"
cp build/app/outputs/flutter-apk/app-release.apk "$HERE/build_output/AH_AI_v0.5.2.apk"
echo "APK created: $HERE/build_output/AH_AI_v0.5.2.apk"

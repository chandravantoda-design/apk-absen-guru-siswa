#!/usr/bin/env bash
# Dijalankan DI DALAM folder proyek (yang berisi android/) setelah "npx cap add android".
# Password TIDAK ditulis di sini; dibaca dari environment (GitHub Secret KS_PASS).
set -euo pipefail
M=android/app/src/main/AndroidManifest.xml
G=android/app/build.gradle
: "${KS_PASS:?KS_PASS belum diset (GitHub Secret)}"
: "${KS_ALIAS:?KS_ALIAS belum diset}"
: "${KS_KEYPASS:?KS_KEYPASS belum diset}"
test -f ../sekolah.jks || { echo "sekolah.jks belum dibuat di root repositori"; exit 1; }

sed -i 's/android:allowBackup="true"/android:allowBackup="false"/' "$M"
sed -i 's|<uses-permission android:name="android.permission.INTERNET" />|<uses-permission android:name="android.permission.INTERNET" />\n    <uses-permission android:name="android.permission.CAMERA" />\n    <uses-feature android:name="android.hardware.camera" android:required="false" />|' "$M"

python3 - "$G" <<'PY'
import re, sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
block = (
    "    signingConfigs {\n"
    "        release {\n"
    "            storeFile file(\"../../../sekolah.jks\")\n"
    "            storePassword System.getenv(\"KS_PASS\")\n"
    "            keyAlias System.getenv(\"KS_ALIAS\")\n"
    "            keyPassword System.getenv(\"KS_KEYPASS\")\n"
    "        }\n"
    "    }\n"
)
assert s.count("buildTypes {") == 1, "buildTypes tidak ditemukan tepat sekali"
s = s.replace("    buildTypes {", block + "    buildTypes {", 1)
i = s.index("buildTypes {")
m = re.search(r"\n(\s*)release \{\n", s[i:])
assert m, "blok release tidak ditemukan"
ins = m.start() + i + len(m.group(0))
s = s[:ins] + m.group(1) + "    signingConfig signingConfigs.release\n" + s[ins:]
open(p, "w", encoding="utf-8").write(s)
print("gradle signing: OK")
PY

grep -q 'android:allowBackup="false"' "$M" && grep -q 'permission.CAMERA' "$M" && grep -q 'signingConfigs.release' "$G" && echo "patch-android: OK"

#!/usr/bin/env bash
# Builds RottiKart.apk with the plain Android SDK tools (no Gradle).
# Usage: android/build.sh [versionCode]   (run from the repository root)
# Signing key: $KEYSTORE (a .jks file, never committed) with password $KS_PASS and alias "rottikart".
set -euo pipefail
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:?Android SDK not found}}"
BT="$SDK/build-tools/$(ls "$SDK/build-tools" | sort -V | tail -1)"
JAR="$SDK/platforms/$(ls "$SDK/platforms" | grep -E '^android-[0-9]+$' | sort -V | tail -1)/android.jar"
VC="${1:-1}"
OUT=android/out
rm -rf "$OUT"; mkdir -p "$OUT/assets" "$OUT/classes" "$OUT/dex"
cp index.html "$OUT/assets/index.html"
"$BT/aapt2" compile --dir android/res -o "$OUT/res.zip"
"$BT/aapt2" link -o "$OUT/base.apk" -I "$JAR" --manifest android/AndroidManifest.xml \
  -A "$OUT/assets" --min-sdk-version 24 --target-sdk-version 34 \
  --version-code "$VC" --version-name "1.$VC" "$OUT/res.zip"
javac -source 8 -target 8 -nowarn -classpath "$JAR" -d "$OUT/classes" $(find android/src -name '*.java')
"$BT/d8" --release --lib "$JAR" --min-api 24 --output "$OUT/dex" $(find "$OUT/classes" -name '*.class')
(cd "$OUT/dex" && zip -q ../base.apk classes.dex)
"$BT/zipalign" -f 4 "$OUT/base.apk" "$OUT/aligned.apk"
"$BT/apksigner" sign --ks "${KEYSTORE:?set KEYSTORE}" --ks-pass env:KS_PASS --key-pass env:KS_PASS \
  --ks-key-alias rottikart --out RottiKart.apk "$OUT/aligned.apk"
"$BT/apksigner" verify --verbose RottiKart.apk | head -4
ls -l RottiKart.apk

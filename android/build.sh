#!/usr/bin/env bash
# Debug-only Android package, no store key or network permission.
set -euo pipefail
cd "$(dirname "$0")/.."
tools=${BUILD_TOOLS:-"${ANDROID_HOME:?}/build-tools/35.0.0"}
api=${ANDROID_JAR:-"${ANDROID_HOME:?}/platforms/android-35/android.jar"}
key=${DEBUG_KEY:-"$HOME/.android/nessie-debug.keystore"}
npm run build
out="$(mktemp -d "$PWD/dist/apk.XXXXXX")"
mkdir -p "$out"/{classes,assets} "$(dirname "$key")"
cp dist/index.html "$out/assets/"
"$tools/aapt2" compile --dir android/res -o "$out/res.zip"
"$tools/aapt2" link -I "$api" --manifest android/AndroidManifest.xml -A "$out/assets" -o "$out/game.apk" "$out/res.zip"
if [[ -n "${ECJ_JAR:-}" ]]; then
  java -jar "$ECJ_JAR" -1.8 -proc:none -nowarn -classpath "$api" -d "$out/classes" android/NessieActivity.java
else
  javac --release 8 -classpath "$api" -d "$out/classes" android/NessieActivity.java
fi
"$tools/d8" --min-api 26 --lib "$api" --output "$out" "$out"/classes/fr/lochness/horschamp/*.class
(cd "$out" && zip -q game.apk classes.dex)
"$tools/zipalign" -f -p 4 "$out/game.apk" "$out/aligned.apk"
if [[ ! -e "$key" ]]; then
  keytool -genkeypair -keystore "$key" -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 3650 -storepass android -keypass android -dname "CN=Android Debug,O=Android,C=FR"
fi
"$tools/apksigner" sign --ks "$key" --ks-key-alias androiddebugkey --ks-pass pass:android --key-pass pass:android --out dist/Nessie.apk "$out/aligned.apk"
"$tools/apksigner" verify --verbose dist/Nessie.apk
unzip -p dist/Nessie.apk assets/index.html | cmp - dist/index.html
echo "APK de test vérifié dans dist/Nessie.apk"

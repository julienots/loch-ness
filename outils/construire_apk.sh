#!/usr/bin/env bash
# Construit et signe l'APK arm64. Usage : outils/construire_apk.sh
#
# Prerequis : Godot 4.7.2 stable et ses modeles d'export, Java 17 ou plus,
# apksigner et zipalign. GODOT=... et ANDROID_HOME=... si besoin.
#
# Signature : NESSIE_CLE, NESSIE_CLE_ALIAS, NESSIE_CLE_PASSE. Sans elles, une
# cle d'essai locale est creee hors du depot. Android refuse de mettre a jour
# une appli signee par une autre cle : garde la meme d'une version a l'autre.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
[[ "$($GODOT --version)" == 4.7.2.stable* ]] || { echo "Il faut Godot 4.7.2 stable." >&2; exit 1; }

SDK=${ANDROID_HOME:-$HOME/.local/share/nessie/sdk}
if [[ ! -d "$SDK/build-tools" ]]; then
  # Godot attend l'arborescence d'un SDK ; ces trois outils lui suffisent.
  mkdir -p "$SDK/build-tools/35.0.0" "$SDK/platform-tools"
  for o in apksigner zipalign; do ln -sf "$(command -v $o)" "$SDK/build-tools/35.0.0/$o"; done
  ln -sf "$(command -v adb)" "$SDK/platform-tools/adb"
fi
CLE=${NESSIE_CLE:-$HOME/.local/share/nessie/essai.keystore}
ALIAS=${NESSIE_CLE_ALIAS:-essai}
PASSE=${NESSIE_CLE_PASSE:-nessie-essai}
if [[ ! -f "$CLE" ]]; then
  mkdir -p "$(dirname "$CLE")"
  keytool -genkeypair -keystore "$CLE" -alias "$ALIAS" -storepass "$PASSE" -keypass "$PASSE" \
    -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Nessie essai" >/dev/null 2>&1
fi
JAVA=${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")}

# Reglages d'editeur jetables : ceux de la machine ne sont pas touches.
CONF=$(mktemp -d); trap 'rm -rf "$CONF"' EXIT
mkdir -p "$CONF/godot" build
cat > "$CONF/godot/editor_settings-4.7.tres" <<T
[gd_resource type="EditorSettings" format=3]
[resource]
export/android/android_sdk_path = "$SDK"
export/android/java_sdk_path = "$JAVA"
T
export XDG_CONFIG_HOME=$CONF
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$CLE GODOT_ANDROID_KEYSTORE_RELEASE_USER=$ALIAS GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$PASSE
$GODOT --headless --path . --import >/dev/null 2>&1 || true
rm -f build/nessie-hors-champ.apk
$GODOT --headless --path . --export-release Android build/nessie-hors-champ.apk
[[ -s build/nessie-hors-champ.apk ]] || { echo "Aucun APK produit." >&2; exit 1; }
"$SDK/build-tools/"*/apksigner verify --min-sdk-version 24 build/nessie-hors-champ.apk
echo "APK signe : build/nessie-hors-champ.apk"
sha256sum build/nessie-hors-champ.apk

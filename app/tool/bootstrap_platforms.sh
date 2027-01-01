#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

EXPECTED_FLUTTER_VERSION="3.50.4"
FLUTTER_VERSION="$(flutter --version | awk 'NR==1 {print $2}')"
if [[ "$FLUTTER_VERSION" != "$EXPECTED_FLUTTER_VERSION" ]]; then
  echo "Expected Flutter ${EXPECTED_FLUTTER_VERSION}, found ${FLUTTER_VERSION}." >&2
  exit 1
fi

if [[ ! -f web/index.html ]]; then
  flutter create --platforms=web --org com.alabqari --project-name alabqari .
fi

if [[ ! -f android/gradle/wrapper/gradle-wrapper.jar || ! -f android/gradlew ]]; then
  temp_dir="$(mktemp -d)"
  trap 'rm -rf "$temp_dir"' EXIT
  flutter create --platforms=android --org com.alabqari --project-name alabqari "$temp_dir/wrapper_seed"
  mkdir -p android/gradle/wrapper
  cp "$temp_dir/wrapper_seed/android/gradle/wrapper/gradle-wrapper.jar" android/gradle/wrapper/gradle-wrapper.jar
  cp "$temp_dir/wrapper_seed/android/gradlew" android/gradlew
  cp "$temp_dir/wrapper_seed/android/gradlew.bat" android/gradlew.bat
  chmod +x android/gradlew
  rm -rf "$temp_dir"
  trap - EXIT
fi

FLUTTER_BIN="$(python3 -c 'import os, shutil; p=shutil.which("flutter"); print(os.path.realpath(p) if p else "")')"
if [[ -z "$FLUTTER_BIN" ]]; then
  echo "Flutter executable was not found on PATH." >&2
  exit 1
fi
FLUTTER_ROOT="$(cd "$(dirname "$FLUTTER_BIN")/.." && pwd -P)"
mkdir -p android
printf 'flutter.sdk=%s\n' "$FLUTTER_ROOT" > android/local.properties

# Generate the approved owl artwork into all launcher icon sizes before Flutter builds.
ICON_VENV="/tmp/alabqari-icon-tools"
python3 -m venv "$ICON_VENV"
"$ICON_VENV/bin/python" -m pip install --quiet --upgrade pip
"$ICON_VENV/bin/python" -m pip install --quiet cairosvg pillow
"$ICON_VENV/bin/python" tool/generate_brand_icons.py

# AGP 9.3.2 fixes the AGP 9.3 lint NoSuchMethodError on the JDK 17 runtime.
grep -q 'com.android.application.*9.3.2' android/settings.gradle.kts
grep -q 'gradle-9.5.0-all.zip' android/gradle/wrapper/gradle-wrapper.properties
grep -q 'android.builtInKotlin=true' android/gradle.properties
grep -q 'android.newDsl=false' android/gradle.properties
if grep -q 'org.jetbrains.kotlin.android' android/settings.gradle.kts android/app/build.gradle.kts; then
  echo "Legacy Kotlin Gradle Plugin must not be applied with built-in Kotlin." >&2
  exit 1
fi
grep -q 'compilerOptions' android/app/build.gradle.kts
grep -q 'JvmTarget.JVM_17' android/app/build.gradle.kts
if grep -q 'kotlinOptions' android/app/build.gradle.kts; then
  echo "Deprecated kotlinOptions block remains in app/build.gradle.kts." >&2
  exit 1
fi

manifest='android/app/src/main/AndroidManifest.xml'
if [[ -f "$manifest" ]]; then
  sed -i.bak 's/android:label="alabqari"/android:label="العبقري الصغير"/' "$manifest"
  rm -f "${manifest}.bak"
fi

web_index='web/index.html'
if [[ -f "$web_index" ]]; then
  sed -i.bak 's/<title>alabqari<\/title>/<title>العبقري الصغير | AL ABQARI<\/title>/' "$web_index"
  rm -f "${web_index}.bak"
fi

web_manifest='web/manifest.json'
if [[ -f "$web_manifest" ]]; then
  sed -i.bak 's/"name": "alabqari"/"name": "العبقري الصغير | AL ABQARI"/' "$web_manifest"
  sed -i.bak 's/"short_name": "alabqari"/"short_name": "العبقري الصغير"/' "$web_manifest"
  rm -f "${web_manifest}.bak"
fi
python3 - <<'PY_MODEL_VIEWER'
from pathlib import Path
index = Path("web/index.html")
source = index.read_text(encoding="utf-8")
script = '<script type="module" src="./assets/packages/model_viewer_plus/assets/model-viewer.min.js" defer></script>'
if script not in source:
    if "</head>" not in source:
        raise SystemExit("web/index.html is missing </head>; cannot register the 3D viewer safely.")
    source = source.replace("</head>", f"  {script}\n</head>", 1)
    index.write_text(source, encoding="utf-8")
PY_MODEL_VIEWER

for density in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  mkdir -p "android/app/src/main/res/mipmap-${density}"
  cp "assets/images/brand/android/mipmap-${density}/ic_launcher.png" \
    "android/app/src/main/res/mipmap-${density}/ic_launcher.png"
done
mkdir -p web/icons
for icon in Icon-192.png Icon-512.png Icon-maskable-192.png Icon-maskable-512.png; do
  cp "assets/images/brand/web/${icon}" "web/icons/${icon}"
done

echo "Android/Web platforms are ready for Flutter ${EXPECTED_FLUTTER_VERSION} and AGP 9.3.2."

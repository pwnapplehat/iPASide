#!/usr/bin/env bash
# Build a self-contained macOS iPASide.app + compressed .dmg installer.
#
# Bundles a relocatable Python 3.12 runtime (from astral-sh/python-build-standalone)
# with ipaside_engine and all runtime dependencies inside:
#   iPASide.app/Contents/Resources/engine/python/bin/python3
#
# Usage (from repo root on macOS):
#   bash packaging/build-macos-dmg.sh --version 1.2.21 --arch arm64
#   bash packaging/build-macos-dmg.sh --version 1.2.21 --arch x86_64

set -euo pipefail

VERSION="1.0.0-ci"
ARCH="$(uname -m)"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="$2"; shift 2 ;;
    --arch)    ARCH="$2"; shift 2 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

case "$ARCH" in
  arm64|aarch64)
    ARCH="arm64"
    PY_TRIPLE="aarch64-apple-darwin"
    ;;
  x86_64|x64)
    ARCH="x86_64"
    PY_TRIPLE="x86_64-apple-darwin"
    ;;
  *)
    echo "Unsupported arch: $ARCH (expected arm64 or x86_64)" >&2
    exit 2
    ;;
esac

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

DIST="$ROOT/dist"
ENGINE_DIR="$DIST/engine"
PY_DIR="$ENGINE_DIR/python"
INSTALLER_DIR="$DIST/installer"
WORK_DIR="$DIST/macos-work-$ARCH"

rm -rf "$ENGINE_DIR" "$WORK_DIR"
mkdir -p "$ENGINE_DIR" "$INSTALLER_DIR" "$WORK_DIR"

echo "== Resolving standalone CPython 3.12 ($PY_TRIPLE) =="
PY_URL="$(python3 - "$PY_TRIPLE" <<'PYEOF'
import json, sys, urllib.request

triple = sys.argv[1]
req = urllib.request.Request(
    "https://api.github.com/repos/astral-sh/python-build-standalone/releases/latest",
    headers={"User-Agent": "iPASide-macOS-Builder", "Accept": "application/vnd.github+json"},
)
with urllib.request.urlopen(req, timeout=30) as resp:
    release = json.load(resp)

for asset in release.get("assets", []):
    name = asset.get("name", "")
    if (
        name.startswith("cpython-3.12.")
        and f"-{triple}-install_only_stripped.tar.gz" in name
    ):
        print(asset["browser_download_url"])
        sys.exit(0)

raise SystemExit(f"No cpython-3.12 install_only_stripped asset found for {triple}")
PYEOF
)"

echo "== Downloading $PY_URL =="
curl -fsSL --retry 3 --retry-delay 2 "$PY_URL" -o "$WORK_DIR/python.tar.gz"
tar -xzf "$WORK_DIR/python.tar.gz" -C "$ENGINE_DIR"

PY_BIN="$PY_DIR/bin/python3"
if [[ ! -x "$PY_BIN" ]]; then
  echo "Expected standalone python at $PY_BIN" >&2
  exit 1
fi

SITE="$("$PY_BIN" -c 'import sysconfig; print(sysconfig.get_paths()["purelib"])')"
STDLIB="$("$PY_BIN" -c 'import sysconfig; print(sysconfig.get_paths()["stdlib"])')"

echo "== Installing runtime dependencies into $SITE =="
# --only-binary cryptography prevents pip on Intel x86_64 from compiling
# cryptography from source against the runner's Homebrew OpenSSL (which would
# fail to load on clean Macs without /usr/local/opt/openssl@3).
"$PY_BIN" -m pip install \
  --disable-pip-version-check \
  --no-warn-script-location \
  --no-warn-conflicts \
  --no-cache-dir \
  --prefer-binary \
  --only-binary cryptography \
  -r "$ROOT/src/iPASide.Engine/requirements.txt"

echo "== Copying ipaside_engine package =="
rm -rf "$SITE/ipaside_engine"
cp -R "$ROOT/src/iPASide.Engine/ipaside_engine" "$SITE/ipaside_engine"
find "$SITE/ipaside_engine" -type d -name "__pycache__" -exec rm -rf {} +

echo "== Pruning unused heavy dependencies =="
for rel in \
  av av.libs \
  unicorn/include \
  jedi parso setuptools images \
  pip wheel
do
  rm -rf "$SITE/$rel"
done
find "$SITE/unicorn" -name "*.a" -delete 2>/dev/null || true

for rel in tkinter idlelib turtledemo test tests lib2to3 pydoc_data ensurepip; do
  rm -rf "$STDLIB/$rel"
done

echo "== Precompiling bytecode =="
"$PY_BIN" -m compileall -q -j 0 "$PY_DIR/lib" || true

echo "== Smoke-testing portable engine =="
"$PY_BIN" -E -u -X utf8 -c "
import importlib
mods = [
    'ipaside_engine.__main__',
    'ipaside_engine.anisette_worker',
    'ipaside_engine.anisette_remote',
    'wsproto',
    'pymobiledevice3.utils',
    'pymobiledevice3.usbmux',
    'pymobiledevice3.lockdown',
    'pymobiledevice3.services.installation_proxy',
    'pymobiledevice3.services.afc',
    'pymobiledevice3.irecv',
    'anisette',
    'unicorn',
    'PIL.Image',
    'cryptography.hazmat.primitives.serialization.pkcs12',
]
list(map(importlib.import_module, mods))
print(f'{len(mods)} modules import cleanly')
"
"$PY_BIN" -E -u -X utf8 -m ipaside_engine version

echo "== Building Flutter macOS release app ($VERSION) =="
pushd "$ROOT/src/iPASide.Flutter" >/dev/null
flutter pub get
flutter build macos --release --build-name="$VERSION"
popd >/dev/null

APP_SRC="$ROOT/src/iPASide.Flutter/build/macos/Build/Products/Release/iPASide.app"
if [[ ! -d "$APP_SRC" ]]; then
  echo "Expected Flutter macOS bundle at $APP_SRC" >&2
  exit 1
fi

DMG_STAGE="$WORK_DIR/dmg"
APP_BUNDLE="$DMG_STAGE/iPASide.app"
mkdir -p "$DMG_STAGE"
ditto "$APP_SRC" "$APP_BUNDLE"

echo "== Embedding portable Python engine into iPASide.app/Contents/Resources/engine =="
rm -rf "$APP_BUNDLE/Contents/Resources/engine"
cp -R "$ENGINE_DIR" "$APP_BUNDLE/Contents/Resources/engine"

echo "== Verifying no external/Homebrew dylib references in bundle =="
"$PY_BIN" - "$APP_BUNDLE" <<'PYEOF'
import os, subprocess, sys

bundle = sys.argv[1]
allowed = ("/usr/lib/", "/System/", "@rpath/", "@loader_path/", "@executable_path/")
bad_refs = []
for root, _, files in os.walk(bundle):
    for fn in files:
        if fn.endswith((".so", ".dylib")) or fn in ("python3", "python3.12", "iPASide"):
            path = os.path.join(root, fn)
            if os.path.islink(path):
                continue
            # Exclude the binary's own LC_ID_DYLIB (reported by `otool -D`).
            id_lines = subprocess.run(["otool", "-D", path], capture_output=True, text=True).stdout.splitlines()
            own_id = id_lines[1].strip() if len(id_lines) > 1 else ""
            out = subprocess.run(["otool", "-L", path], capture_output=True, text=True)
            for line in out.stdout.splitlines()[1:]:
                dep = line.strip().split(" ", 1)[0]
                if not dep or dep == own_id or dep == path:
                    continue
                if not dep.startswith(allowed):
                    bad_refs.append((path, dep))

if bad_refs:
    for path, dep in bad_refs:
        print(f"ERROR: non-portable dylib reference: {path} -> {dep}", file=sys.stderr)
    sys.exit(1)
print("All Mach-O binaries are self-contained (zero Homebrew/external dylib refs)")
PYEOF

echo "== Code-signing iPASide.app (inside-out, no --deep) =="
ENTITLEMENTS="$ROOT/src/iPASide.Flutter/macos/Runner/Release.entitlements"
SIGN_IDENTITY="${APPLE_SIGN_IDENTITY:--}"
SIGN_EXTRA=()
if [[ "$SIGN_IDENTITY" != "-" ]]; then
  SIGN_EXTRA=(--options runtime --timestamp)
fi

# 1. Sign all Mach-O binaries inside Contents/Resources/engine without app entitlements.
find "$APP_BUNDLE/Contents/Resources/engine" -type f \
  \( -name "*.dylib" -o -name "*.so" -o -name "python3" -o -name "python3.12" \) \
  ! -type l -print0 | while IFS= read -r -d '' bin; do
  codesign --force ${SIGN_EXTRA[@]+"${SIGN_EXTRA[@]}"} --sign "$SIGN_IDENTITY" "$bin"
done

# 2. Sign nested dylibs and frameworks inside Contents/Frameworks without app entitlements.
if [[ -d "$APP_BUNDLE/Contents/Frameworks" ]]; then
  find "$APP_BUNDLE/Contents/Frameworks" -type f -name "*.dylib" ! -type l -print0 | while IFS= read -r -d '' dylib; do
    codesign --force ${SIGN_EXTRA[@]+"${SIGN_EXTRA[@]}"} --sign "$SIGN_IDENTITY" "$dylib"
  done
  find "$APP_BUNDLE/Contents/Frameworks" -maxdepth 1 -name "*.framework" -print0 | while IFS= read -r -d '' fw; do
    codesign --force ${SIGN_EXTRA[@]+"${SIGN_EXTRA[@]}"} --sign "$SIGN_IDENTITY" "$fw"
  done
fi

# 3. Sign the top-level .app bundle with Release.entitlements (no --deep).
codesign --force ${SIGN_EXTRA[@]+"${SIGN_EXTRA[@]}"} \
  --entitlements "$ENTITLEMENTS" \
  --sign "$SIGN_IDENTITY" \
  "$APP_BUNDLE"

codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"

echo "== Creating DMG =="
ln -s /Applications "$DMG_STAGE/Applications"
DMG_NAME="iPASide-${VERSION}-macos-${ARCH}.dmg"
DMG_OUT="$INSTALLER_DIR/$DMG_NAME"
rm -f "$DMG_OUT"

hdiutil create \
  -volname "iPASide ${VERSION}" \
  -srcfolder "$DMG_STAGE" \
  -ov \
  -format UDZO \
  "$DMG_OUT"

(
  cd "$INSTALLER_DIR"
  shasum -a 256 "$DMG_NAME" > "SHA256SUMS-macos-${ARCH}.txt"
)

echo "== Done =="
ls -lh "$DMG_OUT"
cat "$INSTALLER_DIR/SHA256SUMS-macos-${ARCH}.txt"

#!/bin/sh
# Build the Node.js AppImage from the official nodejs.org Linux tarball.
#
#   ./build.sh                 latest LTS, for this machine's architecture
#   NODE_VERSION=v26.13.1 ./build.sh
#   ARCH=aarch64 ./build.sh    (packing needs to run on, or emulate, that architecture)
#
# Output: dist/Node-<version>-<arch>.AppImage and its .zsync file.
# Needs: curl, tar, xz, sha256sum, python3, patchelf, libatomic1, rsvg-convert.
set -eu

cd "$(dirname "$0")"
ROOT=$(pwd)

ARCH=${ARCH:-$(uname -m)}
REPO=${GITHUB_REPOSITORY:-projectlarch/node}
WORK=${WORK:-$ROOT/build}
DIST=$ROOT/dist

case $ARCH in
  x86_64)        NODE_ARCH=x64 ;;
  aarch64|arm64) ARCH=aarch64; NODE_ARCH=arm64 ;;
  *) echo "unsupported architecture: $ARCH" >&2; exit 1 ;;
esac

if [ -z "${NODE_VERSION:-}" ]; then
  NODE_VERSION=$(sh "$ROOT/latest-lts.sh")
fi
case $NODE_VERSION in v*) ;; *) NODE_VERSION=v$NODE_VERSION ;; esac
VERSION=${NODE_VERSION#v}

echo "Building Node.js $NODE_VERSION for $ARCH"

TARBALL=node-$NODE_VERSION-linux-$NODE_ARCH.tar.xz
BASE=https://nodejs.org/dist/$NODE_VERSION

rm -rf "$WORK/AppDir"
mkdir -p "$WORK/download" "$WORK/AppDir/usr" "$DIST"

# Download and verify against the release's SHASUMS256.txt
cd "$WORK/download"
curl -fsSL "$BASE/SHASUMS256.txt" -o SHASUMS256.txt
[ -f "$TARBALL" ] || curl -fL --retry 3 "$BASE/$TARBALL" -o "$TARBALL"
grep "  $TARBALL\$" SHASUMS256.txt | sha256sum -c -

# Lay out the AppDir: node's tree goes under usr/
tar -xJf "$TARBALL" -C "$WORK/AppDir/usr" --strip-components=1
cp "$ROOT/appdir/AppRun"         "$WORK/AppDir/AppRun"
cp "$ROOT/appdir/nodejs.desktop" "$WORK/AppDir/nodejs.desktop"
cp "$ROOT/appdir/nodejs.svg"     "$WORK/AppDir/nodejs.svg"
# appimagetool makes .DirIcon (the icon file managers and app stores show) from a PNG only
command -v rsvg-convert >/dev/null || { echo "rsvg-convert (librsvg) is required" >&2; exit 1; }
rsvg-convert -w 256 -h 256 "$ROOT/appdir/nodejs.svg" -o "$WORK/AppDir/nodejs.png"
cp "$ROOT/appdir/npmrc"          "$WORK/AppDir/usr/lib/node_modules/npm/npmrc"
chmod +x "$WORK/AppDir/AppRun"

# Official Node binaries (v25+) need libatomic.so.1, which many systems (Larch OS
# among them) don't have. Bundle the build host's copy in usr/lib and point node at
# it with an $ORIGIN rpath, so nothing leaks into child processes via LD_LIBRARY_PATH.
if [ -z "${LIBATOMIC:-}" ]; then
  LIBATOMIC=$(ldconfig -p 2>/dev/null | awk '/libatomic\.so\.1 / {print $NF; exit}')
fi
if [ -z "$LIBATOMIC" ] || [ ! -f "$LIBATOMIC" ]; then
  echo "libatomic.so.1 not found; install libatomic1 or set LIBATOMIC=/path/to/libatomic.so.1" >&2
  exit 1
fi
command -v patchelf >/dev/null || { echo "patchelf is required" >&2; exit 1; }
mkdir -p "$WORK/AppDir/usr/lib"
cp -L "$LIBATOMIC" "$WORK/AppDir/usr/lib/libatomic.so.1"
patchelf --set-rpath '$ORIGIN/../lib' "$WORK/AppDir/usr/bin/node"

# Quick check that the AppDir runs before packing it
"$WORK/AppDir/usr/bin/node" --version

# appimagetool (continuous build, which also writes the .zsync file)
TOOL=$WORK/appimagetool-$(uname -m).AppImage
if [ ! -x "$TOOL" ]; then
  curl -fL --retry 3 \
    "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-$(uname -m).AppImage" \
    -o "$TOOL"
  chmod +x "$TOOL"
fi

OUT=Node-$VERSION-$ARCH.AppImage
cd "$DIST"
rm -f "$OUT" "$OUT.zsync"
# --appimage-extract-and-run: works without FUSE (containers, CI).
# appimagetool writes its output into $OWD (an AppImage's "original working directory").
# Run this way, the runtime doesn't set it, so a stale value inherited from an AppImage
# terminal (e.g. Ghostty's OWD=$HOME) would put the AppImage and .zsync there; set it.
OWD=$DIST ARCH=$ARCH "$TOOL" --appimage-extract-and-run \
  -u "gh-releases-zsync|${REPO%/*}|${REPO#*/}|latest|Node-*-$ARCH.AppImage.zsync" \
  "$WORK/AppDir" "$OUT"

ls -la "$DIST"

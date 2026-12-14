#!/bin/bash
# OVRK X2X (a fork of ARMSX2): builds the Android arm64-v8a libretro core inside WSL Ubuntu.
# Mirrors upstream's libretro buildbot recipe (.gitlab-ci.yml, ".core-defs-android") so our build matches theirs.
#
# Usage (inside Ubuntu):  bash build-core-android.sh [deps|core|all]   (default: all)
# Inputs:  ~/ovrk-x2x (source), ~/android/android-ndk-r27c (NDK)
# Outputs: ~/x2x-build/deps (static libraries), ~/x2x-build/core (build tree),
#          ~/x2x-build/out/ovrkx2x_libretro.so (stripped core) and build-info.txt
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
# Last line of every run says plainly whether it worked.
trap 'rc=$?; if [ $rc -eq 0 ]; then echo "== RESULT: OK"; else echo "== RESULT: FAILED (exit $rc)"; fi' EXIT

SRC="$HOME/ovrk-x2x"
NDK="$HOME/android/android-ndk-r27c"
ABI=arm64-v8a
API=28                       # upstream: bionic's posix_spawn needs 28
WORK="$HOME/x2x-build"
DEPS="$WORK/deps"
BUILD="$WORK/core"
OUT="$WORK/out"
JOBS="$(nproc)"
STEP="${1:-all}"

mkdir -p "$WORK" "$OUT"
cd "$WORK"

if [ "$STEP" = deps ] || [ "$STEP" = all ]; then
  if [ -f "$DEPS/lib/libshaderc_combined.a" ]; then
    echo "== deps: already built in $DEPS"
  else
    echo "== deps: building into $DEPS ($(date))"
    ANDROID_NDK="$NDK" ANDROID_ABI="$ABI" ANDROID_API="$API" \
      bash "$SRC/.github/workflows/scripts/android/build-dependencies.sh" "$DEPS"
    echo "== deps: done ($(date))"
  fi
fi

if [ "$STEP" = core ] || [ "$STEP" = all ]; then
  echo "== core: configuring ($(date))"
  cmake -S "$SRC" -B "$BUILD" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI="$ABI" -DANDROID_PLATFORM="android-$API" -DANDROID_STL=c++_static \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH="$DEPS" -DCMAKE_FIND_ROOT_PATH="$DEPS" \
    -DENABLE_LIBRETRO=ON -DENABLE_QT_UI=OFF -DENABLE_SDL_FRONTEND=OFF -DENABLE_GSRUNNER=OFF \
    -DENABLE_TESTS=OFF -DENABLE_RECOMPILER_TEST_HOOKS=OFF -DENABLE_SETCAP=OFF -DUSE_BACKTRACE=OFF \
    -DX11_API=OFF -DWAYLAND_API=OFF -DDISABLE_ADVANCE_SIMD=TRUE -DOVERRIDE_HOST_PAGE_SIZE=4096 \
    -DCMAKE_DISABLE_PRECOMPILE_HEADERS=ON
  echo "== core: building with $JOBS jobs ($(date))"
  cmake --build "$BUILD" --parallel "$JOBS" --target pcsx2-libretro
  SO="$(find "$BUILD" "$SRC/bin" -name 'ovrkx2x_libretro.so' -newer "$BUILD/CMakeCache.txt" 2>/dev/null | head -1)"
  [ -n "$SO" ] || { echo "== core: ovrkx2x_libretro.so not found"; exit 1; }
  cp "$SO" "$OUT/ovrkx2x_libretro.unstripped.so"
  "$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip" --strip-unneeded -o "$OUT/ovrkx2x_libretro.so" "$SO"
  {
    echo "source commit: $(git -C "$SRC" rev-parse HEAD)"
    echo "source date:   $(git -C "$SRC" log -1 --format=%cd)"
    echo "ndk:           $(grep Pkg.Revision "$NDK/source.properties")"
    echo "abi/api:       $ABI / android-$API"
    echo "built:         $(date)"
    sha256sum "$OUT/ovrkx2x_libretro.so"
  } > "$OUT/build-info.txt"
  ls -la "$OUT"
  echo "== core: done ($(date))"
fi

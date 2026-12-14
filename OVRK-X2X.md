# OVRK X2X

OVRK X2X is the PlayStation 2 emulator core of the OVRK app. It is a fork of
[ARMSX2](https://github.com/ARMSX2/ARMSX2), which is itself a fork of [PCSX2](https://github.com/PCSX2/pcsx2).
All credit for the emulator goes to the PCSX2 Dev Team and the ARMSX2 contributors; their copyright notices are kept
in every file. Like both of them, OVRK X2X is licensed under the GNU General Public License v3.0 or later (COPYING.GPLv3).

## Branches
- `master`: ARMSX2 as it was when the fork was made (updated from ARMSX2 from time to time).
- `ovrk`: OVRK X2X, ARMSX2 plus OVRK's changes.

## What OVRK X2X changes
- The libretro core is named OVRK X2X (`ovrkx2x_libretro`), and its version names the ARMSX2 revision it is built on.
- Fixes a crash on leaving a game with the OpenGL renderer: once the frontend has destroyed the GL context, the GS no longer draws or presents frames into the freed buffers (`GSDevice::IsContextLost`).
- Fixes the app aborting when a game is closed: `retro_unload_game` left the VM in Stopping as the CPU thread's loop exited, so `VMManager::Shutdown` never ran and the VM's threads outlived the core. The CPU thread now shuts a Stopping VM down, and `retro_deinit` finishes an unload the frontend skipped.

## Building the Android core
Inside Linux (Ubuntu 24.04 under WSL2 works), with the Android NDK r27c:
the dependencies are cross-built by `.github/workflows/scripts/android/build-dependencies.sh`, then the core is built with
CMake (`-DENABLE_LIBRETRO=ON`, Android arm64-v8a, platform 28), following ARMSX2's own libretro buildbot recipe in
`.gitlab-ci.yml`. The exact script OVRK uses is `tools/ovrk/build-core-android.sh`.

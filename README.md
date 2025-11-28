# FlowClip FFmpeg Source & Build Scripts

This repository contains the build scripts and instructions used to compile FFmpeg for the **FlowClip** video editor app.

## LGPL Compliance Notice

FlowClip dynamically links to FFmpeg libraries licensed under **LGPL v2.1+**. In accordance with LGPL requirements, we provide:

1. **Build scripts** - The exact scripts used to compile FFmpeg for Android
2. **Build instructions** - Step-by-step guides to reproduce the build
3. **Configuration** - All `./configure` flags used

## FFmpeg Version

- **Version:** 6.1
- **License:** LGPL v2.1+
- **Build type:** Shared libraries (.so)

## What's Included

| File | Description |
|------|-------------|
| `build_ffmpeg_android.sh` | Main build script for Linux/WSL |
| `build_msys2.sh` | Build script for Windows (MSYS2) |
| `Dockerfile.android` | Docker-based build environment |
| `docker-build.sh` | Docker build helper script |
| `BUILD_INSTRUCTIONS.md` | Complete build guide |
| `ANDROID_BUILD_GUIDE.md` | Android-specific build details |

## Quick Start

### Option 1: Linux/WSL (Recommended)

```bash
export ANDROID_NDK_ROOT=/path/to/android-ndk-r25c
chmod +x build_ffmpeg_android.sh
./build_ffmpeg_android.sh
```

### Option 2: Docker

```bash
docker build -t ffmpeg-android-builder -f Dockerfile.android .
docker run -v "$(pwd)/output:/output" ffmpeg-android-builder
```

### Option 3: Windows (MSYS2)

```bash
export ANDROID_NDK_ROOT=/c/Android/Sdk/ndk/25.2.9519653
chmod +x build_msys2.sh
./build_msys2.sh
```

## Build Configuration

The FFmpeg libraries are built with the following key options:

```
--disable-gpl
--disable-nonfree
--enable-shared
--disable-static
--enable-jni
--enable-mediacodec
```

This ensures LGPL-only compliance with no GPL or non-free components.

## Enabled Features

- **Decoders:** H.264, HEVC, VP8, VP9, AAC, MP3, PNG (+ MediaCodec hardware)
- **Encoders:** AAC, MPEG-4, MJPEG, PNG
- **Filters:** scale, overlay, crop, trim, rotate, fps, volume, concat
- **Formats:** MP4, MOV, MKV, AVI, MP3, WAV

## Your Rights Under LGPL

As a user of FlowClip, you have the right to:

1. **Obtain these build scripts** (provided here)
2. **Rebuild FFmpeg** using these scripts
3. **Replace the FFmpeg libraries** in your copy of the app with your own build
4. **Receive the complete LGPL license text** (included in the app)

## FFmpeg Source Code

FFmpeg source code can be obtained from:
- Official website: https://ffmpeg.org/download.html
- Git repository: https://github.com/FFmpeg/FFmpeg

The build scripts automatically download FFmpeg 6.1 from the official release.

## Contact

- **App:** FlowClip
- **Developer:** Melibyte Apps
- **Email:** melibyteapps@outlook.com

## License

The build scripts in this repository are provided under the MIT License.

FFmpeg itself is licensed under LGPL v2.1+. See https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html

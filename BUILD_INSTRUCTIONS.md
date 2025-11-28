# Build FFmpeg for Android - Complete Guide
# YOUR OWN SOLUTION - No third-party dependencies

## Three Build Methods

### Method 1: Linux/WSL (Recommended)

**Setup (One time):**
```bash
# Install dependencies
sudo apt-get update
sudo apt-get install -y build-essential wget tar yasm nasm pkg-config

# Download Android NDK
wget https://dl.google.com/android/repository/android-ndk-r25c-linux.zip
unzip android-ndk-r25c-linux.zip -d ~/
export ANDROID_NDK_ROOT=~/android-ndk-r25c
```

**Build:**
```bash
cd ffmpeg
chmod +x build_ffmpeg_android.sh
export ANDROID_NDK_ROOT=/path/to/ndk
./build_ffmpeg_android.sh
```

**Time:** 30-45 minutes

---

### Method 2: Windows with MSYS2

**Setup (One time):**
```bash
# Download and install MSYS2 from https://www.msys2.org/

# Open MSYS2 MinGW 64-bit terminal
pacman -Syu
pacman -S make diffutils yasm nasm pkg-config wget tar

# Download Android NDK (Windows version)
# From: https://developer.android.com/ndk/downloads
# Extract to C:\Android\Sdk\ndk\25.2.9519653
```

**Build:**
```bash
cd /c/VideoCut_Android/ffmpeg
export ANDROID_NDK_ROOT=/c/Android/Sdk/ndk/25.2.9519653
chmod +x build_msys2.sh
./build_msys2.sh
```

**Time:** 35-50 minutes

---

### Method 3: Docker (Easiest - Cross Platform)

**Setup (One time):**
```bash
# Install Docker Desktop for Windows/Mac/Linux
# From: https://www.docker.com/products/docker-desktop
```

**Build:**
```bash
cd ffmpeg
docker build -t ffmpeg-android-builder -f Dockerfile.android .
docker run -v "$(pwd)/android:/output" ffmpeg-android-builder
```

**Time:** 40-60 minutes (includes container setup)

---

## What Gets Built

All methods produce the same output:

```
ffmpeg/android/
├── arm64-v8a/
│   ├── lib/
│   │   ├── libavcodec.so      (~4MB)
│   │   ├── libavformat.so     (~2MB)
│   │   ├── libavutil.so       (~500KB)
│   │   ├── libswscale.so      (~300KB)
│   │   ├── libswresample.so   (~200KB)
│   │   └── libavfilter.so     (~1.5MB)
│   └── include/
│       ├── libavcodec/
│       ├── libavformat/
│       └── (all headers)
└── armeabi-v7a/ (optional)
    └── (same structure)
```

**Total size:** ~8-10MB per architecture

---

## Build Configuration

### Enabled Features (Optimized for Video Editor):

**Decoders:**
- H.264, H.265/HEVC (software + MediaCodec hardware)
- VP8, VP9 (software + MediaCodec hardware)
- MPEG-4, MJPEG
- AAC, MP3
- PNG (for images/thumbnails)

**Encoders:**
- AAC (audio)
- MPEG-4 (video fallback)
- MJPEG, PNG

**Hardware Acceleration:**
- MediaCodec decoders (H.264, HEVC, VP8, VP9, MPEG-4)
- Hardware accelerators enabled
- JNI support for Android integration

**Filters:**
- scale, overlay, crop, trim
- rotate, hflip, vflip, transpose
- fps, setpts (speed control)
- aresample, volume
- concat (multi-clip)

**Formats:**
- Input: MP4, MOV, AVI, MKV, FLV, MPEG-TS
- Output: MP4, MOV, MKV, AVI

**Protocols:**
- file, http, https, tcp, udp

### License: LGPL v2.1+ (Required)

**This project MUST use LGPL-only builds for legal compliance.**

The build scripts are configured with:
```bash
ENABLE_GPL=false
--disable-gpl
--disable-nonfree
```

**DO NOT enable GPL!** All video encoding uses MediaCodec hardware acceleration (Android) or libopenh264 (software fallback), both of which are LGPL-compatible. No GPL encoders like libx264/libx265 are permitted.

---

## Troubleshooting

### Build fails with "NDK not found"
```bash
# Set NDK path explicitly
export ANDROID_NDK_ROOT=/path/to/android-ndk-r25c
```

### Build fails with "yasm not found"
```bash
# Install yasm/nasm
sudo apt-get install yasm nasm  # Linux
pacman -S yasm nasm             # MSYS2
```

### Libraries too large
```bash
# Strip was already run, but you can further reduce:
llvm-strip --strip-unneeded *.so
# Or build with --disable-debug in configure
```

### Want to add more codecs
```bash
# Edit build_ffmpeg_android.sh
# Add to CONFIG_FLAGS:
--enable-decoder=your_codec
--enable-encoder=your_codec
```

---

## Verification

After build completes:

```bash
# Check libraries exist
ls -lh android/arm64-v8a/lib/*.so

# Check dependencies
readelf -d android/arm64-v8a/lib/libavcodec.so

# Verify symbols
nm -D android/arm64-v8a/lib/libavcodec.so | grep av_
```

Expected output:
```
-rwxr-xr-x  libavcodec.so    (~4MB)
-rwxr-xr-x  libavformat.so   (~2MB)
-rwxr-xr-x  libavutil.so     (~500KB)
-rwxr-xr-x  libswscale.so    (~300KB)
-rwxr-xr-x  libswresample.so (~200KB)
-rwxr-xr-x  libavfilter.so   (~1.5MB)
```

---

## Integration with Flutter

After build completes, libraries are automatically in the correct location.

Just run:
```bash
flutter build apk
```

CMake will find and link them automatically.

---

## Build Time Estimates

| Method | First Build | Rebuild | Parallel |
|--------|-------------|---------|----------|
| Linux/WSL | 30-45 min | 5-10 min | Yes (auto) |
| MSYS2 | 35-50 min | 8-12 min | Yes (auto) |
| Docker | 40-60 min | 5-10 min | Yes (auto) |

CPU usage: 100% during build (uses all cores)
Disk space: ~2GB during build, ~20MB final output

---

## Customization

### Build for specific ABI only:
```bash
# Edit script, change:
BUILD_ABIS=("arm64-v8a")  # Just ARM64
```

### Change FFmpeg version:
```bash
# Edit script, change:
FFMPEG_VERSION="7.0"  # Or any version
```

### Enable/disable features:
Edit the `--enable-*` and `--disable-*` flags in the configure section.

---

## You Own This Solution!

✅ No external dependencies (except NDK)
✅ Full source code control
✅ Customizable configuration
✅ No licensing issues (you built it)
✅ Can audit every line
✅ Can modify for your needs
✅ Can version control the scripts
✅ Reproducible builds

This is YOUR FFmpeg build system! 🎉


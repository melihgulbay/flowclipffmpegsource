#!/bin/bash
# FFmpeg Android Build Script
# Builds FFmpeg from source for Android with custom configuration
# No third-party dependencies - you own this solution

set -e

# Configuration
FFMPEG_VERSION="6.1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${SCRIPT_DIR}/build"
OUTPUT_DIR="${SCRIPT_DIR}/android"
SRC_DIR="${BUILD_DIR}/ffmpeg-${FFMPEG_VERSION}"

# Android NDK configuration
if [ -z "$ANDROID_NDK_ROOT" ]; then
    echo "ERROR: ANDROID_NDK_ROOT not set!"
    echo "Please set it to your NDK path, e.g.:"
    echo "export ANDROID_NDK_ROOT=/path/to/android-ndk-r25c"
    exit 1
fi

NDK="${ANDROID_NDK_ROOT}"
TOOLCHAIN="${NDK}/toolchains/llvm/prebuilt/linux-x86_64"
API=21

# Build configuration
BUILD_ABIS=("arm64-v8a")  # Only modern ARM devices (most common)
# BUILD_ABIS=("arm64-v8a" "armeabi-v7a" "x86_64")  # Uncomment for all ABIs
# Hard requirement: ship LGPL-only binaries.
ENABLE_GPL=false

echo "========================================="
echo "FFmpeg Android Build System"
echo "========================================="
echo "FFmpeg Version: ${FFMPEG_VERSION}"
echo "NDK Path: ${NDK}"
echo "API Level: ${API}"
echo "Output: ${OUTPUT_DIR}"
echo "========================================="
echo ""

# Enforce LGPL-only build configuration
if [ "$ENABLE_GPL" = true ]; then
    echo "ERROR: GPL-enabled builds are not permitted for this project."
    echo "Please leave ENABLE_GPL set to false to keep the toolchain LGPL-only."
    exit 1
fi

# Create directories
mkdir -p "${BUILD_DIR}"
mkdir -p "${OUTPUT_DIR}"

# Download FFmpeg source
download_ffmpeg() {
    echo "Downloading FFmpeg ${FFMPEG_VERSION}..."
    cd "${BUILD_DIR}"

    if [ ! -f "ffmpeg-${FFMPEG_VERSION}.tar.xz" ]; then
        wget "https://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz"
    else
        echo "Source archive already exists, skipping download"
    fi

    if [ ! -d "${SRC_DIR}" ]; then
        echo "Extracting source..."
        tar -xf "ffmpeg-${FFMPEG_VERSION}.tar.xz"
    else
        echo "Source already extracted"
    fi
}

# Configure and build for specific ABI
build_abi() {
    local ABI=$1
    local ARCH=""
    local CPU=""
    local TARGET=""
    local EXTRA_CFLAGS="-O3 -fPIC -DANDROID -D__ANDROID_API__=${API}"
    local EXTRA_LDFLAGS="-lm -llog -landroid"

    echo ""
    echo "========================================="
    echo "Building for ${ABI}"
    echo "========================================="

    case ${ABI} in
        arm64-v8a)
            ARCH="aarch64"
            CPU="armv8-a"
            TARGET="aarch64-linux-android"
            ;;
        armeabi-v7a)
            ARCH="arm"
            CPU="armv7-a"
            TARGET="armv7a-linux-androideabi"
            EXTRA_CFLAGS="${EXTRA_CFLAGS} -march=armv7-a -mfloat-abi=softfp -mfpu=neon"
            ;;
        x86_64)
            ARCH="x86_64"
            CPU="x86-64"
            TARGET="x86_64-linux-android"
            ;;
        *)
            echo "Unknown ABI: ${ABI}"
            return 1
            ;;
    esac

    local PREFIX="${OUTPUT_DIR}/${ABI}"
    local CC="${TOOLCHAIN}/bin/${TARGET}${API}-clang"
    local CXX="${TOOLCHAIN}/bin/${TARGET}${API}-clang++"
    local AR="${TOOLCHAIN}/bin/llvm-ar"
    local RANLIB="${TOOLCHAIN}/bin/llvm-ranlib"
    local STRIP="${TOOLCHAIN}/bin/llvm-strip"

    echo "Architecture: ${ARCH}"
    echo "CPU: ${CPU}"
    echo "Target: ${TARGET}"
    echo "Prefix: ${PREFIX}"
    echo ""

    # Create output directory
    mkdir -p "${PREFIX}"

    # Clean previous build
    cd "${SRC_DIR}"
    if [ -f "Makefile" ]; then
        make clean || true
    fi

    # Configure flags
    local CONFIG_FLAGS=(
        --prefix="${PREFIX}"
        --target-os=android
        --arch=${ARCH}
        --cpu=${CPU}
        --enable-cross-compile
        --cross-prefix="${TOOLCHAIN}/bin/llvm-"
        --cc="${CC}"
        --cxx="${CXX}"
        --ar="${AR}"
        --ranlib="${RANLIB}"
        --strip="${STRIP}"
        --enable-shared
        --disable-static
        --disable-programs
        --disable-doc
        --disable-htmlpages
        --disable-manpages
        --disable-podpages
        --disable-txtpages
        --enable-small
        --enable-jni
        --enable-mediacodec
        --enable-decoder=h264_mediacodec
        --enable-decoder=hevc_mediacodec
        --enable-decoder=mpeg4_mediacodec
        --enable-decoder=vp8_mediacodec
        --enable-decoder=vp9_mediacodec
        --enable-hwaccel=h264_mediacodec
        --enable-hwaccel=hevc_mediacodec
        --enable-hwaccel=mpeg4_mediacodec
        --enable-hwaccel=vp8_mediacodec
        --enable-hwaccel=vp9_mediacodec
    )

    CONFIG_FLAGS+=(
        --disable-gpl
        --disable-nonfree
        --enable-version3
    )
    echo "Building with LGPL-only feature set"

    # Add component flags
    CONFIG_FLAGS+=(
        # Decoders
        --enable-decoder=h264
        --enable-decoder=hevc
        --enable-decoder=aac
        --enable-decoder=mp3
        --enable-decoder=vp8
        --enable-decoder=vp9
        --enable-decoder=mpeg4
        --enable-decoder=mjpeg
        --enable-decoder=png

        # Encoders
        --enable-encoder=aac
        --enable-encoder=mpeg4
        --enable-encoder=mjpeg
        --enable-encoder=png

        # Demuxers
        --enable-demuxer=mov
        --enable-demuxer=mp4
        --enable-demuxer=avi
        --enable-demuxer=matroska
        --enable-demuxer=flv
        --enable-demuxer=mpegts
        --enable-demuxer=mp3
        --enable-demuxer=aac
        --enable-demuxer=wav

        # Muxers
        --enable-muxer=mp4
        --enable-muxer=mov
        --enable-muxer=matroska
        --enable-muxer=avi
        --enable-muxer=mp3
        --enable-muxer=aac
        --enable-muxer=wav

        # Parsers
        --enable-parser=h264
        --enable-parser=hevc
        --enable-parser=aac
        --enable-parser=vp8
        --enable-parser=vp9
        --enable-parser=mpeg4video

        # Protocols
        --enable-protocol=file
        --enable-protocol=http
        --enable-protocol=https
        --enable-protocol=tcp
        --enable-protocol=udp

        # Filters
        --enable-filter=scale
        --enable-filter=overlay
        --enable-filter=crop
        --enable-filter=trim
        --enable-filter=rotate
        --enable-filter=hflip
        --enable-filter=vflip
        --enable-filter=transpose
        --enable-filter=fps
        --enable-filter=setpts
        --enable-filter=aresample
        --enable-filter=volume
        --enable-filter=concat

        # Libraries
        --enable-swscale
        --enable-swresample
        --enable-avfilter

        # Extra flags
        --extra-cflags="${EXTRA_CFLAGS}"
        --extra-ldflags="${EXTRA_LDFLAGS}"

        # Explicitly disable optional GPL/nonfree external libs
        --disable-libx264
        --disable-libx265
        --disable-libxvid
        --disable-libvpx
        --disable-libfdk-aac
    )

    echo "Configuring FFmpeg..."
    ./configure "${CONFIG_FLAGS[@]}"

    echo ""
    echo "Building FFmpeg (this may take 10-20 minutes)..."
    make -j$(nproc)

    echo ""
    echo "Installing to ${PREFIX}..."
    make install

    echo ""
    echo "Stripping debug symbols..."
    ${STRIP} "${PREFIX}/lib"/*.so

    echo ""
    echo "✓ Build complete for ${ABI}"
    echo "  Libraries: ${PREFIX}/lib"
    echo "  Headers: ${PREFIX}/include"

    # Verify
    ls -lh "${PREFIX}/lib"/*.so
}

# Main build process
main() {
    download_ffmpeg

    for ABI in "${BUILD_ABIS[@]}"; do
        build_abi "${ABI}"
    done

    echo ""
    echo "========================================="
    echo "Build Complete!"
    echo "========================================="
    echo ""
    echo "FFmpeg libraries built for:"
    for ABI in "${BUILD_ABIS[@]}"; do
        echo "  ✓ ${ABI}"
        if [ -d "${OUTPUT_DIR}/${ABI}/lib" ]; then
            SO_COUNT=$(ls "${OUTPUT_DIR}/${ABI}/lib"/*.so 2>/dev/null | wc -l)
            echo "    ${SO_COUNT} shared libraries"
        fi
    done
    echo ""
    echo "Output directory: ${OUTPUT_DIR}"
    echo ""
    echo "Next steps:"
    echo "  1. Verify libraries in ${OUTPUT_DIR}/*/lib/"
    echo "  2. Run: flutter build apk"
    echo ""
}

# Run main
main


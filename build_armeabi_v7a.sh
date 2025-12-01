#!/bin/bash
# FFmpeg Android Build Script for armeabi-v7a (32-bit ARM)
# LGPL-only build for FlowClip

set -e

# Configuration
FFMPEG_VERSION="6.1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${SCRIPT_DIR}/build"
OUTPUT_DIR="${SCRIPT_DIR}/android"
SRC_DIR="${BUILD_DIR}/ffmpeg-${FFMPEG_VERSION}"

# Android NDK configuration - use the NDK in the ffmpeg folder
NDK="${SCRIPT_DIR}/android-ndk-r27"
TOOLCHAIN="${NDK}/toolchains/llvm/prebuilt/linux-x86_64"
API=24  # Matches your minSdk

echo "========================================="
echo "FFmpeg armeabi-v7a Build (LGPL)"
echo "========================================="
echo "FFmpeg Version: ${FFMPEG_VERSION}"
echo "NDK Path: ${NDK}"
echo "API Level: ${API}"
echo "========================================="
echo ""

# Verify NDK exists
if [ ! -d "$NDK" ]; then
    echo "ERROR: NDK not found at $NDK"
    exit 1
fi

# Create directories
mkdir -p "${BUILD_DIR}"
mkdir -p "${OUTPUT_DIR}/armeabi-v7a"

# Download FFmpeg source if needed
download_ffmpeg() {
    echo "Checking FFmpeg source..."
    cd "${BUILD_DIR}"

    if [ ! -f "ffmpeg-${FFMPEG_VERSION}.tar.xz" ]; then
        echo "Downloading FFmpeg ${FFMPEG_VERSION}..."
        wget "https://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz"
    else
        echo "Source archive already exists"
    fi

    if [ ! -d "${SRC_DIR}" ]; then
        echo "Extracting source..."
        tar -xf "ffmpeg-${FFMPEG_VERSION}.tar.xz"
    else
        echo "Source already extracted"
    fi
}

# Build for armeabi-v7a
build_armeabi_v7a() {
    local ABI="armeabi-v7a"
    local ARCH="arm"
    local CPU="armv7-a"
    local TARGET="armv7a-linux-androideabi"
    local EXTRA_CFLAGS="-O3 -fPIC -DANDROID -D__ANDROID_API__=${API} -march=armv7-a -mfloat-abi=softfp -mfpu=neon"
    local EXTRA_LDFLAGS="-lm -llog -landroid"

    echo ""
    echo "========================================="
    echo "Building for ${ABI}"
    echo "========================================="

    local PREFIX="${OUTPUT_DIR}/${ABI}"
    local CC="${TOOLCHAIN}/bin/${TARGET}${API}-clang"
    local CXX="${TOOLCHAIN}/bin/${TARGET}${API}-clang++"
    local AR="${TOOLCHAIN}/bin/llvm-ar"
    local RANLIB="${TOOLCHAIN}/bin/llvm-ranlib"
    local STRIP="${TOOLCHAIN}/bin/llvm-strip"

    echo "Compiler: ${CC}"
    echo "Output: ${PREFIX}"
    echo ""

    # Verify compiler exists
    if [ ! -f "$CC" ]; then
        echo "ERROR: Compiler not found at $CC"
        exit 1
    fi

    # Create output directory
    mkdir -p "${PREFIX}/lib"

    # Clean previous build
    cd "${SRC_DIR}"
    if [ -f "Makefile" ]; then
        make clean || true
    fi

    # Configure FFmpeg - LGPL only, matching your arm64-v8a build
    echo "Configuring FFmpeg for ${ABI}..."
    ./configure \
        --prefix="${PREFIX}" \
        --target-os=android \
        --arch=${ARCH} \
        --cpu=${CPU} \
        --enable-cross-compile \
        --cross-prefix="${TOOLCHAIN}/bin/llvm-" \
        --cc="${CC}" \
        --cxx="${CXX}" \
        --ar="${AR}" \
        --ranlib="${RANLIB}" \
        --strip="${STRIP}" \
        --enable-shared \
        --disable-static \
        --disable-programs \
        --disable-doc \
        --disable-htmlpages \
        --disable-manpages \
        --disable-podpages \
        --disable-txtpages \
        --enable-small \
        --enable-jni \
        --enable-mediacodec \
        --enable-decoder=h264_mediacodec \
        --enable-decoder=hevc_mediacodec \
        --enable-decoder=mpeg4_mediacodec \
        --enable-decoder=vp8_mediacodec \
        --enable-decoder=vp9_mediacodec \
        --enable-hwaccel=h264_mediacodec \
        --enable-hwaccel=hevc_mediacodec \
        --enable-hwaccel=mpeg4_mediacodec \
        --enable-hwaccel=vp8_mediacodec \
        --enable-hwaccel=vp9_mediacodec \
        --disable-gpl \
        --disable-nonfree \
        --enable-version3 \
        --enable-decoder=h264 \
        --enable-decoder=hevc \
        --enable-decoder=aac \
        --enable-decoder=mp3 \
        --enable-decoder=vp8 \
        --enable-decoder=vp9 \
        --enable-decoder=mpeg4 \
        --enable-decoder=mjpeg \
        --enable-decoder=png \
        --enable-encoder=aac \
        --enable-encoder=mpeg4 \
        --enable-encoder=mjpeg \
        --enable-encoder=png \
        --enable-demuxer=mov \
        --enable-demuxer=mp4 \
        --enable-demuxer=avi \
        --enable-demuxer=matroska \
        --enable-demuxer=flv \
        --enable-demuxer=mpegts \
        --enable-demuxer=mp3 \
        --enable-demuxer=aac \
        --enable-demuxer=wav \
        --enable-muxer=mp4 \
        --enable-muxer=mov \
        --enable-muxer=matroska \
        --enable-muxer=avi \
        --enable-muxer=mp3 \
        --enable-muxer=aac \
        --enable-muxer=wav \
        --enable-parser=h264 \
        --enable-parser=hevc \
        --enable-parser=aac \
        --enable-parser=vp8 \
        --enable-parser=vp9 \
        --enable-parser=mpeg4video \
        --enable-protocol=file \
        --enable-protocol=http \
        --enable-protocol=https \
        --enable-protocol=tcp \
        --enable-protocol=udp \
        --enable-filter=scale \
        --enable-filter=overlay \
        --enable-filter=crop \
        --enable-filter=trim \
        --enable-filter=rotate \
        --enable-filter=hflip \
        --enable-filter=vflip \
        --enable-filter=transpose \
        --enable-filter=fps \
        --enable-filter=setpts \
        --enable-filter=aresample \
        --enable-filter=volume \
        --enable-filter=concat \
        --enable-swscale \
        --enable-swresample \
        --enable-avfilter \
        --disable-vulkan \
        --extra-cflags="${EXTRA_CFLAGS}" \
        --extra-ldflags="${EXTRA_LDFLAGS}" \
        --disable-libx264 \
        --disable-libx265 \
        --disable-libxvid \
        --disable-libvpx \
        --disable-libfdk-aac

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
    echo ""
    ls -lh "${PREFIX}/lib"/*.so
}

# Main
main() {
    download_ffmpeg
    build_armeabi_v7a

    echo ""
    echo "========================================="
    echo "Build Complete!"
    echo "========================================="
    echo ""
    echo "Libraries are at: ${OUTPUT_DIR}/armeabi-v7a/lib/"
    echo ""
    echo "Next steps:"
    echo "  1. Copy .so files to android/app/src/main/jniLibs/armeabi-v7a/"
    echo "  2. Update build.gradle.kts"
    echo "  3. Rebuild AAB"
    echo ""
}

main

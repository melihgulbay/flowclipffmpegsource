#!/bin/bash
# FFmpeg Android Build Script for MSYS2/MinGW on Windows
# Run this from MSYS2 terminal
# This is YOUR custom build solution - no third-party wrappers

set -e

echo "========================================="
echo "FFmpeg Android Build for Windows/MSYS2"
echo "========================================="
echo ""

# Configuration
FFMPEG_VERSION="6.1"
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
BUILD_DIR="${SCRIPT_DIR}/build"
OUTPUT_DIR="${SCRIPT_DIR}/android"
SRC_DIR="${BUILD_DIR}/ffmpeg-${FFMPEG_VERSION}"

# Detect NDK path (Windows or WSL)
if [ -z "$ANDROID_NDK_ROOT" ]; then
    # Try common Windows locations
    for NDK_PATH in \
        "/c/Android/Sdk/ndk/"* \
        "/c/Users/${USER}/AppData/Local/Android/Sdk/ndk/"* \
        "/d/Android/Sdk/ndk/"*
    do
        if [ -d "$NDK_PATH" ]; then
            export ANDROID_NDK_ROOT="$NDK_PATH"
            break
        fi
    done

    if [ -z "$ANDROID_NDK_ROOT" ]; then
        echo "ERROR: ANDROID_NDK_ROOT not found!"
        echo ""
        echo "Please set it manually:"
        echo "  export ANDROID_NDK_ROOT=/c/Android/Sdk/ndk/25.2.9519653"
        echo ""
        echo "Or download NDK from:"
        echo "  https://developer.android.com/ndk/downloads"
        exit 1
    fi
fi

NDK="$ANDROID_NDK_ROOT"
echo "Using NDK: $NDK"

# Detect host system
if [ -d "${NDK}/toolchains/llvm/prebuilt/windows-x86_64" ]; then
    TOOLCHAIN="${NDK}/toolchains/llvm/prebuilt/windows-x86_64"
    HOST="windows"
elif [ -d "${NDK}/toolchains/llvm/prebuilt/linux-x86_64" ]; then
    TOOLCHAIN="${NDK}/toolchains/llvm/prebuilt/linux-x86_64"
    HOST="linux"
else
    echo "ERROR: Could not find NDK toolchain!"
    exit 1
fi

echo "Host system: $HOST"
echo "Toolchain: $TOOLCHAIN"

API=21
BUILD_ABIS=("arm64-v8a")  # Start with ARM64 only for speed

echo ""
echo "Configuration:"
echo "  FFmpeg: ${FFMPEG_VERSION}"
echo "  API Level: ${API}"
echo "  ABIs: ${BUILD_ABIS[@]}"
echo "  Output: ${OUTPUT_DIR}"
echo ""

# Create directories
mkdir -p "${BUILD_DIR}"
mkdir -p "${OUTPUT_DIR}"

# Download FFmpeg
download_ffmpeg() {
    echo "Downloading FFmpeg ${FFMPEG_VERSION}..."
    cd "${BUILD_DIR}"

    if [ ! -f "ffmpeg-${FFMPEG_VERSION}.tar.xz" ]; then
        if command -v wget &> /dev/null; then
            wget "https://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz"
        elif command -v curl &> /dev/null; then
            curl -O "https://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz"
        else
            echo "ERROR: Neither wget nor curl found!"
            echo "Install with: pacman -S wget"
            exit 1
        fi
    fi

    if [ ! -d "${SRC_DIR}" ]; then
        echo "Extracting..."
        tar -xf "ffmpeg-${FFMPEG_VERSION}.tar.xz"

        # Apply Windows-specific patches if needed
        if [ "$HOST" = "windows" ]; then
            echo "Applying Windows patches..."
            cd "${SRC_DIR}"
            # Fix line endings
            find . -name "*.c" -o -name "*.h" | xargs dos2unix 2>/dev/null || true
        fi
    fi
}

# Build for ABI
build_abi() {
    local ABI=$1
    local ARCH=""
    local CPU=""
    local TARGET=""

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
            ;;
        x86_64)
            ARCH="x86_64"
            CPU="x86-64"
            TARGET="x86_64-linux-android"
            ;;
    esac

    local PREFIX="${OUTPUT_DIR}/${ABI}"

    # Compiler paths (handle .exe on Windows)
    local CC="${TOOLCHAIN}/bin/${TARGET}${API}-clang"
    local CXX="${TOOLCHAIN}/bin/${TARGET}${API}-clang++"
    local AR="${TOOLCHAIN}/bin/llvm-ar"
    local RANLIB="${TOOLCHAIN}/bin/llvm-ranlib"
    local STRIP="${TOOLCHAIN}/bin/llvm-strip"

    if [ "$HOST" = "windows" ]; then
        CC="${CC}.cmd"
        CXX="${CXX}.cmd"
        AR="${AR}.exe"
        RANLIB="${RANLIB}.exe"
        STRIP="${STRIP}.exe"
    fi

    echo ""
    echo "========================================="
    echo "Building FFmpeg for ${ABI}"
    echo "========================================="
    echo "Target: ${TARGET}"
    echo "Output: ${PREFIX}"
    echo ""

    mkdir -p "${PREFIX}"

    cd "${SRC_DIR}"
    make distclean 2>/dev/null || true

    # Optimized configure for video editor use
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
        --nm="${TOOLCHAIN}/bin/llvm-nm" \
        --enable-shared \
        --disable-static \
        --disable-programs \
        --disable-doc \
        --enable-small \
        --disable-gpl \
        --disable-nonfree \
        --enable-version3 \
        --enable-jni \
        --enable-mediacodec \
        --enable-hwaccels \
        --enable-decoder=h264_mediacodec,hevc_mediacodec,mpeg4_mediacodec,vp8_mediacodec,vp9_mediacodec \
        --enable-decoder=h264,hevc,aac,mp3,vp8,vp9,mpeg4,mjpeg,png \
        --enable-encoder=aac,mpeg4,mjpeg,png \
        --enable-demuxer=mov,mp4,avi,matroska,flv,mpegts,mp3,aac,wav \
        --enable-muxer=mp4,mov,matroska,avi,mp3,aac,wav \
        --enable-parser=h264,hevc,aac,vp8,vp9,mpeg4video \
        --enable-protocol=file,http,https,tcp,udp \
        --enable-filter=scale,overlay,crop,trim,rotate,hflip,vflip,transpose,fps,setpts,aresample,volume,concat \
        --enable-swscale \
        --enable-swresample \
        --enable-avfilter \
        --extra-cflags="-O3 -fPIC -DANDROID -D__ANDROID_API__=${API}" \
        --extra-ldflags="-lm -llog -landroid" \
        --disable-libx264 \
        --disable-libx265 \
        --disable-libxvid \
        --disable-libvpx \
        --disable-libfdk-aac

    echo ""
    echo "Compiling... (this takes 10-20 minutes)"
    make -j$(nproc 2>/dev/null || echo 4)

    echo ""
    echo "Installing..."
    make install

    echo ""
    echo "Stripping symbols..."
    ${STRIP} "${PREFIX}/lib"/*.so 2>/dev/null || true

    # Show results
    echo ""
    echo "✓ Build complete!"
    echo ""
    ls -lh "${PREFIX}/lib"/*.so
    echo ""
    echo "Installed to: ${PREFIX}"
}

# Main
main() {
    download_ffmpeg

    for ABI in "${BUILD_ABIS[@]}"; do
        build_abi "${ABI}"
    done

    echo ""
    echo "========================================="
    echo "✓ FFmpeg Build Complete!"
    echo "========================================="
    echo ""

    for ABI in "${BUILD_ABIS[@]}"; do
        if [ -d "${OUTPUT_DIR}/${ABI}/lib" ]; then
            SO_COUNT=$(ls "${OUTPUT_DIR}/${ABI}/lib"/*.so 2>/dev/null | wc -l || echo 0)
            echo "  ${ABI}: ${SO_COUNT} libraries"
        fi
    done

    echo ""
    echo "Output: ${OUTPUT_DIR}"
    echo ""
    echo "Next: flutter build apk"
    echo ""
}

main "$@"


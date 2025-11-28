#!/bin/bash
# Docker build script for FFmpeg Android
# This runs inside the Docker container

set -e

echo "========================================="
echo "FFmpeg Android Build (Docker)"
echo "========================================="
echo ""

NDK="${ANDROID_NDK_ROOT}"
TOOLCHAIN="${NDK}/toolchains/llvm/prebuilt/linux-x86_64"
API="${API_LEVEL:-21}"
FFMPEG_DIR="/build/ffmpeg-${FFMPEG_VERSION}"
OUTPUT_BASE="/output"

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

    local PREFIX="${OUTPUT_BASE}/${ABI}"
    local CC="${TOOLCHAIN}/bin/${TARGET}${API}-clang"
    local CXX="${TOOLCHAIN}/bin/${TARGET}${API}-clang++"

    echo ""
    echo "Building for ${ABI}..."
    echo "Target: ${TARGET}"
    echo ""

    mkdir -p "${PREFIX}"
    cd "${FFMPEG_DIR}"
    make distclean 2>/dev/null || true

    ./configure \
        --prefix="${PREFIX}" \
        --target-os=android \
        --arch=${ARCH} \
        --cpu=${CPU} \
        --enable-cross-compile \
        --cross-prefix="${TOOLCHAIN}/bin/llvm-" \
        --cc="${CC}" \
        --cxx="${CXX}" \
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
        --disable-everything

    echo "Compiling..."
    make -j$(nproc)

    echo "Installing..."
    make install

    echo "Stripping..."
    ${TOOLCHAIN}/bin/llvm-strip "${PREFIX}/lib"/*.so

    echo "✓ ${ABI} complete"
    ls -lh "${PREFIX}/lib"/*.so
}

# Build for ARM64 (primary target)
build_abi "arm64-v8a"

# Optional: Build for ARMv7
# build_abi "armeabi-v7a"

echo ""
echo "========================================="
echo "Build Complete!"
echo "========================================="
echo "Output: ${OUTPUT_BASE}"
echo ""
ls -lh ${OUTPUT_BASE}/*/lib/*.so
echo ""
# FFmpeg Android Builder - Docker Image
# YOUR OWN SOLUTION - Build FFmpeg for Android in isolated environment
# Usage: docker build -t ffmpeg-android-builder .
#        docker run -v $(pwd)/android:/output ffmpeg-android-builder

FROM ubuntu:22.04

# Prevent interactive prompts
ENV DEBIAN_FRONTEND=noninteractive

# Install build dependencies
RUN apt-get update && apt-get install -y \
    build-essential \
    wget \
    curl \
    tar \
    xz-utils \
    yasm \
    nasm \
    pkg-config \
    git \
    unzip \
    && rm -rf /var/lib/apt/lists/*

# Download and install Android NDK
ENV ANDROID_NDK_VERSION=r25c
ENV ANDROID_NDK_ROOT=/opt/android-ndk
RUN wget -q https://dl.google.com/android/repository/android-ndk-${ANDROID_NDK_VERSION}-linux.zip && \
    unzip -q android-ndk-${ANDROID_NDK_VERSION}-linux.zip && \
    mv android-ndk-${ANDROID_NDK_VERSION} ${ANDROID_NDK_ROOT} && \
    rm android-ndk-${ANDROID_NDK_VERSION}-linux.zip

# FFmpeg configuration
ENV FFMPEG_VERSION=6.1
ENV API_LEVEL=21

# Create build directory
WORKDIR /build

# Download FFmpeg source
RUN wget https://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz && \
    tar -xf ffmpeg-${FFMPEG_VERSION}.tar.xz && \
    rm ffmpeg-${FFMPEG_VERSION}.tar.xz

# Build script
COPY docker-build.sh /build/docker-build.sh
RUN chmod +x /build/docker-build.sh

# Output directory
RUN mkdir -p /output

# Set entrypoint
ENTRYPOINT ["/build/docker-build.sh"]


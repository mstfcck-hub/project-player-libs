#!/bin/bash
# Builds the FFmpeg static libraries for this module (README.md). Run it once on a new machine and in CI.
# Without them the module has no native code and the app plays as before (FfmpegLibrary.isAvailable() is false).
set -eu

# The FFmpeg version that Media3 recommends (libraries/decoder_ffmpeg/README.md at Media3 1.11.1): release/6.0.
FFMPEG_COMMIT=573f2b81ebd97da81def2ba762e81b0328547004
# Must match ndkVersion in build.gradle.kts.
NDK_VERSION=30.0.16248370
# Must not be greater than minSdk.
ANDROID_ABI=24
# LGPL only: build_ffmpeg.sh never sets --enable-gpl or --enable-nonfree.
# mp3 decodes MPEG audio layers I, II and III: Media3 asks for it for MP2 too (FfmpegLibrary.getCodecName).
ENABLED_DECODERS=(ac3 eac3 mp3)

JNI="$(cd "$(dirname "$0")/src/main/jni" && pwd)"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
# Always this NDK: a GitHub runner sets ANDROID_NDK_HOME to its own, other version.
NDK="$SDK/ndk/$NDK_VERSION"
[[ -d "$NDK" ]] || { echo "NDK $NDK_VERSION is missing in $SDK/ndk. Install it with: sdkmanager \"ndk;$NDK_VERSION\"" >&2; exit 1; }
case "$(uname -s)" in
    Darwin) HOST=darwin-x86_64 ;;
    *) HOST=linux-x86_64 ;;
esac

if [[ -d "$JNI/ffmpeg/android-libs" ]]; then
    echo "FFmpeg is already built in $JNI/ffmpeg/android-libs"
    exit 0
fi
if [[ ! -d "$JNI/ffmpeg/.git" ]]; then
    git init -q "$JNI/ffmpeg"
    git -C "$JNI/ffmpeg" fetch -q --depth 1 https://github.com/FFmpeg/FFmpeg.git "$FFMPEG_COMMIT"
    git -C "$JNI/ffmpeg" checkout -q FETCH_HEAD
fi
"$JNI/build_ffmpeg.sh" "$JNI/.." "$NDK" "$HOST" "$ANDROID_ABI" "${ENABLED_DECODERS[@]}"

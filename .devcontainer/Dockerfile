# Dev container image for the Android packages: JDK, Android SDK, NDK and CMake on the Dev Containers base image.
# linux/amd64 only: the Android SDK build tools and the NDK for Linux are x86_64 programs (no Linux arm64 build).
# On a Mac with Apple silicon, Docker runs this image with emulation.
FROM --platform=linux/amd64 eclipse-temurin:21-jdk-noble AS jdk

FROM --platform=linux/amd64 mcr.microsoft.com/devcontainers/base:ubuntu
# make and a host C compiler for the FFmpeg configure and build (android/media3-ffmpeg-decoder/setup_ffmpeg.sh).
RUN apt-get update && apt-get install -y --no-install-recommends build-essential && rm -rf /var/lib/apt/lists/*
# The same JDK as CI (.github/workflows/android-media3-ffmpeg-decoder.yml): Temurin 21.
ENV JAVA_HOME=/opt/java/openjdk
COPY --from=jdk $JAVA_HOME $JAVA_HOME
ENV ANDROID_HOME=/opt/android-sdk
ENV PATH=$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH
# The packages of android/media3-ffmpeg-decoder: compileSdk 37, the NDK of setup_ffmpeg.sh and the CMake of
# build.gradle.kts. Keep the NDK and CMake versions equal to the workflow. AGP downloads other packages it needs.
# Output stays visible: sdkmanager can skip an unknown package name without a failure.
RUN mkdir -p $ANDROID_HOME/cmdline-tools && cd /tmp \
 && curl -fsSL -o tools.zip https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip \
 && unzip -q tools.zip && mv cmdline-tools $ANDROID_HOME/cmdline-tools/latest && rm tools.zip \
 && yes | sdkmanager --licenses > /dev/null \
 && sdkmanager "platforms;android-37.0" "ndk;30.0.16248370" "cmake;3.22.1"

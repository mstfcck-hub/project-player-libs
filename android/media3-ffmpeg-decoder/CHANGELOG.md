# Changelog: android/media3-ffmpeg-decoder

Newest first.

## 1.11.1-lgpl.6

- New FFmpeg decoder `mp3`. It decodes MPEG audio layers I, II and III. Media3 uses this name for MP2 too, so ExoPlayer plays MP2 channels on a TV without an MP2 decoder.
- The workflow checks that each `libffmpegJNI.so` has the three decoders.
- FFmpeg is built with NDK 30.0.16248370, as the README says. Before, the GitHub runner built it with its own NDK (clang 18), because the script took `ANDROID_NDK_HOME`. The script stops now when the NDK is missing, and the workflow checks the compiler.
- Same FFmpeg commit, Media3 files and flags.

## 1.11.1-lgpl.5

- The release has the function names of `libffmpegJNI.so`: `media3-ffmpeg-decoder-<version>-native-symbols.zip` beside the AAR in the Maven repository. Play Console needs them to show a readable native crash.
- The workflow checks that each symbol file has the build ID of its library, and that the library in the AAR has no symbol table.
- Same FFmpeg commit, decoders, Media3 files and flags.

## 1.11.1-lgpl.4

- The Maven group is `com.mstfcck.player.libs`, as the package name of the app. Change it in the app together with the version.
- The POM has its licences: `LGPL-2.1-or-later` (FFmpeg) and `Apache-2.0` (the Media3 files).
- Same FFmpeg commit, decoders, Media3 files, NDK and flags. The code of the library does not change.

## 1.11.1-lgpl.3

- NDK 23.1.7779620 → 30.0.16248370 (newest stable NDK, r30). NDK r28+ aligns shared libraries to 16 KB by default, so the two linker flags of 1.11.1-lgpl.2 are removed. The workflow alignment check stays and now checks only arm64-v8a: the rule is for 64-bit libraries, and NDK r28+ keeps 4 KB alignment for armeabi-v7a.
- Android Gradle Plugin 9.5.1 → 9.5.3, Gradle 9.9.1 → 9.9.3 (patch releases).
- Same FFmpeg commit (head of `release/6.0`, the version that the Media3 README recommends), decoders and Media3 files. Media3 tests this build on NDK r26b (decoder_ffmpeg README); r30 is newer than that.

## 1.11.1-lgpl.2

- `libffmpegJNI.so` has 16 KB ELF alignment (`-Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=16384` in `CMakeLists.txt`). Google Play requires 16 KB page support for the 64-bit libraries of apps with targetSdk 35+ ([page sizes guide](https://developer.android.com/guide/practices/page-sizes)). `1.11.1-lgpl.1` was 4 KB aligned (`LOAD` align `0x1000`).
- The workflow fails when a `.so` in the AAR has a `LOAD` segment aligned to less than 16 KB.
- Same NDK (23.1.7779620), FFmpeg commit and decoders. Only the linker flags changed.

## 1.11.1-lgpl.1

- Media3 `decoder_ffmpeg` 1.11.1 with FFmpeg 6.0 (`release/6.0`, commit `573f2b81`), only the `ac3` and `eac3` decoders, ABIs armeabi-v7a and arm64-v8a.

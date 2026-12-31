# android/media3-ffmpeg-decoder

The Media3 FFmpeg audio decoder. ExoPlayer in the Frosthour app decodes AC-3, E-AC-3 and MPEG audio (MP2, and MP1 and MP3) with it when the TV has no decoder for them. For AC-3 and E-AC-3 the audio output must also take only PCM (for example a Bluetooth speaker). Maven coordinates: `com.mstfcck.player.libs:media3-ffmpeg-decoder:<version>` (version scheme: [README.md](../../README.md#versions)).

## Source

- The Java and JNI files are a copy of [androidx/media `libraries/decoder_ffmpeg` at 1.11.1](https://github.com/androidx/media/tree/1.11.1/libraries/decoder_ffmpeg) (Apache 2.0). Google does not publish this module on Maven. Copy the files again when you update Media3.
- Not copied: `ExperimentalFfmpegVideoRenderer` (we do not decode video with FFmpeg).
- Changed: `src/main/jni/build_ffmpeg.sh` builds only `armeabi-v7a` and `arm64-v8a` (the ABIs of the app).
- 16 KB ELF alignment: NDK r28 and newer link 64-bit shared libraries with 16 KB alignment by default (armeabi-v7a stays 4 KB; the rule is for 64-bit only) ([page sizes guide](https://developer.android.com/guide/practices/page-sizes)). Google Play requires it for 64-bit libraries. FFmpeg goes in as static libraries, so only the final link of `libffmpegJNI.so` sets it. The workflow checks the `LOAD` alignment of each arm64-v8a `.so` in the AAR.

## Build

```bash
./setup_ffmpeg.sh
./gradlew publishReleasePublicationToMavenRepository   # AAR into m2/
```

The script fetches FFmpeg `release/6.0` at a fixed commit (the version that the Media3 README recommends) and builds static libraries with NDK 30.0.16248370 and `ANDROID_ABI=24` (our minSdk). Gradle then builds `libffmpegJNI.so` with CMake 3.22.1. Without the FFmpeg build the Gradle build fails, so a release never has an AAR without native code. The workflow `.github/workflows/android-media3-ffmpeg-decoder.yml` does the same on GitHub. Run the commands in this folder.

## Symbols

The library in the AAR is stripped. Its function names are in `media3-ffmpeg-decoder-<version>-native-symbols.zip` beside the AAR (Maven classifier `native-symbols`), as `<abi>/libffmpegJNI.so.sym`, in the format of the Android Gradle Plugin for `SYMBOL_TABLE`. The app puts them into its App Bundle for Play Console.

## Licence (LGPL)

- FFmpeg is LGPL 2.1 or later when it is built without `--enable-gpl` and `--enable-nonfree`. `build_ffmpeg.sh` sets neither.
- FFmpeg is linked statically into `libffmpegJNI.so`. Each release has the source of everything in that library: FFmpeg (commit in `setup_ffmpeg.sh`) and this folder (`ffmpeg_jni.cc` and the Java files are Apache 2.0). A user can build the library again with these files and replace `lib/<abi>/libffmpegJNI.so` in the APK (sign the APK again).
- Patents (checked on 2026-11-18 in public sources, not legal advice):
  - AC-3: Fedora added the a52dec AC-3 decoder in 2017 because "the last standards essential patent" had expired ([Fedora legal list](https://lists.fedorahosted.org/archives/list/legal@lists.fedoraproject.org/thread/PBHKI2U5MKMWMWELKKH5NQ5FMFP4LCSM/)). That review covered a52dec, not FFmpeg.
  - E-AC-3: [US7516064B2](https://patents.google.com/patent/US7516064B2/en) (Dolby) is "Expired - Lifetime" since 2026-01-30. [Phoronix](https://www.phoronix.com/news/Dolby-Digital-Plus-E-AC3-2026) reports it as possibly the last E-AC-3 patent. Fedora Legal has not confirmed this.
  - Not checked for AC-3 and E-AC-3: patents outside the US, and the full patent family.
  - MP1, MP2 and MP3 (checked on 2026-12-31). Both licence programmes ended: [Sisvel](https://www.sisvel.com/licensing-programmes/legacy-programs/mpeg-audio/) (Philips, TDF, IRT, BRW) writes "The Audio MPEG licensing programme is no longer active", and [Technicolor and Fraunhofer](https://www.iis.fraunhofer.de/en/ff/amm/consumer-electronics/mp3.html) ended theirs on 2017-04-23, when "the last of the core mp3 patents" of it [expired](https://www.audioblog.iis.fraunhofer.com/mp3-software-patents-licenses). Google Patents shows each US patent of the two programmes that we opened as expired; the last ones on 2017-04-09 ([US5960037A](https://patents.google.com/patent/US5960037A/en)) and 2017-04-16 ([US6009399A](https://patents.google.com/patent/US6009399A/en)).
  - MP1, MP2 and MP3, not certain: Fraunhofer writes that some implementation-specific patents can still exist. The full list of patents outside the US was not checked.
  - libVLC (../libvlc) ships FFmpeg decoders for the same formats: ac3, eac3, mp1float, mp2float and mp3float.
- Do not use the "Dolby" name or logo in the app or the store listing (trademark). Use the codec names AC-3 and E-AC-3.

## Licence texts

[LICENSES](LICENSES): LGPL 2.1 (FFmpeg), Apache 2.0 (the Media3 files).

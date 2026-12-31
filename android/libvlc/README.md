# android/libvlc

libVLC for Android, built from source with the VideoLAN build system, without GPL code. The Frosthour app uses it as its fallback player engine. Maven coordinates: `org.videolan.android:libvlc-all:<version>` (version scheme: [README.md](../../README.md#versions)).

## Why we do not use the Maven Central build

- `org.videolan.android:libvlc-all` on Maven Central has the label "LGPL 2.1", but its `libvlc.so` contains GPL code. Examples: x264 (214 `x264_*` symbols in arm64 3.7.7), libdvdread/libdvdnav (`DVDOpen`, `dvdnav_*`), libpostproc (`pp_postprocess`), libzvbi (`vbi_*`).
- Reason: the VideoLAN release jobs run `compile.sh` with prebuilt contribs and the default contrib licence `g` (GPL 3). See `buildsystem/gitlab/.gitlab-ci.yml` (`.build-libs-base`) and `buildsystem/compile.sh --help` in [vlc-android](https://code.videolan.org/videolan/vlc-android/-/tree/libvlc-3.7.8).

## What the build does

`setup_libvlc.sh` (constants at the top of the file):

- Fetches [vlc-android](https://code.videolan.org/videolan/vlc-android/) at the tag `libvlc-3.7.8`. `compile.sh --init` then fetches [libvlcjni](https://code.videolan.org/videolan/libvlcjni) at the commit that compile.sh pins, and VLC 3.0.x with the VideoLAN patches.
- Runs `RELEASE=1 ./buildsystem/compile.sh -l -a <abi> release --license l` in the Docker images of the vlc-android CI at that tag: `vlc-debian-android-3.0` (NDK 21) for `armeabi-v7a`, `vlc-debian-android` (NDK 27-29) for `arm64-v8a`.
- `RELEASE=1` in the environment builds VLC in release mode: `-DNDEBUG`, `-O3`, `NDK_DEBUG=0`, no `--enable-debug` (so `assert()` does nothing). `compile.sh` reads its `release` argument for itself only; libvlcjni `compile-libvlc.sh` reads `RELEASE` from the environment (`AVLC_RELEASE=$RELEASE`). Without it the build keeps the VLC run-time assertions and aborts the app on them (for example `SegmentList.cpp` with a live HLS gap). The Maven Central build has the same gap.
- `--license l` (LGPL 3 + ad-clauses): the contribs are built with `--disable-gpl --enable-ad-clauses`. VLC is configured without `--enable-dvdread`. `--license a` (LGPL 2.1) is not enough: it leaves out nettle and gmp (LGPL 3 or GPL 2), so GnuTLS, the only TLS module of libVLC 3, is not built and libVLC cannot open https streams (`contrib/src/gnutls/rules.mak`: "nettle/gmp can't be used with the LGPLv2 license").
- No `-t`: all contribs are built from source. The prebuilt contribs of VideoLAN are GPL builds.
- The licence option does not change the VLC modules. In VLC 3.0 a module is LGPL 2.1+ unless its source sets `VLC_MODULE_LICENSE VLC_LICENSE_GPL_2_PLUS` (`include/vlc_plugin.h`). compile-libvlc.sh links 11 such modules: `dolby_surround_decoder`, `dummy`, `file_logger`, `headphone_channel_mixer`, `lua`, `mono`, `rotate`, `stream_out_cycle`, `stream_out_rtp`, `syslog`, `vod_rtsp`. Also `zvbi` (teletext): it links libzvbi, which has GPL-2 files (`src/packet-830.*`, `src/pdc.*`, zvbi `COPYING.md`), although VLC does not mark the zvbi contrib as GPL. The LGPL module `telx` still decodes teletext subtitles. The app uses none of these 12 modules. The script adds them to `VLC_MODULE_BLACKLIST` in compile-libvlc.sh (the VideoLAN list of modules that are not linked).
- The script also leaves out the LGPL modules that a TV stream never needs (`UNUSED_MODULES`, see [Formats](#formats)).
- Without the `lua` module nothing reads the Lua scripts (most are GPL 2+). The AAR has no `assets/lua`.
- Applies our libvlcjni patches from [patches/](patches) and our VLC patches from [patches/vlc/](patches/vlc) (to `libvlcjni/vlc`) after `compile.sh --init` (each patch file says why, the upstream state, and when to remove it). Every changed file carries a change notice (LGPL 2.1 section 2a).
- Publishes one AAR with both ABIs, as the VideoLAN `publish_libs` job does: `GRADLE_ABI=ALL ./gradlew -p libvlcjni publishToMavenLocal`.

- Writes `LGPL-3.0-or-later` into the POM. VideoLAN writes LGPL 2.1, but this build holds LGPL 3.0 parts (nettle, gmp, live555).

## Formats

This build is for TV channels, catch-up, recordings and films. It does not open every file that VLC opens. Each decoder, demuxer and access module that nobody needs is code that a hostile stream could reach.

| Part | In the build |
|---|---|
| Addresses | http, https, HLS, DASH, Smooth Streaming, rtsp, rtp, udp, rist, rtmp, mms, local files |
| Containers | MPEG-TS, MPEG-PS, MP4 (also fragmented), MKV and WebM, FLV, AVI, ASF, Ogg, FLAC, raw H.264, HEVC, MPEG video, AAC, MP3, AC-3, E-AC-3 and DTS, MJPEG |
| Video | H.264, HEVC, AV1, VP8, VP9, VP6, MPEG-1, MPEG-2, MPEG-4, H.263, Sorenson H.263, MS MPEG-4 v2 and v3, VC-1, WMV 1 to 3, MJPEG, AVS (CAVS) |
| Audio | AAC, AAC-LATM, HE-AAC, MP1, MP2, MP3, AC-3, E-AC-3, DTS, TrueHD, MLP, Opus, Vorbis, FLAC, WMA 1, 2 and Pro, PCM, SMPTE 302M |
| Subtitles | DVB, teletext, CEA-608 and CEA-708, SCTE-27, PGS, DVD, SRT, SSA and ASS, WebVTT, TTML, MP4 timed text |

Not in the build: file shares, discs, TV tuners, archives, pictures, game and tracker music, RealMedia, streaming to other devices, network discovery, file tags, 3D audio, and all encoders and muxers.

Two lists make this:
- `UNUSED_MODULES` in `setup_libvlc.sh`: VLC modules that are not linked.
- `patches/vlc/0008-contrib-ffmpeg-tv-formats.patch`: the FFmpeg parts that are built.

To add a format, change the list, add the format to the table, and play a test stream of it on a TV.

## Patches

| Patch | What | Remove when |
|---|---|---|
| [0001-media-live-tracks.patch](patches/0001-media-live-tracks.patch) | libvlcjni `Media.getTracks()` reads the tracks from libVLC on each call (no cache) and is public, as in libvlcjni master. The cached list kept width 0 when it was read before the decoder knew the format. | We move to a stable libVLC 4 (libvlcjni master reads the live list). |
| [0002-subtitle-text-event.patch](patches/0002-subtitle-text-event.patch) | libvlcjni `MediaPlayer.Event.SubtitleText` (0x11f) with `getSubtitleText()`, from the libVLC event of `vlc/0003`. | Together with `vlc/0003`. |
| [vlc/0001-es-out-no-drain-on-stop.patch](patches/vlc/0001-es-out-no-drain-on-stop.patch) | VLC `src/input/es_out.c`: a stopped input does not ask its decoders to drain. Before, `stop()` and a new media of a live stream often waited up to 2 s while the audiotrack output played its 2 s buffer. | We move to a stable libVLC 4 (its audio drain does not block). |
| [vlc/0002-android-display-keep-last-picture.patch](patches/vlc/0002-android-display-keep-last-picture.patch) | VLC `modules/video_output/android/display.c`: `Close()` keeps the last picture of an opaque (MediaCodec) surface instead of clearing it to black. | libVLC can keep the last picture by an option. |
| [vlc/0003-subtitle-text-event.patch](patches/vlc/0003-subtitle-text-event.patch) | VLC `src/video_output/vout_subpictures.c`, `lib/media_player.c`: the new libVLC event `libvlc_MediaPlayerSubtitleText` with the text of the text subtitles on screen (media player variable `sub-text`). `spu_Render()` returns no subpicture when no region was rendered, so with `--text-renderer=none` a text subtitle does not fill the subtitles surface. Image subtitles are still drawn by libVLC. | libVLC gives the subtitle text by its public API. |
| [vlc/0004-avformat-subrip-to-subt.patch](patches/vlc/0004-avformat-subrip-to-subt.patch) | VLC `modules/codec/avcodec/fourcc.c`: `AV_CODEC_ID_SUBRIP` maps to `VLC_CODEC_SUBT`. Before, an MKV stream that VLC opened with avformat (a server without byte ranges) listed its SRT track, but no decoder opened. | VLC maps `AV_CODEC_ID_SUBRIP`. |
| [vlc/0005-contrib-ffmpeg-8.1.4.patch](patches/vlc/0005-contrib-ffmpeg-8.1.4.patch) | VLC `contrib/src/ffmpeg`: FFmpeg 8.1.4 in place of 8.1.2, for the security fixes of 8.1.3 and 8.1.4. One Windows patch of VLC is rebased, because the contrib rule applies it on every platform. | The pinned VLC commit builds FFmpeg 8.1.4 or newer. |
| [vlc/0006-adaptive-long-live-playlist.patch](patches/vlc/0006-adaptive-long-live-playlist.patch) | VLC `modules/demux/adaptive`, `dash`, `hls`, `smooth`: the numbers of a playlist are read with `std::locale::classic()`. Before, libc++ built a new locale for each number, and a live HLS playlist of 24 hours stopped every few seconds on a TV. | VLC does not build a locale for each number. |
| [vlc/0007-contrib-libxml2-2.15.4.patch](patches/vlc/0007-contrib-libxml2-2.15.4.patch) | VLC `contrib/src/libxml2`: libxml2 2.15.4 in place of 2.15.3, for its security fixes. | The pinned VLC commit builds libxml2 2.15.4 or newer. |
| [vlc/0008-contrib-ffmpeg-tv-formats.patch](patches/vlc/0008-contrib-ffmpeg-tv-formats.patch) | VLC `contrib/src/ffmpeg/rules.mak`: FFmpeg with only the decoders, parsers, demuxers and protocols of [Formats](#formats), without encoders, muxers, libgsm, openjpeg and lame. | We need all formats. |
| [vlc/0009-ogg-demux-without-libvorbis.patch](patches/vlc/0009-ogg-demux-without-libvorbis.patch) | VLC `configure.ac`: the Ogg demuxer is built without libvorbis, which has known vulnerabilities and no fixed release. FFmpeg decodes Vorbis. | libvorbis has a release with the fixes, or VLC does not use it here. |
| [vlc/0010-gnutls-share-system-trust.patch](patches/vlc/0010-gnutls-share-system-trust.patch) | VLC `modules/misc/gnutls.c`: open HTTPS connections share one list of the trusted system certificates. Before, each connection loaded all of them (135 files, about 0.1 s on a TV). | VLC shares the client credentials between connections. |
| [vlc/0011-hls-drop-audio-only-variants.patch](patches/vlc/0011-hls-drop-audio-only-variants.patch) | VLC `modules/demux/hls/playlist/Parser.cpp`: variants with only sound are not used when other variants exist, the same rule as ExoPlayer. | VLC does not start with a variant that has only sound. |
| [vlc/0012-adaptive-stop-without-network-wait.patch](patches/vlc/0012-adaptive-stop-without-network-wait.patch) | VLC `modules/demux/adaptive` and `modules/access/http`: closing an HLS stream interrupts the network reads that still run (not a DNS request). Before, `stop()` waited for them. | VLC ends the reads of the adaptive demuxer on close. |

## Build checks

The build fails when one of these checks fails (1 and 2: GPL; 3 and 4: release build; 5: FFmpeg version; 6: unused libraries; 7: POM licence; 8: symbols):

1. After each ABI: every linked VLC module (`install/lib/vlc/plugins/*.a`) declares an LGPL licence.
2. Before the AAR: `llvm-nm` finds no `x264_`, `x265_`, `DVDOpen`, `dvdnav_`, `dvdread`, `pp_postprocess`, `vbi_`, `luaL_` symbols in `libvlc.so`.

3. After each ABI: `config.h` of VLC defines `NDEBUG` (not a debug build).
4. Before the AAR: the assert text `prevSegment->getSequenceNumber() < cur->getSequenceNumber()` (`SegmentList.cpp`) is not in `libvlc.so`. The symbol `__assert2` is not tested: contribs may use it.
5. Before the AAR: `libvlc.so` holds the libavcodec version of FFmpeg 8.1.4 (`Lavc62.28.104`). Change `FFMPEG_LAVC` in the script together with the FFmpeg version.
6. Before the AAR: `llvm-nm` finds no symbol of the libraries that only `UNUSED_MODULES` use, and no Cook decoder of FFmpeg (`UNUSED_SYMBOLS` in the script). An old contrib build in the Docker volume or a new use of such a library fails the build.
7. After the AAR: the POM has the licence `LGPL-3.0-or-later`.
8. After the build of each ABI: no library of the AAR has a `.symtab` section, and each symbol file has one and has the GNU build ID of its library.

The build log also shows the contrib licence line ("Packages licensing...") and the contrib list. The list has no package that VLC marks as GPL (`REQUIRE_GPL` in `contrib/src/*/rules.mak`: a52, aribb24, dca, dvdcss, dvdnav, dvdread, faad2, freetype2 without ad-clauses, libmpeg2, mad, postproc, samplerate, sidplay2, vncclient, x262, x264, x265). FFmpeg inside libVLC is built with `CONFIG_GPL 0` and `CONFIG_NONFREE 0`.

## Symbols

- The libraries in the AAR are stripped, so a crash in them shows only addresses. The function names are in `libvlc-all-<version>-native-symbols.zip` beside the AAR (Maven classifier `native-symbols`), as `<abi>/<library>.so.sym`.
- A symbol file is the library as `ndk-build` links it, without the debug data for source lines (`llvm-objcopy --strip-debug`). This is the format that the Android Gradle Plugin makes for `debugSymbolLevel = "SYMBOL_TABLE"` (`ExtractNativeDebugMetadataTask.kt`, AGP 9.5.3).
- The app puts the files into its App Bundle for Play Console. A TV does not download them.
- `libc++_shared.so` for `armeabi-v7a` has no symbol file: NDK 21 delivers it stripped.
- A symbol file fits only the build that made it. The build ID connects the two.

## Ad-clauses

`--enable-ad-clauses` (contrib `bootstrap`: "configure to build packages with advertising clauses") lets the contrib system use packages whose licence asks for a credit notice. In VLC 3.0 only FreeType uses it: without ad-clauses FreeType needs the GPL (`contrib/src/freetype2/rules.mak`). With it, FreeType is used under the FreeType License (FTL), which asks for a credit in the documentation of the product. The notices are in [LICENSES/THIRD_PARTY.md](LICENSES/THIRD_PARTY.md).

## Build on a computer

```bash
./setup_libvlc.sh             # both ABIs, then m2/
./setup_libvlc.sh abi arm     # one ABI (arm or arm64), into out/jni/
./setup_libvlc.sh publish     # AAR from out/jni/ into m2/
./setup_libvlc.sh source      # source archive into out/
```

Run the commands in this folder. Needs Docker. On a Mac with Apple silicon, Docker runs the amd64 images with emulation (about 1 hour per ABI).

## Replace libvlc.so in the app

`libvlc.so`, `libvlcjni.so` and `libc++_shared.so` are separate files in the APK (`lib/<abi>/`). Build them with this script (you can change the source first), put them in the APK in place of the old files, and sign the APK again. The Java part (`org.videolan.libvlc`) is the libvlcjni source at the pinned commit with our patches; it is in the source archive of each release.

## Licence texts

[LICENSES](LICENSES): LGPL 3.0 and GPL 3.0 (LGPL 3.0 is GPL 3.0 with extra permissions; LGPL 3.0 section 4b asks to give both), LGPL 2.1, and [THIRD_PARTY.md](LICENSES/THIRD_PARTY.md) with the notices of the contribs.

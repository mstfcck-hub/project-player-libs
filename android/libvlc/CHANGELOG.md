# Changelog: android/libvlc

Newest first.

## 3.7.8-lgpl.11

- VLC patch `vlc/0012-adaptive-stop-without-network-wait.patch`: `stop()` of an HLS channel ends the playlist and segment requests that still run. Before, it waited until they ended, up to 3.5 s in the lab on the test TV. A DNS request that already runs still ends by itself.
- The VLC commit, the other patches, the contribs, the module list and the Docker images do not change.

## 3.7.8-lgpl.10

- The release has the function names of `libvlc.so`, `libvlcjni.so` and, for arm64-v8a, `libc++_shared.so`: `libvlc-all-<version>-native-symbols.zip` beside the AAR in the Maven repository. Play Console needs them to show a readable native crash ([README.md, Symbols](README.md#symbols)). Before, the build threw them away.
- `libc++_shared.so` for arm64-v8a is stripped. NDK 29 puts it into the AAR with about 8 MB of debug data. Its code does not change.
- New build checks: no library in the AAR has a symbol table, and each symbol file has the build ID of its library.
- The VLC commit, the patches, the contribs, the module list and the Docker images do not change.

## 3.7.8-lgpl.9

- VLC patch `vlc/0010-gnutls-share-system-trust.patch`: open HTTPS connections share one list of the trusted system certificates. Before, each connection loaded all of them, about 0.1 s each on the test TV, 2 to 4 times for each HLS channel. The checks of certificates and host names do not change.
- VLC patch `vlc/0011-hls-drop-audio-only-variants.patch`: an HLS stream does not start with a variant that has only sound. Before, the picture came one segment late, and with a separate audio playlist the sound could stop after the first segment.
- The VLC commit, the contribs, the module list and the Docker images do not change.

## 3.7.8-lgpl.8

- VLC patch `vlc/0006-adaptive-long-live-playlist.patch`: a live HLS playlist of 24 hours plays. Before, it did not start on the test TV, because the reading of the playlist took all the CPU time.
- Only the formats of TV channels, catch-up, recordings and films ([README.md, Formats](README.md#formats)). More VLC modules are not linked (`UNUSED_MODULES`), and `vlc/0008-contrib-ffmpeg-tv-formats.patch` builds a short list of FFmpeg decoders and demuxers. Not linked any more: aom, bluray, fluidlite, gsm, jpeg, lame, libarchive, microdns, mysofa, openjpeg, png, protobuf, shout, spatialaudio, speex, speexdsp, taglib, theora, twolame, upnp, vorbis and vpx. FFmpeg decodes Vorbis, VP8 and VP9 now, dav1d decodes AV1.
- VLC patch `vlc/0009-ogg-demux-without-libvorbis.patch`: the Ogg demuxer does not use libvorbis 1.3.7, which has CVE-2026-137078, CVE-2026-137079 and no fixed release.
- VLC patch `vlc/0007-contrib-libxml2-2.15.4.patch`: libxml2 2.15.4 (CVE-2026-86137 to CVE-2026-86144).
- The POM has the licence `LGPL-3.0-or-later`. The licence itself does not change.
- The documents, the change notices in the patches and the Docker volume use the new name of the app and of this repository. The old Docker volume is not used any more; you can delete it.
- The build check for unused libraries looks for all of them, and there is a new check for the POM licence.
- The VLC commit, the other contribs and the Docker images do not change.

## 3.7.8-lgpl.7

- Six VLC modules are no longer linked: `sftp`, `nfs`, `smb2`, `dsm` (file shares), `gme` and `mod` (game music, tracker files). With them go libssh2 1.11.1, libnfs 6.0.2, libsmb2 6.1, libdsm, gme 0.6.5 and libmodplug, most of them with known vulnerabilities. A stream server could reach the file share modules with an HTTP redirect, for example to `sftp://`. The app never opens these addresses.
- New build check: `libvlc.so` holds no symbols of these six libraries.
- No patch changes. The VLC commit, the contribs and the Docker images do not change.
- The workflows pin each GitHub Action by commit.

## 3.7.8-lgpl.6

- VLC patch `vlc/0005-contrib-ffmpeg-8.1.4.patch`: FFmpeg 8.1.4 in place of 8.1.2. FFmpeg 8.1.3 and 8.1.4 fix vulnerabilities in decoders and demuxers, for example CVE-2026-125203 (Cook audio) and CVE-2026-125267 (APAC audio). Same FFmpeg release branch (8.1), same configure options.
- New build check: `libvlc.so` must hold the libavcodec version of FFmpeg 8.1.4 (`Lavc62.28.104`).
- The VLC commit, the other contribs and the Docker images do not change.

## 3.7.8-lgpl.5

- Release build of VLC. `setup_libvlc.sh` runs `compile.sh` with `RELEASE=1` in the environment. Before, `compile.sh` did not pass it to libvlcjni `compile-libvlc.sh`, so VLC was configured with `--enable-debug`: `assert()` active, no `-DNDEBUG`, `-O2` instead of `-O3`, `NDK_DEBUG=1`. A live HLS playlist gap aborted the app at `SegmentList.cpp:133 assertion "duration" failed`. The VideoLAN release jobs have the same gap: the Maven Central 3.7.8 build holds the same assert text.
- Two new build checks: `config.h` must define `NDEBUG` (after each ABI), and the assert text of `SegmentList.cpp` must not be in `libvlc.so` (before the AAR). The GPL checks stay.
- Performance changes with this build (no `assert()` checks, `-O3`): measure start, zap time, CPU, memory and APK size on the target TV.
- No patch changes.
- Built on a computer with Docker, not on GitHub Actions. The release files are the same kind that the workflow makes. Check on a TV before the release: no abort in 20 audio switches (demuxed HLS and muxed TS).

## 3.7.8-lgpl.4

- VLC patch `vlc/0004-avformat-subrip-to-subt.patch`: `AV_CODEC_ID_SUBRIP` maps to `VLC_CODEC_SUBT`, so the SRT subtitles of an MKV stream that VLC opens with avformat (a server without byte ranges) show again.

## 3.7.8-lgpl.3

- VLC patch `vlc/0003-subtitle-text-event.patch` and libvlcjni patch `0002-subtitle-text-event.patch`: the new event `MediaPlayer.Event.SubtitleText` gives the app the text of the text subtitles on screen, so the app can draw them in its own style. `spu_Render()` returns no subpicture when no region was rendered: with `--text-renderer=none` a text subtitle no longer fills the subtitles surface.

## 3.7.8-lgpl.2

- VLC patch `vlc/0001-es-out-no-drain-on-stop.patch`: a stopped input does not drain its decoders, so `stop()` and a new media no longer wait while the audiotrack output plays up to 2 s of queued audio.
- VLC patch `vlc/0002-android-display-keep-last-picture.patch`: the opaque Android vout keeps the last picture on close instead of a black picture.
- `setup_libvlc.sh` applies the VLC patches in `patches/vlc/` to `libvlcjni/vlc`.

## 3.7.8-lgpl.1

- libVLC 3.7.8 (vlc-android tag `libvlc-3.7.8`). Upstream changes for libVLC (libvlcjni `0b8dc65e..0c32e70a`, branch `libvlcjni-3.x`): libvlcjni writes a fontconfig configuration before libVLC starts, so subtitles get Roboto / Noto Sans for "sans-serif" or "Arial" instead of a random font from `/system/fonts` (on some devices a font without Latin characters); it adds `/product/fonts`, skips missing font folders in the font cache check, and adds `LibVLC.FONT_CONFIG_VERSION`. The VLC 3.0.x commit, the contribs and the Docker images are the same as in 3.7.7. The other changes of the tag are in the VLC app (Remote Access, UI), which we do not build.
- Our patch `0001-media-live-tracks.patch` stays: libvlcjni-3.x still caches the track list.

## 3.7.7-lgpl.2

- libvlcjni patch `0001-media-live-tracks.patch`: `Media.getTracks()` reads the tracks from libVLC on each call and is public. Before, the first list stayed, so the video size of many live streams stayed 0. The native libraries do not change.
- `setup_libvlc.sh publish` no longer deletes `vlc/share/lua` in the build tree; a later VLC build in the same tree needs it. The built files do not change.

## 3.7.7-lgpl.1

- libVLC 3.7.7 (vlc-android tag `libvlc-3.7.7`), `--license l`, contribs built from source, ABIs armeabi-v7a and arm64-v8a.
- 12 VLC modules with GPL code are not linked (README.md). No Lua scripts in the AAR.

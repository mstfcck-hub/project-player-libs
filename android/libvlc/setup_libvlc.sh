#!/bin/bash
# Builds libVLC for Android from source with the VideoLAN build system, without GPL code (README.md).
# Needs Docker. The source trees stay in the Docker volume project-player-libvlc.
#
#   setup_libvlc.sh            build both ABIs and publish the AAR into m2/ (a local build)
#   setup_libvlc.sh abi <dir>  build one ABI (arm or arm64): .so files in out/jni/<abi>, symbols in out/symbols/<abi>
#   setup_libvlc.sh publish    publish one AAR with the .so files of out/jni into m2/
#   setup_libvlc.sh source     write the source archive out/libvlc-<version>-source.tar.gz
#   setup_libvlc.sh version    print the version
set -euo pipefail

# vlc-android tag libvlc-3.7.8. It pins libvlcjni, the VLC 3.0.x commit and the VLC patches.
VLC_ANDROID_COMMIT=2ddfc41b3fbb07c29a79d08db0f14f73f663e18e
# Our own Maven version: <libVLC version>-lgpl.<n> (../../README.md, Versions). The release tag is android-libvlc-v$VERSION.
# Gradle can never take the GPL build of Maven Central (libvlc-all 3.7.8) by mistake.
VERSION=3.7.8-lgpl.11
# The images of the vlc-android CI at that tag (buildsystem/gitlab/.gitlab-ci.yml):
# NDK 21 for 32-bit (VLC_ANDROID_IMAGE_30), NDK 27-29 for 64-bit (VLC_ANDROID_IMAGE_40).
IMAGE_ARM=registry.videolan.org/vlc-debian-android-3.0:20260701183656
IMAGE_ARM64=registry.videolan.org/vlc-debian-android:20260610055743
# "l" = LGPL 3 + ad-clauses: the contribs are built with --disable-gpl --enable-ad-clauses, and VLC without
# --enable-dvdread (libvlcjni compile-libvlc.sh). The default "g" (GPL 3) is what Maven Central ships.
# Not "a" (LGPL 2.1): it leaves out nettle and gmp (LGPL 3 or GPL 2), so GnuTLS, the only TLS module of libVLC 3,
# is not built and libVLC cannot open https streams (contrib/src/gnutls/rules.mak).
LICENSE=l
# VLC modules that compile-libvlc.sh links into libvlc.so, but that bring GPL code. The app uses none of them.
# They go into the VLC_MODULE_BLACKLIST of compile-libvlc.sh (one line: the script joins the lines with "|"
# into a regular expression).
# - These declare VLC_LICENSE_GPL_2_PLUS in their source (VLC include/vlc_plugin.h: the default is LGPL 2.1+).
# - zvbi links libzvbi, which has GPL-2 files (src/packet-830.*, src/pdc.*, see zvbi COPYING.md). VLC does not mark
#   the zvbi contrib as GPL. The LGPL module telx still decodes teletext subtitles.
GPL_MODULES="dolby_surround_decoder|dummy|file_logger|headphone_channel_mixer|lua|mono|rotate|stream_out_cycle|stream_out_rtp|syslog|vod_rtsp|zvbi"

# LGPL modules that a TV stream never needs. Each one is code that a hostile stream can reach, or it brings a library.
# A module that a listed format needs must stay out of these lists (README.md, Formats).
# One line, as GPL_MODULES. The names are regular expressions for the whole module name.
# - sftp ... shm: file shares, discs, tuners and local sources. A stream server can answer with an HTTP redirect to such an
#   address. VLC follows it to every access module that it has (src/input/access.c, access_New), so a scheme check in the app
#   does not stop it.
# - archive ... xa: containers of games, disc images, tuner cards, raw files, archives and pictures.
# - adpcm ... vpx: decoders of rare formats, and second decoders. FFmpeg decodes VP8, VP9 and Vorbis, dav1d decodes AV1.
# - taglib ... microdns: file tags, cover pictures, network discovery, 3D audio.
# - access_output_.* ... stream_out_.*: streaming to other devices and files. The app records by itself.
UNUSED_MODULES="sftp|nfs|smb2|dsm|ftp|satip|dtv|dvb|vdr|libbluray|timecode|access_concat|shm"
UNUSED_MODULES+="|archive|decomp|adf|aiff|au|caf|cdg|demux_cdg|demux_chromecast|demux_stl|demuxdump|diracsys|directory_demux|dmxmus|gme|hds|image|mod|nsc|nsv|nuv|pva|rawaud|rawdv|rawvid|smf|tta|ty|vc1|vhs|vobsub|voc|wav|xa"
UNUSED_MODULES+="|adpcm|aom|cvdsub|fluidsynth|jpeg|oggspots|png|rawvideo|rtpvideo|speex|stl|subsusf|svcdsub|textst|theora|twolame|uleaddvaudio|vorbis|vpx"
UNUSED_MODULES+="|taglib|folder|upnp|microdns|spatialaudio"
UNUSED_MODULES+="|access_output_.*|mux_.*|stream_out_.*"
# Symbols that show one of the libraries of these modules in libvlc.so. publish checks that there are none: a module that
# we keep must not bring the library back, as the Ogg demuxer did with libvorbis (patches/vlc/0009).
# ff_cook_decoder: FFmpeg with all its decoders (patches/vlc/0008).
UNUSED_SYMBOLS="libssh2_|nfs_|smb2_|smb_session_|gme_|ModPlug_|archive_read_|bd_open|fluid_|gsm_|opj_|lame_|jpeg_|png_|speex_"
UNUSED_SYMBOLS+="|th_decode_|vorbis_|vpx_codec_|aom_codec_|twolame_|shout_|mdns_|Upnp|mysofa_|_ZN6TagLib|_ZN6google8protobuf|ff_cook_decoder"

# The libavcodec version of FFmpeg 8.1.4 (patches/vlc/0005-contrib-ffmpeg-8.1.4.patch), as the text in libvlc.so.
# publish checks it: an old contrib build in the Docker volume must not bring back an FFmpeg with known vulnerabilities.
FFMPEG_LAVC=Lavc62.28.104

if [[ "${1:-}" == version ]]; then echo "$VERSION"; exit 0; fi

DIR="$(cd "$(dirname "$0")" && pwd)"
# The path of DIR for `docker run -v`. The Docker host resolves a bind mount path, not this shell. In the dev
# container (.devcontainer) the Docker of the host runs the containers, and the workspace has another path on the host:
# the dev container sets both workspace paths. Elsewhere (Mac, CI) DIR is already a host path.
HOST_DIR="$DIR"
if [[ -n "${LOCAL_WORKSPACE_FOLDER:-}" && -n "${CONTAINER_WORKSPACE_FOLDER:-}" ]]; then
    HOST_DIR="$LOCAL_WORKSPACE_FOLDER${DIR#"$CONTAINER_WORKSPACE_FOLDER"}"
fi
VOLUME=project-player-libvlc
mkdir -p "$DIR/out/jni" "$DIR/m2"

run() { # <image> <command>
    docker run --rm --platform linux/amd64 -v "$VOLUME:/work" -v "$HOST_DIR:/libvlc" -e HOME=/work/home "$1" bash -c "set -e
        git config --global --add safe.directory '*'
        git config --global user.name build && git config --global user.email build@localhost
        $2"
}
# The images run as the user videolan (uid 499). Root runs only chown and the copies to the host.
as_root() { docker run --rm --platform linux/amd64 -u root -v "$VOLUME:/work" -v "$HOST_DIR:/libvlc" "$IMAGE_ARM64" bash -c "$1"; }
as_root "mkdir -p /work/home && chown 499:499 /work /work/home"
OWNER="$(id -u):$(id -g)"

# compile.sh --init fetches libvlcjni at the commit that compile.sh pins, and VLC with the VideoLAN patches.
init() { # <abi dir> <compile.sh arch>
    echo "mkdir -p /work/$1 && cd /work/$1
        if [ ! -d vlc-android/.git ]; then
            git init -q vlc-android
            git -C vlc-android fetch -q --depth 1 https://code.videolan.org/videolan/vlc-android.git $VLC_ANDROID_COMMIT
            git -C vlc-android checkout -q FETCH_HEAD
        fi
        cd vlc-android
        ./buildsystem/compile.sh --init -a $2 --license $LICENSE
        grep -qF '$GPL_MODULES' libvlcjni/buildsystem/compile-libvlc.sh ||
            sed -i '/^VLC_MODULE_BLACKLIST=\"\$/a\\    $GPL_MODULES' libvlcjni/buildsystem/compile-libvlc.sh
        grep -qF '$UNUSED_MODULES' libvlcjni/buildsystem/compile-libvlc.sh ||
            sed -i '/^VLC_MODULE_BLACKLIST=\"\$/a\\    $UNUSED_MODULES' libvlcjni/buildsystem/compile-libvlc.sh
        # Our libvlcjni patches (patches/*.patch, each explains why). Skip a patch that is already applied.
        for p in /libvlc/patches/*.patch; do
            git -C libvlcjni apply --reverse --check \$p 2>/dev/null || git -C libvlcjni apply \$p
        done
        # Our VLC patches (patches/vlc/*.patch), on the VLC tree inside libvlcjni.
        for p in /libvlc/patches/vlc/*.patch; do
            git -C libvlcjni/vlc apply --reverse --check \$p 2>/dev/null || git -C libvlcjni/vlc apply \$p
        done"
}

# Without -t the contribs are built from source: the prebuilt contribs of VideoLAN are built with the GPL licence.
# RELEASE=1 must be in the environment. compile.sh sets RELEASE=1 for its "release" argument, but it does not
# pass it to libvlcjni/buildsystem/compile-libvlc.sh (no --release there), and that script reads AVLC_RELEASE=$RELEASE.
# Without it VLC gets --enable-debug (run-time assert() active, no NDEBUG, -O2 instead of -O3) and NDK_DEBUG=1.
# VLC 3.0 has asserts that live HLS reaches (adaptive SegmentList.cpp "duration"): they abort the app.
build_abi() { # <abi dir>
    local arch abi image
    case "$1" in
        arm) arch=arm abi=armeabi-v7a image=$IMAGE_ARM ;;
        arm64) arch=arm64 abi=arm64-v8a image=$IMAGE_ARM64 ;;
        *) echo "unknown ABI dir: $1" >&2; exit 1 ;;
    esac
    run "$image" "$(init "$1" "$arch")
        if [ ! -f ../done-$VERSION ]; then
            RELEASE=1 ./buildsystem/compile.sh -l -a $arch release --license $LICENSE
            # Release check 1: configure did not run with --enable-debug. Then config.h defines NDEBUG
            # (VLC configure.ac, \"Debugging mode\") and assert() compiles to nothing.
            grep -qE '^#define NDEBUG( |\$)' libvlcjni/vlc/build-android-*/config.h ||
                { echo 'config.h has no NDEBUG: a debug build of VLC'; exit 1; }
            # Fail if a linked module still declares GPL (the plugins dir holds only the linked modules).
            cd libvlcjni/vlc/build-android-*/install/lib/vlc/plugins
            for a in *.a; do
                if strings -a \$a | grep -q 'General Public License, version 2 or later'; then echo \"GPL module: \$a\"; exit 1; fi
            done
            touch /work/$1/done-$VERSION
        fi" 2>&1 | tee "$DIR/out/$1.log"
    as_root "rm -rf /libvlc/out/jni/$abi && cp -R /work/$1/vlc-android/libvlcjni/libvlc/jni/libs/$abi /libvlc/out/jni/ &&
        rm -f /libvlc/out/jni/$abi/gdb* && chown -R $OWNER /libvlc/out/jni"
    symbols "$1" "$abi"
}

# The function names of the libraries, for readable crash reports (README.md, "Symbols"): out/symbols/<abi>/<library>.sym.
# ndk-build keeps each library with its symbols in jni/obj/local and puts a stripped copy into jni/libs. The options and the
# file name are those of the Android Gradle Plugin for SYMBOL_TABLE (ExtractNativeDebugMetadataTask.kt).
symbols() { # <abi dir> <abi>
    as_root "set -e
        from=/work/$1/vlc-android/libvlcjni/libvlc/jni/obj/local/$2 jni=/libvlc/out/jni/$2 to=/libvlc/out/symbols/$2
        build_id() { llvm-readelf -n \$1 | sed -n 's/^ *Build ID: //p'; }
        has_symbols() { llvm-readelf -SW \$1 | grep -q ' \.symtab '; }
        rm -rf \$to && mkdir -p \$to
        # NDK 29 does not strip its own libc++_shared.so. It then goes into the app with 8 MB of debug data.
        if has_symbols \$jni/libc++_shared.so; then
            llvm-objcopy --strip-debug \$jni/libc++_shared.so \$to/libc++_shared.so.sym
            llvm-strip --strip-unneeded \$jni/libc++_shared.so
        fi
        for lib in libvlc.so libvlcjni.so; do llvm-objcopy --strip-debug \$from/\$lib \$to/\$lib.sym; done
        for lib in \$jni/*.so; do
            if has_symbols \$lib; then echo \"\$lib still has symbols\"; exit 1; fi
        done
        # Play Console finds the symbols of a library by its build ID.
        for sym in \$to/*.sym; do
            lib=\$jni/\$(basename \$sym .sym)
            has_symbols \$sym || { echo \"no symbols in \$sym\"; exit 1; }
            [ -n \"\$(build_id \$sym)\" ] && [ \"\$(build_id \$sym)\" = \"\$(build_id \$lib)\" ] ||
                { echo \"\$sym is not from \$lib\"; exit 1; }
            echo \"\${sym#/libvlc/out/}: build ID \$(build_id \$sym)\"
        done
        chown -R $OWNER /libvlc/out/symbols /libvlc/out/jni"
}

# One AAR with both ABIs, as the VideoLAN publish_libs job does (GRADLE_ABI=ALL ... publishToMavenLocal).
publish() {
    for abi in armeabi-v7a arm64-v8a; do
        [[ -f "$DIR/out/jni/$abi/libvlc.so" ]] || { echo "missing out/jni/$abi/libvlc.so" >&2; exit 1; }
        [[ -f "$DIR/out/symbols/$abi/libvlc.so.sym" ]] || { echo "missing out/symbols/$abi/libvlc.so.sym" >&2; exit 1; }
    done
    run "$IMAGE_ARM64" "$(init arm64 arm64)
        # Second GPL check, on the final libraries: no symbols of the GPL libraries that the GPL build of
        # Maven Central contains (x264, x265, libdvdread/libdvdnav, libpostproc, zvbi, the lua module).
        for so in /libvlc/out/jni/*/libvlc.so; do
            bad=\$(llvm-nm -D --defined-only \$so | grep -E ' (x264_|x265_|DVDOpen|dvdnav_|dvdread|pp_postprocess|vbi_|luaL_)' || true)
            if [ -n \"\$bad\" ]; then echo \"GPL symbols in \$so:\"; echo \"\$bad\" | head; exit 1; fi
        done
        # The libraries of UNUSED_MODULES are not in the final libraries.
        for so in /libvlc/out/jni/*/libvlc.so; do
            bad=\$(llvm-nm -D --defined-only \$so | grep -E ' ($UNUSED_SYMBOLS)' || true)
            if [ -n \"\$bad\" ]; then echo \"symbols of an unused library in \$so:\"; echo \"\$bad\" | head; exit 1; fi
        done
        # Release check 2: with NDEBUG the text of an assert() of VLC is not in the binary. This is the assert before
        # SegmentList.cpp:133, which a live HLS update can reach. A contrib that calls
        # __assert2 is fine, so we test this text and not the symbol.
        for so in /libvlc/out/jni/*/libvlc.so; do
            if grep -qaF 'prevSegment->getSequenceNumber() < cur->getSequenceNumber()' \$so; then
                echo \"assert() text of VLC in \$so: a debug build\"; exit 1
            fi
        done
        # The FFmpeg in the library is the one with the security fixes (see FFMPEG_LAVC).
        for so in /libvlc/out/jni/*/libvlc.so; do
            grep -qaF '$FFMPEG_LAVC' \$so || { echo \"no $FFMPEG_LAVC in \$so: another FFmpeg version\"; exit 1; }
        done
        rm -rf libvlcjni/libvlc/jni/libs && mkdir -p libvlcjni/libvlc/jni && cp -R /libvlc/out/jni libvlcjni/libvlc/jni/libs
        sed -i \"s/libvlcVersion = '.*'/libvlcVersion = '$VERSION'/\" libvlcjni/build.gradle
        # The licence in the POM. VideoLAN writes LGPL 2.1. Our build (LICENSE=l) holds LGPL 3.0 parts: nettle, gmp, live555
        # (LICENSES/THIRD_PARTY.md), so the whole library is under LGPL 3.0 or later.
        sed -i -e 's/^POM_LICENCE_NAME=.*/POM_LICENCE_NAME=LGPL-3.0-or-later/' \
            -e 's|^POM_LICENCE_URL=.*|POM_LICENCE_URL=https://www.gnu.org/licenses/lgpl-3.0.txt|' libvlcjni/gradle.properties
        # The AAR copies the Lua scripts of vlc/share/lua into its assets. Most are GPL 2+, and without the lua
        # module nothing reads them. Move them away while Gradle runs (the VLC build needs them back).
        rm -rf libvlcjni/libvlc/assets/lua
        mv libvlcjni/vlc/share/lua libvlcjni/vlc/share/lua.off
        trap 'mv libvlcjni/vlc/share/lua.off libvlcjni/vlc/share/lua' EXIT
        rm -rf /work/m2 && GRADLE_ABI=ALL ./gradlew -Dmaven.repo.local=/work/m2 -p libvlcjni publishToMavenLocal
        grep -q '<name>LGPL-3.0-or-later</name>' /work/m2/org/videolan/android/libvlc-all/$VERSION/*.pom ||
            { echo 'the POM has another licence than LGPL-3.0-or-later'; exit 1; }"
    as_root "rm -rf /libvlc/m2/org/videolan && mkdir -p /libvlc/m2 && cp -R /work/m2/org /libvlc/m2/ && chown -R $OWNER /libvlc/m2"
    # The symbols are an extra file beside the AAR (Maven classifier native-symbols). They never go into the AAR.
    (cd "$DIR/out/symbols" && zip -qr "$DIR/m2/org/videolan/android/libvlc-all/$VERSION/libvlc-all-$VERSION-native-symbols.zip" armeabi-v7a arm64-v8a)
    echo "libVLC $VERSION: $DIR/m2"
}

# vlc-android, libvlcjni and VLC with all patches as built (also the GPL module blacklist), and the contrib source
# tarballs. Build outputs are left out. Both ABIs use the same sources.
source_archive() {
    as_root "tar -czf /libvlc/out/libvlc-$VERSION-source.tar.gz -C /work/arm64 \
        --exclude=.git --exclude=.gradle --exclude=build --exclude=.dbg --exclude='gradle-*' \
        --exclude='vlc-android/libvlcjni/vlc/build-android-*' \
        --exclude='vlc-android/libvlcjni/vlc/contrib/contrib-android-*' \
        --exclude='vlc-android/libvlcjni/vlc/contrib/*-linux-android*' \
        --exclude='vlc-android/libvlcjni/vlc/extras/tools/build' \
        --exclude='vlc-android/libvlcjni/libvlc/jni/libs' --exclude='vlc-android/libvlcjni/libvlc/jni/obj' \
        vlc-android && chown $OWNER /libvlc/out/libvlc-$VERSION-source.tar.gz"
}

case "${1:-all}" in
    all) build_abi arm; build_abi arm64; publish ;;
    abi) build_abi "${2:?ABI dir: arm or arm64}" ;;
    publish) publish ;;
    source) source_archive ;;
    *) echo "unknown command: $1" >&2; exit 1 ;;
esac

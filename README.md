# project-player-libs

Our own builds of open-source libraries that the Frosthour apps use, with their build scripts and their complete source. Each release has the built library and the source archives. The app code is not in this repository.

This project is not a part of VideoLAN, FFmpeg or Android, and they do not endorse it.

## No contributions

This repository exists so that everyone can get the source of the libraries in our apps. It does not take contributions: no pull requests, no issues and no feature requests. You can copy, change and share the code under its licences. Send a change that is useful for everyone to the upstream project.

## Packages

| Platform | Package | Maven coordinates | Latest tag | Licence |
|---|---|---|---|---|
| Android | [libvlc](android/libvlc/README.md) | `org.videolan.android:libvlc-all` | `android-libvlc-v3.7.8-lgpl.11` | LGPL 3.0+ (parts LGPL 2.1+, see [notices](android/libvlc/LICENSES/THIRD_PARTY.md)) |
| Android | [media3-ffmpeg-decoder](android/media3-ffmpeg-decoder/README.md) | `com.mstfcck.player.libs:media3-ffmpeg-decoder` | `android-media3-ffmpeg-decoder-v1.11.1-lgpl.5` | FFmpeg LGPL 2.1+, Media3 files Apache 2.0 |

## Source of a release

The source of each library is on the page of its release, beside the binary:

- libVLC: `libvlc-<version>-source.tar.gz` has the complete source as built (vlc-android, libvlcjni, VLC with all patches, and the source of every bundled library). `android-libvlc-<version>-scripts.tar.gz` has the build script and our patches.
- Media3 FFmpeg decoder: `ffmpeg-<commit>-source.tar.gz` has FFmpeg. `android-media3-ffmpeg-decoder-<version>-source.tar.gz` has the Media3 files and the build scripts.

The README of each package tells how to build it again and how to replace the library in the app.

## Licences

- Each upstream file keeps its own licence. The texts and notices are in the `LICENSES` folder of each package.
- Our patches have the licence of the file that they change.
- Our build scripts, workflows and documents: `android/libvlc` has LGPL 2.1 or later, `android/media3-ffmpeg-decoder` has Apache 2.0. Files outside these folders have Apache 2.0 ([text](android/media3-ffmpeg-decoder/LICENSES/Apache-2.0.txt)).

Versions before `android-libvlc-v3.7.8-lgpl.11` and `android-media3-ffmpeg-decoder-v1.11.1-lgpl.5` were internal test builds. They are in the changelogs only.

## Layout

`<platform>/<package>/`, for example `android/libvlc/`. Each package folder has everything for that package:

- the build script,
- `patches/` when the package changes upstream source,
- `README.md`: what it is, the upstream version, how to build it, how to replace the binary in the app,
- `LICENSES/`: all licence texts and third-party notices,
- `CHANGELOG.md`.

Each package has one workflow: `.github/workflows/<platform>-<package>.yml`.

## Versions

- Version: `<upstream version>-lgpl.<n>`, for example `3.7.7-lgpl.1`. `<n>` starts at 1 and goes up for each new build of the same upstream version (a build script change, a patch).
- Tag: `<platform>-<package>-v<version>`, for example `android-libvlc-v3.7.7-lgpl.1`. The release title is the tag.
- The version is in the package source (see its README). The workflow fails when the tag does not match it.

## Make a release

1. Change the version in the package and add an entry to its `CHANGELOG.md`. Commit.
2. Push the tag, for example `git tag android-libvlc-v3.7.7-lgpl.2 && git push origin android-libvlc-v3.7.7-lgpl.2`.
3. The workflow builds the package and makes the release. Files:
   - `<package>-<version>-m2.zip`: a Maven repository directory (AAR, POM, Gradle module file, and the function names of the native libraries: Maven classifier `native-symbols`, a zip with `<abi>/<library>.so.sym`),
   - the source archives of the library and its dependencies as built, and of the package folder,
   - `SHA256SUMS`.
4. In the app repository, change the version in `apps/android/gradle/libs.versions.toml` and the SHA-256 in `apps/android/libs/fetch_libs.sh`.

A push to a branch other than `main` that changes a package folder runs its workflow without a release. A libVLC build takes about 1 hour per ABI; the two ABIs build in parallel jobs.

## Licence duties for the apps

- Show the licence texts and notices of each package (its `LICENSES/` folder). For LGPL 3.0 show the LGPL 3.0 and the GPL 3.0 texts (LGPL 3.0 section 4b).
- Say where the source is: the releases of this repository (GPL 3.0 section 6d, for LGPL 3.0 libraries).
- Users may build a package again and replace its `.so` files in the APK.

This is not legal advice.

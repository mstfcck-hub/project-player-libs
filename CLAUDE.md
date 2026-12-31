# CLAUDE.md

Rules for Claude Code and humans in this repository.

## Purpose

- Only our own builds of third-party libraries for the Frosthour apps, and their source (licence duties).
- Never put app code here.
- This repository is for the public: LGPL 3.0 libraries need a public source download (GPL 3.0 section 6d). It takes no contributions.
- Everyone can read each file, commit message, branch, tag, release, pull request and build log here, also after a delete. Never write: names of people, e-mail addresses, quotes from chats, links to chats or sessions, issue numbers or paths of other repositories, names or addresses of our devices and computers, costs, plans. Say "the test TV", not its name.
- Pull requests are off. GitHub writes the merge commit of a pull request with the full name and e-mail address of the account, and nobody can remove it. Push a branch, wait for its build, then push the same commit to `main` as a fast-forward. Never use the merge button or an API merge.
- Commit with the GitHub login as the name and the GitHub noreply address.
- Never use a self-hosted runner here: a pull request from a stranger could run code on it.
- Never delete a release that an app version uses. Its source must stay available as long as the app version is offered, and for at least three years after its last release.

## Layout

- `<platform>/<package>/`, for example `android/libvlc/`, `android/media3-ffmpeg-decoder/`.
- Each package folder is self-contained: build script, `patches/` (when upstream source is changed), `README.md` (what, upstream version, how to rebuild, how to replace the binary), `LICENSES/` (all licence texts and third-party notices), `CHANGELOG.md` (newest first).
- One workflow per package: `.github/workflows/<platform>-<package>.yml`, with a tag filter and a `paths` filter on the package folder.
- No shared build framework or generic scripts. Extract shared code only when a second package really repeats it.

## Versions and releases

- Version: `<upstream version>-lgpl.<n>`. Tag: `<platform>-<package>-v<version>`. Release title = tag.
- Release files: the binaries (a Maven repository zip for Android), the complete source archive of what was built, `SHA256SUMS`.
- The workflow must fail when the tag does not match the version in the package source.
- Build on GitHub Actions. A computer build is for checks only.

## Licence rules

- No GPL or AGPL code. No non-free or closed dependencies.
- libVLC: `--license l` (LGPL 3 + ad-clauses), contribs from source (never `-t`), the GPL module blacklist and both build-time GPL checks (module licences, `llvm-nm` symbols) must stay. `--license a` has no TLS (no https).
- FFmpeg: never `--enable-gpl` or `--enable-nonfree`.
- The app must show LGPL 3.0 and GPL 3.0 texts, LGPL 2.1, and the notices in each `LICENSES/` folder.
- Verify every technical and licence claim in the upstream source (VideoLAN, FFmpeg, Media3, the contrib licence files). Write the source next to the claim.

## How the app uses a release

- The app pins the version and the SHA-256 of the `-m2.zip` file. It reads these modules only from that file, never from Maven Central. So never replace a file of a release: make a new version.

## Writing style

- Everything in English. Simple English (ASD-STE100 style): short sentences, active voice.

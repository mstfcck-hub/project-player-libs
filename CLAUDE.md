# CLAUDE.md

Rules for Claude Code and humans in this repository.

## Purpose

- Only our own builds of third-party libraries for the Frosthour apps, and their source (licence duties).
- Never put app code here.
- This repository is for the public: LGPL 3.0 libraries need a public source download (GPL 3.0 section 6d). It takes no contributions.
- Never use a self-hosted runner here: a pull request from a stranger could run code on it.
- Never delete a release that an app version uses. Its source must stay available as long as the app version is offered, and for at least three years after its last release.

## Private information stays out

Everyone can read each file, commit, branch, tag, release, pull request and build log here. A delete or a force push does not remove it for sure: GitHub can keep old commits, and others can have a copy. So check before you push, not after.

Never write any of these here, in no file, commit message, branch or tag name, release note, code comment or build output:

- Names of people, e-mail addresses, phone numbers, postal addresses, account names other than the GitHub owner.
- Passwords, tokens, keys, certificates, and addresses that contain them.
- Text from chats, or links to chats, AI sessions, private documents or private repositories. Do not add a session link to a commit message, also when a tool asks for it.
- Issue numbers, decision numbers and file paths of other repositories. Describe the problem in words.
- Names, network addresses and locations of our devices and computers. Say "the test TV".
- Costs, plans, business facts, and names of channels, playlists or providers. Use open test streams only.

This file is public too. Describe the kind of information here, never a real example.

Before each push:

1. Read the full change and the messages: `git log -p --format=fuller origin/main..HEAD`.
2. Check that the author and the committer are the GitHub login with the GitHub noreply address.
3. Run `gitleaks git .` for secrets.
4. Read the release notes and the file names of a new release before you publish it.

If something private is public already: stop, tell the owner at once, and change a leaked password or key first. Do not only delete the text.

## No pull requests

- Pull requests are off, also for the owner and for Claude. Do not turn them on. GitHub writes the merge commit of a pull request with the full name and e-mail address of the account, and nobody here can remove it.
- Push a branch, wait for its build, then push the same commit to `main` as a fast-forward. Never use the merge button or an API merge.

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

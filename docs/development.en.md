# Development guide

[日本語](development.md) | English

## Requirements

- Crystal 1.22.3 (the aarch64 Linux build for building aarch64)
- Static libraries: `libz.a`, `libssl.a`, `libcrypto.a`, `libpcre2-8.a`
  - On Ubuntu, `sudo apt-get install zlib1g-dev libssl-dev libpcre2-dev`

The only shard dependency is [ovr_overlaykit_cr](https://github.com/limit7412/ovr_overlaykit_cr) (the drawing surface of the settings screen and the means of showing the tab in SteamVR). `scripts/build.sh` fetches it. To run only the specs, run `shards install` first.

## Building

```sh
scripts/build.sh                       # release build. Produces kx-frame-controller-manager
scripts/build.sh --debug               # debug build
scripts/build.sh --version 1.2.3       # embed a version
```

CI and releases call the same script.
The composite action (`.github/actions/build-linux-aarch64`) only prepares Crystal and the static libraries, calls the script, and verifies the resulting executable.
If the procedure were written in two places, fixing only one would make the distributed binary differ from a local build, and since it would not reproduce locally nobody would notice (KxNotifyUtils issue #20).

The executable links dynamically to glibc and statically includes every other dependency (section 6.3 of the specification).
It `dlopen`s `libopenvr_api.so`, so a fully static link with musl cannot be used.
The glibc on the headset is 2.39 (SteamOS 0.4.5), and the glibc of Ubuntu 24.04, used for building, is also 2.39.

## Verification

```sh
scripts/verify.sh kx-frame-controller-manager
scripts/verify.sh kx-frame-controller-manager-linux-aarch64 --arch aarch64 --glibc 2.39 --version 1.2.3
```

It checks the following three points. Each is a kind of mistake that still builds.

- Whether the dynamic dependencies are only those provided by glibc. It looks at `NEEDED` in `readelf -d`. If libgc or libssl remains, static linking is not taking effect
- Whether the required glibc version does not exceed the headset's. It looks at the symbol versions in `objdump -T`. Moving the build runner to a newer version fails here
- Whether the executable starts and shows the embedded version

## Versions and releases

The source of truth for the version is the tag.
`VERSION` in `src/main.cr` is read from the environment variable `KXFCM_VERSION` and becomes `0.1.0-dev` when it is not given.

Tags of the form `X.Y.Z` are stable releases, and `X.Y.Z-testN` are prereleases.

### Prereleases (automatic)

Merging into `master` runs `.github/workflows/prerelease.yml`.
It takes `X.Y.(Z+1)`, one patch above the latest stable tag, as the next version, advances N of `-testN`, creates the tag, and creates a prerelease with the executable attached.
While there is no stable tag yet, it starts from 0.0.0 and creates `0.0.1-testN`.

No prerelease is created for changes that do not alter the distributed files (specs, documents, the workflow itself).
The list of paths used for the decision is in a comment in the workflow.

A prerelease that should raise the minor or major version is created by hand.

### Stable releases (manual)

Creating and publishing a release with the tag `X.Y.Z` on GitHub makes `.github/workflows/release.yml` build the executable and attach it.

### Attached assets

Releases and prereleases have the following two assets attached (section 6.3 of the specification).

- `kx-frame-controller-manager-linux-aarch64`: the executable alone. The `update` command looks for it by name
- `KxFrameControllerManager-<version>-linux-aarch64.tar.gz`: the executable, `install.sh`, `LICENSE.txt` and `THIRD-PARTY-NOTICES.md` under `KxFrameControllerManager/`. This is the one uploaded to BOOTH

`scripts/package.sh` creates the tar.gz, and `scripts/package.sh --version 1.2.3` creates the same thing locally.
The installer `packaging/get.sh` builds the name of the tar.gz with the same rule and downloads it. When changing the name or the layout inside (`KxFrameControllerManager/install.sh`), update `get.sh` to match.
`get.sh` is served from the raw URL of the default branch, so it reaches users as soon as it lands on the default branch.

## Tests

```sh
shards install
crystal tool format --check src spec
crystal spec
crystal build --cross-compile --target aarch64-unknown-linux-gnu src/main.cr -o kx
```

The external boundaries are replaced with test implementations, so neither SteamVR nor a headset is needed.
The replacements are in `spec/support/fakes.cr`.

The final cross-compile runs only the semantic analysis for aarch64, without linking.
Code that branches on the CPU (such as the directory searched for `libopenvr_api.so`) is type-checked as aarch64 here.
Crystal does not type-check methods that are never called, so code not reachable from `main.cr` is checked by the specs.

CI uses this two-stage setup.
The x86_64 job runs formatting, unit tests and the cross-compile, and the arm job does the actual build, the verification and the unit tests.

Both jobs first look at the changed paths and skip when there is no change that CI covers (a PR with only `docs/` or the README, for example).
A skipped job satisfies required checks just as a successful one does, so such PRs can be merged as they are.
The list of covered paths is in the `changes` job of `ci.yml`. When the decision cannot be made, CI runs.

## Display languages

The strings are in `locales/<code>.json` and are embedded in the executable at compile time.
`ja.json` is the reference, and a spec checks that the keys and placeholders are the same in every language.

To add a language, do the following two things.

- Place `<code>.json` in `locales/`. In `meta.*`, write the name of the language in that language, Steam's language name, the POSIX locale name, the SteamVR tag and the font of the screen
- Add the code to `CODES` in `src/runtime/i18n.cr`

For a machine translation, set `meta.machine_translated` to `"true"`. The "General" tab of the settings screen then says so.

Whether translated strings fit in the frames of the settings screen is checked by rendering samples.
This uses the local libcairo and Noto Sans CJK (`fonts-noto-cjk` on Ubuntu).

```sh
crystal run scripts/preview_dashboard.cr -- tmp/dashboard-preview
```

It produces PNGs for every language and every tab.
The screen shrinks the text of a string that does not fit in its frame, and if it still does not fit, cuts the end with "…". Shorten the translation of anything that is cut.

## What can only be verified on real hardware

The following items cannot be confirmed without a real Steam Frame.
The results verified so far are collected in [Development status](status.en.md).
They are verified in the order of section 7.2 of the specification. The items verified as the foundation are the following.

- `/opt/steamvr/bin/linuxarm64/libopenvr_api.so` can be opened
- Running `run` while SteamVR is not running does not start SteamVR
- The tool connects when SteamVR starts and can register the vrmanifest
- OpenVR is closed when SteamVR exits and reconnected on the next start
- `IVRSystem_026` and `IVRApplications_008` pass `VR_IsInterfaceVersionValid`
- "KxFrameControllerManager" appears in the "Launch a program" list of the VR menu, and choosing it starts the service

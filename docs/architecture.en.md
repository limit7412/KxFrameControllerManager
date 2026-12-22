# Architecture

[日本語](architecture.md) | English

This is the first document to read for anyone who touches the code.
It describes what is where, which direction dependencies may point, and what to write when adding a feature.
The rules are inherited from `docs/architecture.md` of KxNotifyUtils.

## Overview

There is a single process, on the headset (chapter 4 of the specification).
Input is read from OpenVR (`libopenvr_api.so` is `dlopen`ed at runtime), and disconnecting is done over a WebSocket to the SteamVR web server inside the headset, `127.0.0.1:27062`.
A systemd user unit manages the background service.

## Directory layout

```
src/
  main.cr                          composition root (assembly, dependency injection, running commands, main loop)
  power_off/                       neutral domain
    models.cr                        hands, the 27062 list, disconnect targets and outcomes, serial conversion
    hold_detector.cr                 long-press state machine for one hand
    detection.cr                     record of whether long presses can be detected (written by the service, read by status)
    repository.cr                    abstractions for input, haptics, devices and disconnect requests
    usecase.cr                       long-press detection, deciding and matching targets, executing and confirming disconnects
  power_save/                      power saving while both are disconnected
    models.cr                        keys to change, values read, the record for restoring
    repository.cr                    abstractions for settings values and the record file, and the record file implementation
    usecase.cr                       entering, leaving, recovering from a missed restore
  oyasumivr/                       integration with OyasumiVR
    models.cr                        helper state and version
    repository.cr                    abstraction for examining the helper state, and the implementation using files and /proc
    usecase.cr                       reusing the state, deciding whether to delegate brightness
  frame_link/                      communication with 27062
    codec.cr                         encoding and decoding messages
    websocket_repository.cr          a WebSocket opened per request
  steamvr/                         SteamVR integration
    ffi.cr                           constants, structs and FnTables of openvr_api
    repository.cr                    abstractions for OpenVR calls and writing the vrmanifest, event types
    openvr_repository.cr             implementation that dlopens libopenvr_api.so
    usecase.cr                       connecting, writing and registering the vrmanifest and action manifest, receiving events
    input_repository.cr              input and haptics through IVRInput
    device_repository.cr             left/right, connection and serial of controllers
    settings_repository.cr           reading and writing settings values through IVRSettings
    bindings.cr                      inserts the long-press button into the default binding
  dashboard/                       settings screen (a tab in the SteamVR dashboard)
    overlaykit.cr                    gives names inside Dashboard to the types of the library (ovr_overlaykit_cr) that provides the drawing surface, the means of showing a tab, the settings column (SettingsColumn) and the press-twice confirmation (Confirm)
    models.cr                        the state shown on the screen, the items changed from the screen and how each changes by one step
    view.cr                          building the screen, and the list of pressable areas
    usecase.cr                       creating and destroying the tab, receiving operations, redrawing, manual disconnect, quitting and autostart
  config/                          configuration
  update/                          updates
    models.cr                        versions, assets, releases
    repository.cr                    fetching from GitHub Releases
    usecase.cr                       looking for a new version
    installer.cr                     download, verification, replacement, keeping the original executable and rollback
    state.cr                         automatic update state (time checked, rolled-back version, progress, last outcome), the startup mark, mutual exclusion
    auto_updater.cr                  the automatic update flow (trial run, restart, startup check, rollback)
  runtime/                         execution environment
    paths.cr                         locations of the configuration, logs, manifests and units
    logging.cr                       daily-rotated logs and output to standard error
    i18n.cr                          dictionary of displayed strings
    scheduler.cr                     what to call in one tick of the main loop
    standby.cr                       the state of resting until SteamVR next starts, after "Close" on the icon
    cli.cr                           command parsing
    systemd.cr                       writing the units, calling systemctl --user, reading the autostart state
    desktop_entry.cr                 writing and deleting the .desktop shown in "Launch a program" in the VR menu
  error/
    usecase.cr                       logging exceptions
actions/                           SteamVR Input action manifest and the default binding for frame_controller
packaging/                         templates of the systemd user units, install.sh, and get.sh for installation
locales/                           ja.json / en.json
spec/                              unit tests. support/fakes.cr replaces the external boundaries
scripts/                           build.sh / verify.sh / package.sh
.github/                           workflows and actions/build-linux-aarch64
```

`actions/` and the unit templates in `packaging/` are embedded in the executable at compile time.
The distributed executable can `install` on its own, and writes out the action manifest every time it connects to SteamVR.

## Direction of dependencies

The direction of dependencies is fixed as follows.

- `power_off` depends on no other context. The only exception is that it references the configuration types (`config/models`).
- `power_save` uses `DisconnectRepository` of `power_off`, to check the 27062 list just before entering and during power saving.
- `oyasumivr` references only the configuration types (`config/models`). `power_save` does not know `oyasumivr`; it receives whether brightness is delegated through a Proc passed by `main.cr`.
- `steamvr` implements `InputRepository`, `HapticRepository` and `DeviceRepository` of `power_off` and `SettingsRepository` of `power_save` by inheriting them, and `frame_link` does the same for `DisconnectRepository`.
- `runtime` only calls usecases and holds no logic. `runtime/systemd` implements `ServiceControl` of `update` by inheriting it, because automatic updates restart the unit of the service.
- `dashboard` references only the repository of `steamvr` (the overlay part), the usecase of `config` and the types of `power_off`. It touches the parts of the service through Procs passed by `main.cr`.
- FFI declarations are isolated in `ffi.cr` inside a context, and only the repositories of the same context reference them.

The purpose of these rules is to secure test boundaries and to narrow the scope of changes when adding things.
Long-press detection and the disconnect procedure depend on neither OpenVR nor 27062, so with the repositories replaced by test implementations they can be verified without real hardware.

## Main loop

The main loop of the service runs on a single thread.

```
loop do
  reload the configuration if SIGHUP was received
  if connected
    read OpenVR events (used to confirm disconnects)
    on the first tick after connecting, check 27062 reachability in another fiber
    long-press detection (UpdateActionState and GetDigitalActionData)
    power saving decision (whether left and right are connected)
  if not connected, try to connect at intervals
  sleep input.poll_interval_ms (20 milliseconds by default)
end
```

At the end of a tick, whether long presses can be detected (`PowerOff::Detection`) is examined, and if it has changed it is written to the state file (`detection.json`).
`status` is a separate process from the service and opens its own connection, so it can only learn through this file whether `SetActionManifestPath` succeeded on the service's connection.
`status` does not load the actions and check by itself, because that result would belong to the connection of `status` and may not match the state of the service's connection.
The record includes the process ID, and the reader discards the record unless the process with that ID is running as `run` of this tool. The service deletes the record when it ends, but the record remains after a crash.

Once a disconnect is decided, the request and the confirmation are done in another fiber.
The confirmation waits up to twice `confirm_timeout_ms`, so waiting in the main loop would stop long-press detection.
If a long press on the other hand completes while a disconnect is being processed, it is held and carried out after the confirmation of the previous disconnect.
Long-pressing left and right together completes both in the same tick, so discarding the one that completed later would disconnect only one side.
Disconnects sent to 27062 are limited to one at a time, and requests are not overlapped.

The shape of processing and then a short `sleep` is the same as KxNotifyUtils.
Crystal fibers switch only cooperatively, and unless control is yielded with `sleep`, the fibers waiting for a disconnect request or an update check do not progress.
The tray and libui-ng steps that KxNotifyUtils had do not exist here.

`Runtime::Scheduler` decides what to call in one tick.
While SteamVR is not running, it tries to connect every `steamvr.retry_interval_s`, and registers the vrmanifest once connected.
When `SetActionManifestPath` fails after connecting, it is called again at the same interval while the connection is kept.
Right after SteamVR starts, vrserver responds slowly, and this call can fail on an IPC timeout.
On `VREvent_Quit`, it acknowledges, closes OpenVR, and goes back to retrying after one interval.
Unlike KxNotifyUtils, the process does not end when SteamVR exits (section 3.6 of the specification).

It ends on SIGTERM and SIGINT, and reloads the configuration on SIGHUP.
The handlers only set a flag, and the main loop does the processing.
Before ending, and before closing OpenVR on SteamVR's exit, the values changed by power saving are restored.

## Settings screen

The settings screen is shown as a tab in the SteamVR dashboard (a dashboard overlay of `IVROverlay`).
It replaces the settings window of KxNotifyUtils (libui-ng), which section 5.3 of the specification said would not be brought over.

The screen passes pixels drawn on the CPU with `SetOverlayRaw`. It has neither a browser engine nor a GUI toolkit.
Existing tools for the Frame (FrameMover, frameeyeosc, Babble-Frame-Runtime) also show images drawn with Cairo or similar in a dashboard tab, without carrying a browser.
A desktop window cannot be seen from inside VR, and a web screen opened in the headset's browser takes the trouble of switching to another app inside VR.

Drawing uses libcairo. It is `dlopen`ed at runtime, so the dynamic dependencies of the executable remain glibc only (`scripts/verify.sh`).
Text uses Cairo's toy API with "Noto Sans CJK JP", a font included in SteamOS.
Without libcairo the tab is not shown, and the other features of the service are not stopped.

With `SetOverlayRaw`, the screen disappears for an instant on every call. The screen is therefore redrawn only when the content changes while the tab is visible.
The state is rebuilt every second only while visible, and nothing is drawn if it is the same as before. Pointer movement does not cause a redraw.
The pressable areas are listed at drawing time and compared with the coordinates of `MouseButtonUp`. The origin of overlay mouse coordinates is the bottom left, so they are flipped vertically before comparing.

OpenVR is used as `VRApplication_Background` throughout. A Background app can create a dashboard overlay too (Babble-Frame-Runtime does the same).
If `IVROverlay_028` is not valid, only the tab is not shown.
The overlay is always destroyed before closing OpenVR. There has been a case where closing with an overlay still receiving a screen crashed the SteamVR side (FrameMover).
When an overlay from the previous connection remains and `KeyInUse` is returned, it is found, destroyed, and created again.

After connecting to SteamVR and creating the tab, the tab is destroyed and recreated after a while. The library's `DashboardTab` implements this procedure, and this tool passes the intervals.
This is because a tab can exist in SteamVR and still not appear in the Steam bar. On real hardware, a tab created right after restarting Steam and a tab created 37 seconds after Steam started did not appear. In the Steam UI log, only the registration of that tab got no response and was recorded as a failure after 60 seconds.
There is no way to learn from OpenVR whether the tab made it into the bar, so it is recreated even when it did. However, once the tab has been visible even once, it is in the bar, so it is not recreated after that. This also avoids destroying a tab that is open.
Recreation is tried up to 4 times, at intervals of 30, 60, 120 and 240 seconds after the previous creation. Recreating just once after 30 seconds did not make it appear.
There is a 5-second gap between destroying and creating. When created immediately after destroying, the Steam UI picked up neither the removal nor the creation and only refetched the thumbnail.

The tab has `VROverlayFlags_EnableControlBarClose` set. When the pointer is on the icon in the row at the bottom of the dashboard, SteamVR shows a "Close" button, and pressing it delivers `VREvent_OverlayClosed` to the tab.
On receiving it, the tool destroys the tab, closes OpenVR, and rests until SteamVR next starts (`Runtime::Standby`). The service process does not end.
The reason is that if it ended, it would not come back until the Frame is next booted. The unit only starts at login, and ending on "Close" is a normal exit, so `Restart=on-failure` does not restart it either.
On entering the rest, the process ID and start time of vrserver, and the `boot_id`, are left in the state file (`standby.json`). While resting, they are compared every second, and when vrserver is gone or has been replaced by another one, the tool goes back to trying to connect to SteamVR.
They are kept in a file so that the rest continues even if an automatic update restarts the service during it. "Close" during a running update is also accepted as it is, since the process does not end.
The `start` command deletes this file. A resting service is running, and asking systemd to start it does nothing, so the service is made to end its rest by seeing that the file is gone.
"Quit" in the General tab, unlike this, ends the service process.
Unlike "Quit" on the screen, this is not a press-twice action, because the user has already gone through pointing at the icon before pressing.

Manual disconnect acts on the second press. Inside VR it is easy to touch things by mistake, and no confirmation dialog can be shown.
A disconnect waits several seconds for confirmation, so it is done in another fiber to avoid stopping the main loop. It is not accepted while it would overlap a long-press disconnect. A long press completed while a disconnect from the settings screen is being processed is carried out after that disconnect finishes.

Saving from the screen goes through `Config::Usecase#save`, which writes the file and then applies the change in the same way as SIGHUP.
Numbers are moved only within the validated ranges (section 6.1 of the specification), and no out-of-range value is produced.

When the long-press button is changed, the default binding is rewritten, only this tool's OpenVR connection is closed, and it reconnects on the next tick.
On reconnecting, the new default binding is written out and `SetActionManifestPath` is called again.
Reconnecting also removes the tab, so it waits until the tab is not visible.
SteamVR itself is not restarted (chapter 2 of the specification).

The Update tab does not bring automatic updates into the service.
"Update now" creates a transient unit (`kx-frame-controller-manager-update-now`) with `systemd-run --user` and runs a manual `update` there.
As a child process of the service, it would be stopped together with the service when the service's unit is restarted, leaving nobody to check that the new version starts and to roll back.
While a unit of the same name is running, `systemd-run` refuses, so pressing repeatedly still runs only one update.

Progress and outcomes are left in the state file (`update.json`) by the automatic update, and the service only reads them.
This way, updates triggered by the timer and updates started from the screen end up in the same record.
If the update process crashes midway, its stage stays behind, so a stage includes the process ID and start time. The reader discards the stage unless the process with that ID is running as `update` of this tool. An ID can be reused by another process after a reboot and the like, so existence alone is not enough. A stage far past the time at which the unit is stopped (15 minutes) is discarded too.
The time checked with "Check for updates" on the screen is not written to `last_checked_at` in the state file. That field is the starting point of the automatic update interval, and a check from the screen should not delay the automatic replacement of a version that was found. The service remembers the time for the screen and shows whichever is newer as "Last checked".
Runs that did nothing because of the settings or the interval leave no outcome. The timer fires every 30 minutes, so leaving one would quickly hide the previous outcome.
"Check for updates" does not go as far as replacing; it only looks at GitHub Releases, so it is done in another fiber inside the service.

## Applying the configuration

The configuration is held as an immutable snapshot (`Config::Root`), and changes are applied by swapping the snapshot.
Validation is in `config/usecase` and checks the ranges of section 6.1 of the specification.
Conditions that only a context can know are added from `main.cr` with `register_validator`.

## Connection to SteamVR

Initialization uses `VRApplication_Background`.
This is the only application type that does not start SteamVR when SteamVR is not running and makes the initialization fail instead.
SteamVR not running shows up as the initialization failure `VRInitError_Init_NoServerForBackgroundApp`, so this code alone is not treated as an anomaly and is logged only at `debug`.

The interfaces are fixed to `IVRSystem_026`, `IVRApplications_008`, `IVRInput_011`, `IVRSettings_003` and `IVROverlay_028`, and are checked with `VR_IsInterfaceVersionValid` on every initialization.
If the first two are not valid, SteamVR integration is disabled.
If the last three are not valid, only the features that use them (long-press detection, power saving, the settings screen) are stopped, and the connection is kept.

Action handles are obtained again every time the tool connects to SteamVR.
`Repository#generation` advances on every reopen, and the input side watches for changes of this number.

The vrmanifest is written out again and registered on every connection.
Its purpose is to make this tool appear in SteamVR's controller binding screen; it is not used for autostart.
The "Launch a program" list in the VR menu is not built from the vrmanifest either.
Steam builds that list from `.desktop` files, so `Runtime::DesktopEntry` writes one separately (see [Setup](setup.en.md#starting-from-the-vr-menu)).
The path of the executable is written in `binary_path_linux`.

## Changes from the specification

These are the points changed from the specification (issue #1).

- **Settings screen and button assignment**: The specification put a GUI settings screen out of scope and said buttons would be assigned only in SteamVR's binding screen. At users' request, a settings screen was added as a tab in the SteamVR dashboard. Buttons are inserted into the default binding with the settings `input.left_button` and `input.right_button`. It is still the case that a binding chosen in SteamVR's binding screen takes precedence.

- **Crystal version**: The specification said to use the aarch64 build of 1.14.0, but 1.14.0 has no official distribution for aarch64 Linux. `crystal-lang/install-crystal` fetches official distributions, so 1.14.0 cannot be installed on arm runners. The version was raised to 1.19.1, which has a distribution for aarch64 Linux. The x86_64 check job uses the same version. In 1.19 the Linux event loop no longer uses libevent, so there is one fewer library to include statically.
- **How static linking is done**: Crystal's `--static` tries to make glibc static as well, so it is not used. A directory that gathers only links to the static libraries is placed at the head of the linker's search path, and everything except glibc is included statically. The details are in the comments of `scripts/build.sh`. `-static-libgcc` is also passed, so that glibc is the only dynamic dependency.
- **Location of CA certificates**: With OpenSSL included statically, the default location searched for certificates is that of the Ubuntu it was built on (`/usr/lib/ssl`). SteamOS is based on Arch Linux and has nothing there. So that update checks do not fail over HTTPS, `/etc/ssl/certs/ca-certificates.crt` and similar paths are searched and passed. `SSL_CERT_FILE` overrides this.
- **Replacing on update**: On Linux, a running executable can be replaced by renaming over it. The replacement itself does not need a copy in `.old`, but the executable from before the replacement is kept as a hard link at `.old`, as the place to go back to when the new version does not start in an automatic update.
- **Automatic updates**: The specification only defined replacement with the `update` command. A flow was added in which a systemd timer runs `update --auto`, restarts the service after replacing, checks that it starts, and rolls back if it does not. It is not done inside the service because a service restarting itself would stop before it could check that the new version starts, leaving nobody to roll back. The flow is under `update` in the [configuration reference](configuration.en.md).
- **Switching the release channel**: `test` of the setting `update.channel` is for developers, and switching is limited to the `channel` command and `--channel` of the one-line installer. It is not on the settings screen so that there is no path where a general user installs a prerelease unverified on real hardware by a mistaken press. The screen indicates the channel only when it is `test`.
- **Starting point of prereleases**: KxNotifyUtils could not create prereleases without a stable tag. Here, so that things can be tried before the first stable release, `0.0.1-testN` is created from 0.0.0 when there is no tag.
- **How errors are reported**: There is no tray, so `Error::Usecase` only writes to the log. Under systemd the log also goes to standard error, so it can be read with `journalctl --user` too.
- **Versions of IVRInput and IVRSettings**: The specification said to decide them from the headset's `openvr_capi.h`, but that has not been read yet. The versions are the same as `openvr_capi.h` on master of the OpenVR SDK, and are checked with `VR_IsInterfaceVersionValid` on every initialization. If one is not valid, only that feature is stopped.
- **controller_type of the default binding**: The Steam Frame controller is `frame_controller`. The input profile of the SteamVR driver (`drivers/frame_controller/resources/input/frame_controller_profile.json`) has `/input/view` on the left and `/input/menu` on the right.
- **disconnect when the CLI cannot connect to SteamVR**: `left` and `right` are decided only by the left/right reported in the 27062 list (section 4.3 of the specification). If the hand cannot be narrowed down to one device, nothing is disconnected.
- **Detecting unset keys**: IVRSettings returns the default value for a key that has one, even when it is unset. A key can be known to be unset only when it has no default either (`UnsetSettingHasNoDefault`). If `analogGain` has a default, restoring writes the default that was read instead of deleting the key.
- **How the language is decided**: When `language` is `auto`, Steam's display language (`~/.steam/registry.vdf`) is examined first, and if it is not supported, the environment variables `LC_ALL`, `LC_MESSAGES` and `LANG`. Steam's setting is used as the counterpart of the Windows display language. On SteamOS the system locale is sometimes left in English with only Steam set to Japanese, and looking at the environment variables first would give a language different from SteamVR.
- **Supported languages**: Besides Japanese and English, there are dictionaries for Simplified Chinese, Traditional Chinese, Korean, German, French, Spanish and Russian. Those other than Japanese and English are machine translated, which is indicated by `meta.machine_translated` in the dictionary. The per-language information (Steam's language name, the POSIX locale name, the SteamVR tag, the font of the screen) is written in `meta.*` of the dictionary, so that adding a language only takes adding one file and adding it to `Runtime::I18n::CODES`.

# Configuration reference

[日本語](configuration.md) | English

The config file is at `$XDG_CONFIG_HOME/KxFrameControllerManager/config.json` (`~/.config/KxFrameControllerManager/config.json` by default).
The format is JSON, and keys that are not written are filled with their defaults.
On the first start, every item is written out with its default.

After editing the file, send SIGHUP to have it reloaded.
If the content is invalid, the service keeps running with the previous configuration and logs what is invalid.
If it is invalid at startup, the service runs with the defaults and does not write the file back. The file is left as it is so that the user can fix it.

The CLI commands (`status`, `disconnect` and so on) read the same file.
The CLI does not write the config file, and runs with the defaults when the file is missing or invalid.

## Overall structure

```json
{
  "power_off": {
    "enabled": true,
    "target": "pressed",
    "hold_ms": 2000,
    "warn_ms": 1000,
    "cooldown_ms": 3000,
    "confirm_timeout_ms": 3000
  },
  "power_save": {
    "enabled": false,
    "delay_s": 10,
    "brightness": false,
    "brightness_gain": null,
    "performance_profile": true,
    "fade_ms": 2000
  },
  "oyasumivr": {
    "delegate": false
  },
  "input": {
    "priority": "normal",
    "poll_interval_ms": 20,
    "left_button": "view",
    "right_button": "menu"
  },
  "feedback": {
    "haptics": true,
    "amplitude": 0.5
  },
  "steamvr": {
    "openvr_library_path": "",
    "retry_interval_s": 10
  },
  "frame_link": {
    "port": 27062
  },
  "dashboard": {
    "enabled": true
  },
  "update": {
    "check_enabled": true,
    "channel": "stable",
    "auto_update": true,
    "check_interval_h": 6
  },
  "log_level": "info",
  "language": "auto"
}
```

## power_off

Settings for disconnecting with a long press (sections 3.2 to 3.4 of the specification).

| Key | Default | Range | Meaning |
| --- | --- | --- | --- |
| `enabled` | `true` | | Whether to use disconnecting with a long press |
| `target` | `"pressed"` | `pressed` / `both` | Whether to disconnect only the side that was pressed, or both left and right |
| `hold_ms` | `2000` | 500 to 10000 | Milliseconds from the start of the press until disconnecting |
| `warn_ms` | `1000` | 0 or more, less than `hold_ms` | Milliseconds from the start of the press until the advance-notice vibration |
| `cooldown_ms` | `3000` | 0 to 60000 | Milliseconds after a disconnect before the next detection starts |
| `confirm_timeout_ms` | `3000` | 100 to 30000 | Milliseconds to wait, after sending the disconnect request, for confirmation that the controller was disconnected |

The difference between `hold_ms` and `warn_ms` must be 500 or more.
It is the margin between feeling the advance-notice vibration and releasing the button; if it is shorter, there is not enough time to cancel (section 7.1 of the specification).

Before disconnecting, the tool checks that the OpenVR serial with the leading `cv.` removed is in the list of connected controllers from 27062.
If it is not, or if it disagrees with the left/right side reported by 27062, the controller is not disconnected.
That the controller was disconnected is confirmed by OpenVR's `VREvent_TrackedDeviceDeactivated` or by its disappearance from the 27062 list.
If this cannot be confirmed within `confirm_timeout_ms`, the request is sent again, once only.

## power_save

Power saving while both controllers are disconnected (section 3.8 of the specification).
It is disabled by default. It changes brightness and image quality, so the user turns it on.
Even when it is on, `brightness`, which lowers the brightness, is disabled by default and is enabled separately.

| Key | Default | Range | Meaning |
| --- | --- | --- | --- |
| `enabled` | `false` | | Whether to use power saving |
| `delay_s` | `10` | 0 to 600 | Seconds from both being disconnected until power saving starts |
| `brightness` | `false` | | Whether to lower the brightness (`steamvr/analogGain`) |
| `brightness_gain` | `null` | null or a positive number | Brightness during power saving. With null, the minimum of the HMD is used. A number is clamped to the range of the HMD |
| `performance_profile` | `true` | | Whether to switch the rendering profile (`steamvr/performanceProfile`) to the power-saving one |
| `fade_ms` | `2000` | 0 to 10000 | Milliseconds taken to lower the brightness. With 0 it switches in one step |

Power saving starts when neither the left nor the right controller has been connected in OpenVR for `delay_s` seconds.
Just before starting, the 27062 list is fetched, and if any controller is connected the tool does not start and waits again. If the list cannot be fetched, it starts on the OpenVR result alone.

The rendering profile is switched to the name stored in `steamvr/powersaveSteamOSManagerCustomProfile`.
The brightness is not changed if it is already darker than the power-saving value.

Writing the brightness once changes it instantly, so it is lowered little by little every 100 milliseconds over `fade_ms`.
When restoring, it is raised over the smaller of `fade_ms` and 500 milliseconds, so that someone who has just connected a controller is not kept waiting in front of a dark screen.
When the original brightness is unset and cannot be read, the current brightness is unknown, so it is switched in one step.

Right after the rendering profile is switched, the screen blacks out for about 0.5 seconds.
If the brightness is lowered as well, on entering the profile is switched after the brightness has been fully lowered, and on leaving the profile is switched first and the brightness is raised after waiting 0.5 seconds.
The blackout does not go away, but it happens on a dark screen and is not noticeable.
If the brightness is not lowered, the rendering profile is switched in one step and the blackout is visible as it is.

The values from before the change are written to `~/.local/state/KxFrameControllerManager/power_save.json` before changing anything.
When either controller connects, when power saving is disabled, when the service is stopped, or when SteamVR exits, the values in this file are restored and the file is deleted.

Connection is watched through both OpenVR and 27062.
There has been a case where OpenVR reported the connection minutes after the controller was powered on (2026-11-17).
The wireless connection shows up in the 27062 list first, so during power saving the list is fetched about every 2 seconds, and if any controller is connected the values are restored without waiting for OpenVR's report.
While the list cannot be fetched, restoring relies on OpenVR's report alone.

If the service ends without restoring, the file remains, and the values are restored the next time the service connects to SteamVR.
For a key that was originally unset, the key is deleted instead of writing a value back.

The current brightness is read before each write.
If it differs from the value this tool last wrote, another tool or the user is taken to have changed it, and nothing more is written. It is not restored to the original value either, and it is removed from the file.
This is the same whether it was changed while being lowered, after being lowered, or while being restored.
The rendering profile is switched and restored even when the brightness has been changed.

There are two cases this check does not cover.

- When `fade_ms` is 0, the value is written right after it is read on entering. If another tool was in the middle of lowering the brightness and that value is kept as the original, this goes unnoticed. The check on leaving, which compares the current value with the written value, still works
- The last written value is remembered only while the service is running. When the service ended without restoring and restores on the next start, the value in the file is written without comparing

## oyasumivr

Settings for use together with [OyasumiVR](https://github.com/Raphiiko/OyasumiVR).

| Key | Default | Range | Meaning |
| --- | --- | --- | --- |
| `delegate` | `false` | | Whether to leave the screen brightness to OyasumiVR while the OyasumiVR helper is running and the headset is connected to a PC over Steam Link |

OyasumiVR runs on the PC and changes the screen brightness (`steamvr/analogGain`) through a helper installed on the headset (`oyasumivr-frame-helper`).
This tool's power saving rewrites the same key, so when both are used with `power_save.brightness` enabled, one of them can remember a value the other is in the middle of lowering as the "original brightness" and write it back later.

With `delegate` set to `true`, the brightness is not changed on entering power saving while the helper is running and the headset is connected to a PC over Steam Link.
In that case `power_save.brightness`, `brightness_gain` and `fade_ms` are not used, and the brightness follows OyasumiVR's settings.
Switching the rendering profile (`power_save.performance_profile`) and disconnecting controllers are unchanged.

Whether to delegate is decided when entering power saving.
If delegation begins after this tool has lowered the brightness, this tool restores the brightness it lowered.

The helper running is not the only condition, because the helper keeps running even when it is not connected to a PC.
If OyasumiVR is running on the PC, the connection to the helper (38440) is established even without Steam Link.
But OyasumiVR changes the brightness only while the PC's SteamVR is being viewed on the headset.
Delegating on the helper alone would mean nobody lowers the brightness while the headset is used on its own.

The states of the helper and Steam Link are examined as follows. The helper's communication port (38440) is not queried.

- Whether the helper is installed: whether `~/.local/share/oyasumivr_helper/current/oyasumivr-frame-helper` exists
- The helper version: the name of the link target of `current` (`releases/<version>`)
- Whether the helper is running: whether there is a process whose executable name is `oyasumivr-frame-helper`
- Whether the headset is connected to a PC over Steam Link: whether there is a process whose executable name is `vrlink`

`vrlink` is the receiving side of Steam Link; SteamVR starts it when the headset connects to a PC and ends it on disconnect.
The connection to Steam on the PC (27036) stays established even while not connected, so it cannot be used for the decision.

The result is reused for 5 seconds.
If power saving is entered within 5 seconds of disconnecting Steam Link, the brightness may stay delegated for that one time.
The state, the version and whether Steam Link is connected can be seen in the "Integration" tab of the settings screen and with the `status` command.

## input

| Key | Default | Range | Meaning |
| --- | --- | --- | --- |
| `priority` | `"normal"` | `normal` / `overlay_global` | Priority of the SteamVR Input action set (section 3.1 of the specification) |
| `poll_interval_ms` | `20` | 1 to 100 | Period of the main loop. It is also the interval at which the input state is read |
| `left_button` | `"view"` | `view` / `dpad_up` / `dpad_down` / `dpad_left` / `dpad_right` / `bumper` / `thumbstick` | Button used for the left-hand long press in the default binding |
| `right_button` | `"menu"` | `menu` / `a` / `b` / `x` / `y` / `bumper` / `thumbstick` | Button used for the right-hand long press in the default binding |

`overlay_global` can read input even while another app has focus, but it requires "Experimental overlay input overrides" in SteamVR, and the assigned button stops working in the game.

There are two ways to assign the buttons.

- `left_button` and `right_button` (also changeable from the settings screen): these rewrite the default binding that this tool writes out. When they change, the tool reconnects to SteamVR once to have it loaded
- SteamVR's controller binding screen: choose KxFrameControllerManager and assign "Turn off this controller (hold)" to any button you like. If a binding chosen here exists, SteamVR uses it, and `left_button` and `right_button` have no effect

The buttons that can be chosen are limited to those that exist on that hand and can be pressed in.
The Steam button is left out because apps are not expected to be able to read it, and the trigger and grip because games use them all the time.

## feedback

| Key | Default | Range | Meaning |
| --- | --- | --- | --- |
| `haptics` | `true` | | Whether to vibrate for the advance notice and just before disconnecting |
| `amplitude` | `0.5` | 0.0 to 1.0 | Strength of the vibration |

## steamvr

| Key | Default | Range | Meaning |
| --- | --- | --- | --- |
| `openvr_library_path` | `""` | | Location of `libopenvr_api.so`. When empty, the default locations are searched |
| `retry_interval_s` | `10` | 1 to 600 | Interval for reconnecting while SteamVR is not running. It is also the retry interval when the SteamVR Input actions could not be loaded after connecting |

When `openvr_library_path` is empty, the library is searched for in the following order.

1. `/opt/steamvr/bin/linuxarm64/libopenvr_api.so` (the location on Steam Frame's SteamOS)
2. `bin/linuxarm64/libopenvr_api.so` in each directory listed under `runtime` in `~/.config/openvr/openvrpaths.vrpath`

When a location is specified, only that location is used.
Silently using a library from somewhere else when the specified one is missing would make it unclear which one was loaded.

## frame_link

| Key | Default | Range | Meaning |
| --- | --- | --- | --- |
| `port` | `27062` | 1 to 65535 | Port of the SteamVR web server inside the headset |

## dashboard

The settings screen tab shown in the SteamVR dashboard.

| Key | Default | Range | Meaning |
| --- | --- | --- | --- |
| `enabled` | `true` | | Whether to show the tab |

This cannot be changed from the settings screen, because turning it off there would leave no way back to the screen.
When the tab could not be created (libcairo is missing, SteamVR refused, and so on), this is logged and the service keeps running without the tab until it next connects to SteamVR.

## update

| Key | Default | Range | Meaning |
| --- | --- | --- | --- |
| `check_enabled` | `true` | | Whether to look for new versions. When false, automatic updates stop too |
| `channel` | `"stable"` | `stable` / `test` | `stable` looks at official releases only, and `test` also at prereleases (`X.Y.Z-testN`). It affects automatic updates, the `update` command and "Check for updates" in the settings screen. `test` is for developers (see [Release channel](#release-channel)) |
| `auto_update` | `true` | | Whether to replace the executable automatically and restart the service when a new version is found. When false, the version found at service startup is only logged. In an environment without the automatic update timer (upgraded with `update` from a version older than automatic updates), it is likewise logged, with a prompt to run `install` again |
| `check_interval_h` | `6` | 1 to 168 | Interval at which automatic updates look for a new version (hours) |

### Flow of an automatic update

Automatic updates are handled by the systemd timer that `install` writes out (`kx-frame-controller-manager-update.timer`).
The timer runs `update --auto` every 30 minutes, and if `check_interval_h` has passed since the last check, it proceeds as follows.

1. Look for the latest version matching `channel` in GitHub Releases
2. If it is newer, download the executable to `~/.local/bin/kx-frame-controller-manager.new` and verify it against the digest
3. Try running the downloaded file with `version` and check that it reports that version. An asset that cannot start on the headset (wrong glibc version or architecture) fails here
4. Keep the current executable as `kx-frame-controller-manager.old` and then replace it
5. If the service is running, restart it and check that the new version leaves its startup mark (`~/.local/state/KxFrameControllerManager/running.json`) within 60 seconds and then keeps running for 20 seconds without crashing
6. If this cannot be confirmed, go back to `.old`, restart, and remember that version in `~/.local/state/KxFrameControllerManager/update.json`. A remembered version is never installed automatically again

Running `update` by hand replaces the executable in the same flow, checks that it starts, and rolls back if it does not.
A manual run does not look at `auto_update` or `check_interval_h`, and also installs a version that automatic updates remembered.
This is because the user is explicitly trying to install it.

### Release channel

`channel` decides which releases updates take.

| Value | Releases taken |
| --- | --- |
| `stable` | Official releases only (tag `X.Y.Z`) |
| `test` | Official releases and also prereleases (tag `X.Y.Z-testN`) |

Prereleases are created automatically on every merge into master and contain changes that have not been tried on real hardware.
`test` is therefore a channel for developers to try things, and the default is `stable`.

Switch with the `channel` command.

```sh
~/.local/bin/kx-frame-controller-manager channel        # show the current channel
~/.local/bin/kx-frame-controller-manager channel test   # switch to test
~/.local/bin/kx-frame-controller-manager channel stable # switch back to stable
```

`channel` rewrites `update.channel` in the config file and, if the service is running, has it reload the configuration.
It also clears the time of the last automatic update check, so if automatic updates are enabled, the next timer run (within 30 minutes) checks for a version on the new channel.
To install right away, run `update` next.
Editing the config file by hand and running `systemctl --user reload kx-frame-controller-manager` gives the same setting, but the check time is not cleared, so the next check comes after `check_interval_h` has passed.

Switching from `test` back to `stable` does not roll an installed prerelease back to an older official release.
In version order, `X.Y.Z-testN` is older than `X.Y.Z` and newer than `X.Y.(Z-1)`.
It is therefore replaced once an official release of the same `X.Y.Z` or newer is published.
To go back to an official release right away, run the one-line installer with `--version` (see the [setup guide](setup.en.md)).

The settings screen has no channel switch.
General users also operate the screen, and this avoids creating a path where a mistaken press installs a prerelease that has not been verified on real hardware.
Only on `test`, `(test channel)` is added to "Version" in the "Update" tab, to show that prereleases can be installed.

### Settings screen

`auto_update` and `check_interval_h` can be changed from the "Update" tab of the settings screen.
The interval moves through the steps 1, 2, 3, 6, 12, 24, 48, 72 and 168 hours.
"Update now" in the same tab is treated the same as running `update` by hand.

The interval check is on the executable side so that the timer does not have to be rewritten every time `check_interval_h` changes.
After changing the setting, neither `systemctl --user reload` nor rerunning `install` is needed. It is read the next time the timer fires.

The records of automatic updates can be read as follows.

```sh
systemctl --user list-timers kx-frame-controller-manager-update.timer
journalctl --user -u kx-frame-controller-manager-update
```

## General

| Key | Default | Range | Meaning |
| --- | --- | --- | --- |
| `log_level` | `"info"` | `trace` / `debug` / `info` / `notice` / `warn` / `error` / `fatal` / `none` | Log level |
| `language` | `"auto"` | `auto` / `ja` / `en` / `zh-Hans` / `zh-Hant` / `ko` / `de` / `fr` / `es` / `ru` | Display language of the settings screen, the CLI and the names shown in SteamVR's binding screen. It can also be switched in the "General" tab of the settings screen |

`auto` looks at the following in order and uses the first language that can be determined.

1. Steam's display language (`language` in `~/.steam/registry.vdf`). SteamVR and the dashboard follow it too
2. The first of the environment variables `LC_ALL`, `LC_MESSAGES` and `LANG` that has a value
3. `en` if neither gives a supported language

Steam's display language is read again every time the service connects to SteamVR. Changing the language in Steam restarts SteamVR as well, so it switches at the next connection.

Languages other than `ja` and `en` are machine translated. The "General" tab of the settings screen says so too.

The logs themselves are written in Japanese regardless of `language`, so that developers can compare them.

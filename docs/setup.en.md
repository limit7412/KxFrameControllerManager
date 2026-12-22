# Setup guide

[日本語](setup.md) | English

These are the steps from installing the tool on the headset (Steam Frame) to being able to disconnect a controller with a long press.
It does not use sudo and writes nothing outside your home directory.

## Requirements

- Steam Frame (SteamOS, aarch64). Developer Mode must be enabled so that you can log in over ssh. Konsole in desktop mode also works
- SteamVR (while it is not running, the tool waits and does nothing)

## 1. Open a terminal on the headset

All the commands below are run on the headset.
You can open a terminal in either of the following ways.

- Switch the headset to desktop mode and start Konsole
- Enable Developer Mode in the Steam Frame settings and log in from a PC over ssh

`sdev shell <IP> '<command>'` of [sdev](https://github.com/neguse/sdev) can run the same commands.
However, whether `systemctl --user` works over this route has not been verified yet.
If registering with systemd fails at the end of the installation, log in again with either of the ways above and run it there.

## 2. Install

Install with the following single line.

```sh
curl -fsSL https://raw.githubusercontent.com/limit7412/KxFrameControllerManager/master/packaging/get.sh | bash
```

This script (`packaging/get.sh`) proceeds in the following order.

1. It checks that this machine is aarch64 Linux and that you are not root
2. It picks the latest official release from [Releases](https://github.com/limit7412/KxFrameControllerManager/releases) and downloads `KxFrameControllerManager-<version>-linux-aarch64.tar.gz` under `~/.cache/KxFrameControllerManager/`
3. It extracts the archive, runs the `install.sh` inside, and deletes the working directory when done

`install.sh` places the executable at `~/.local/bin/kx-frame-controller-manager` and calls `kx-frame-controller-manager install`.
`install` writes the systemd user unit and the automatic update timer to `~/.config/systemd/user/`, enables them and starts them.
The service stays running while you are logged in, and waits without doing anything while SteamVR is not running.

The latest official release is picked because `/releases/latest` on GitHub points only to official releases.
To install a prerelease or a specific version, write the options after `bash -s --`.

```sh
curl -fsSL https://raw.githubusercontent.com/limit7412/KxFrameControllerManager/master/packaging/get.sh | bash -s -- --prerelease
curl -fsSL https://raw.githubusercontent.com/limit7412/KxFrameControllerManager/master/packaging/get.sh | bash -s -- --version 0.1.0
```

`--prerelease` only chooses the version installed this time; later automatic updates and `update` follow `update.channel` in the configuration.
With the default `stable`, the installed prerelease is replaced by the next official release.

If you are a developer and want to keep following prereleases, add `--channel test`.
It installs the newest version including prereleases and switches `update.channel` to `test`.
`--channel stable` switches back to `stable`.
Without either, the channel stays as it is currently set.

```sh
curl -fsSL https://raw.githubusercontent.com/limit7412/KxFrameControllerManager/master/packaging/get.sh | bash -s -- --channel test
```

To switch after installing, use `kx-frame-controller-manager channel test` (see the [configuration reference](configuration.en.md#release-channel)).

### Installing the tar.gz by hand

If you do not want to pipe a script, download the tar.gz from Releases, send it to the headset and extract it.

```sh
tar -xzf KxFrameControllerManager-<version>-linux-aarch64.tar.gz
cd KxFrameControllerManager
./install.sh
```

## 3. Check connectivity

With SteamVR running and both controllers connected, run `status`.

```sh
~/.local/bin/kx-frame-controller-manager status
```

If it shows `SteamVR: connected`, `27062: reachable`, `the OpenVR and 27062 serials match` for each hand, and `Long-press detection: working`, a long press can disconnect the controllers.
A hand whose serials do not match is not disconnected even on a long press, for safety.

Only the `Long-press detection` line is not something `status` checked itself; it is a record left by the background service.
`status` connects to SteamVR separately from the service, so whether the service can read button input can only be known by having the service write it down.
How to read `not working` is described in [Troubleshooting](#troubleshooting).

You can also check by disconnecting without a long press.

```sh
~/.local/bin/kx-frame-controller-manager disconnect left
```

A disconnected controller reconnects when you press a button on it.

## 4. Use it

Keep holding the View button on the left controller or the Menu button on the right controller.

1. At 1 second it vibrates briefly once (advance notice). Release here to cancel
2. At 2 seconds it vibrates briefly twice and the controller on the side you pressed is disconnected

The times and which controllers are disconnected can be changed in the configuration (`power_off` in the [configuration reference](configuration.en.md)).
The assigned button can be changed in the settings screen, or by choosing KxFrameControllerManager in SteamVR's controller binding screen.

## Settings screen

While the service is connected to SteamVR, a "KxFCM" tab appears in the row at the bottom of the SteamVR dashboard.
Opening the tab shows the settings screen, operated with the controller pointer.

The screen lets you do the following.

- See the state of the service (SteamVR, the left and right controllers, the disconnect feature, power saving)
- Disconnect the left or right controller right now. To avoid accidental touches, the button acts on the second press. The first press is cancelled after 4 seconds
- Change the long-press button, the times, which controllers are disconnected, vibration and power saving one step at a time, with the left and right arrows or − and ＋
- In the "Integration" tab, see the state and version of the OyasumiVR helper and switch whether brightness is left to OyasumiVR
- In the "Update" tab, change whether to update automatically and the check interval, and see the current version, the time of the last check, the progress of an update and its last outcome (including a rollback to the previous version)
- "Check for updates" only looks for a new version. "Update now" (press twice) updates without waiting for the interval
- In the "General" tab, switch the display language and autostart, and end the service with "Quit KxFCM" (press twice)

"Disconnect" in the status shows whether the SteamVR web server inside the headset (`127.0.0.1:27062`) is reachable.
The tool disconnects controllers by sending a disconnect request to this server, so while it is unreachable neither a long press nor the buttons on the screen can disconnect.
It is checked once each time the service connects to SteamVR, and the display is the result at that time. Even when it shows "unavailable", the tool tries again just before disconnecting. Before the first check it shows "not checked".
In the CLI `status`, the same result appears as `27062: reachable` or `27062: not reachable`.

"Update now" replaces the executable in the same flow as running `update` by hand, checks that it starts, and rolls back if it does not.
Installing a new version restarts the service, so the tab disappears once and comes back with the new version.
This button cannot be pressed unless the service was installed as a systemd unit with `install`.

Each change is written to the config file and takes effect immediately.
If something is invalid, it is not saved and the screen shows what is wrong.

When you change the long-press button, the tool reconnects to SteamVR after you close the dashboard so that the new assignment is loaded.
SteamVR itself is not restarted.

The screen is drawn with libcairo. SteamOS includes it, but if it is not found the service keeps running without showing the tab.
If you do not need the tab, set `dashboard.enabled` to `false`.

## File locations

Everything is placed under your home directory, and nothing is written outside `~`.

| File | Location |
| --- | --- |
| Executable | `~/.local/bin/kx-frame-controller-manager` |
| Configuration | `~/.config/KxFrameControllerManager/config.json` |
| vrmanifest and action manifest | `~/.local/share/KxFrameControllerManager/` |
| Logs | `~/.local/state/KxFrameControllerManager/logs/` |
| Values from before power saving changed them | `~/.local/state/KxFrameControllerManager/power_save.json` |
| Record of whether long presses can be detected | `~/.local/state/KxFrameControllerManager/detection.json` |
| Record kept while resting after "Close" on the icon | `~/.local/state/KxFrameControllerManager/standby.json` |
| systemd unit | `~/.config/systemd/user/kx-frame-controller-manager.service` |
| "Launch a program" entry | `~/.local/share/applications/kx-frame-controller-manager.desktop` |

## Managing the background service

```sh
systemctl --user status kx-frame-controller-manager   # state
systemctl --user reload kx-frame-controller-manager   # reload the configuration (SIGHUP)
systemctl --user restart kx-frame-controller-manager  # restart
journalctl --user -u kx-frame-controller-manager      # logs
```

Logs are also kept per day in `~/.local/state/KxFrameControllerManager/logs/`.

### Quitting and autostart

"Quit KxFCM" in the settings screen ends the service with exit code 0.
The unit uses `Restart=on-failure`, so systemd does not restart it.
As with `systemctl --user stop`, the unit ends up stopped.
The button cannot be pressed while an update is running. Stopping the service while the update is checking that the replaced version starts would be mistaken for a failure to start, and the previous version would be restored.

"Close", shown on the icon in the dashboard, does not end the service. It removes the tab, withdraws from SteamVR and rests until SteamVR starts the next time.
A resting service can be brought back right away with the `start` command or "Launch a program" in the VR menu.

Autostart is exactly `enable` and `disable` of the unit. It is not stored in the config file.
The unit is attached to `default.target` and starts when the systemd user session begins (when you log in after the Frame boots).
The switch in the settings screen and the following commands neither start nor stop the service that is currently running.

```sh
~/.local/bin/kx-frame-controller-manager start           # start the service (same as systemctl --user start)
~/.local/bin/kx-frame-controller-manager stop            # stop the service (autostart is unchanged. Waits for a running update to finish)
~/.local/bin/kx-frame-controller-manager autostart       # show the autostart state
~/.local/bin/kx-frame-controller-manager autostart off   # disable autostart (on enables it)
```

The automatic update timer is not stopped when autostart is disabled.
An update triggered by the timer only replaces the executable when the service is stopped, and does not start the service.
An update never starts a service that was quit or whose autostart was disabled.

### Starting from the VR menu

"KxFrameControllerManager" appears in "Launch a program" in the VR menu.
Choosing it runs `start`. Nothing happens if the service is already running.

This list is built by Steam.
Steam collects the `.desktop` files in `~/.local/share/applications/` and similar places, lists them, and runs the `Exec` line of the one chosen.
Registering the vrmanifest has nothing to do with this list.
The tool writes `kx-frame-controller-manager.desktop` on `install` and every time the service starts.
It is written on every start because automatic updates raise the version without going through `install`.
An environment that was updated automatically from a version without this entry also gets it when the new version starts.
`uninstall` deletes this file too.
Steam's own files (`shortcuts.vdf` and so on) are not modified.

The entry may not appear in the list right after it is written.
This lasts until Steam rebuilds the list. Reopening the list once, or restarting the Frame, makes it appear.

Running `install` again (including rerunning the one-line installer) turns autostart back on.
`install` is the installation procedure itself, and the user runs it explicitly.

## Updating and removing

By default, a new version is checked for and installed automatically every 6 hours.
If the replaced version does not start, the previous version is restored.
How to change the interval or turn this off is under `update` in the [configuration reference](configuration.en.md).

```sh
~/.local/bin/kx-frame-controller-manager update     # check without waiting, and replace and restart if there is a new version
~/.local/bin/kx-frame-controller-manager uninstall  # stop and remove the unit and the timer, and remove the "Launch a program" entry
```

Running the one-line installer again also replaces the tool with the latest version and restarts it.

`uninstall` does not delete the executable or the configuration.
To delete everything, also remove the following.

```sh
rm -f ~/.local/bin/kx-frame-controller-manager ~/.local/bin/kx-frame-controller-manager.old
rm -rf ~/.config/KxFrameControllerManager ~/.local/share/KxFrameControllerManager ~/.local/state/KxFrameControllerManager
```

If you were using power saving, first check that `~/.local/state/KxFrameControllerManager/power_save.json` does not remain.
If it does, the brightness and rendering profile changed by power saving have not been restored yet.
Starting the service once while SteamVR is running restores them.

## Troubleshooting

When `status` shows `SteamVR: not connected`, either SteamVR is not running or the SteamVR library is not in the default location (`/opt/steamvr/bin/linuxarm64/libopenvr_api.so`).
In the latter case, write the actual location in `steamvr.openvr_library_path` in the configuration.

When it shows `27062: not reachable`, the SteamVR web server is not responding.
The protocol may also have changed in a SteamVR update. Setting `log_level` to `debug` writes the bytes sent and received to the log.

```json
{ "log_level": "debug" }
```

When it shows `Long-press detection: not working`, the case depends on the reason in parentheses.

- **the resident process is not running**: start it with `start`. This is also shown when the service has crashed
- **the resident process is not connected to SteamVR**: if SteamVR is running, the service retries the connection every `steamvr.retry_interval_s` (10 seconds by default). Wait a little and run `status` again
- **the SteamVR Input actions could not be loaded and the resident process keeps retrying**: right after SteamVR starts it responds slowly, and loading can fail. The service retries at the same interval, so in most cases waiting changes it to `working`. If it has continued for a long time since the time shown, check the log for a `SetActionManifestPath` failure
- **SteamVR Input is not available in this SteamVR**: the SteamVR version does not match the interface this tool uses. Waiting does not fix it

When the actions cannot be loaded or SteamVR Input is not available, the exit code of `status` is 1.
When the service has been stopped, or long press is disabled in the configuration, that is a state the user chose, so the exit code is not 1.

If the long press does not work during a game, the game may be taking the input.
Set `input.priority` to `overlay_global` in the configuration and enable "Experimental overlay input overrides" in SteamVR.
In this case, the assigned button stops working in the game.

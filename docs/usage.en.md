# Usage guide

[日本語](usage.md) | English

Following the [README](../README.en.md#usage), this guide covers what is in the settings tab, power saving, updating, quitting and autostart, uninstalling, and troubleshooting.
Installation details and managing the background service are in the [setup guide](setup.md), and the items of the config file are in the [configuration reference](configuration.md). Both are written in Japanese.

## Settings tab

The settings screen opens from the "KxFCM" tab that appears in the SteamVR dashboard.

The top of the screen shows the status.

| Item | Meaning |
| --- | --- |
| SteamVR | Whether the tool is connected to SteamVR |
| Left, Right | Whether each controller is connected |
| Disconnect | Whether the mechanism used to disconnect controllers (a web server inside SteamVR) responds. If it does not, neither a long press nor the on-screen buttons can disconnect |
| Power saving | Whether power saving is in use or active |

The Left, Right and Both buttons under "Disconnect now" disconnect without a long press.
To avoid accidental touches, they only act when pressed twice. The first press is cancelled after 4 seconds.

The screen has the following tabs. Values change one step at a time with the left and right arrows or − and +.

| Tab | What you can change |
| --- | --- |
| Long press | Whether a long press disconnects, the button for each hand, time to disconnect, time to the warning vibration, pause after a disconnect, which side to disconnect (the pressed side or both), input priority |
| Power | Whether to vibrate before disconnecting and how strongly, power saving settings |
| Integration | Integration with other tools. For now it has only OyasumiVR: whether to leave the brightness to OyasumiVR while Steam Link is connected to a PC. The helper's state and version, and whether Steam Link is connected, are also shown |
| Update | Automatic updates and the check interval. The current version and the time of the last check are also shown |
| General | Display language (the default, "Auto", follows the Steam display language), and whether to start automatically with Frame. You can also quit the tool here |

A change of the long press button takes effect after you close the dashboard.
If you assign a button to KxFrameControllerManager in the SteamVR controller binding screen, that binding takes precedence.

## Using power saving

Power saving lowers rendering quality once both controllers have been disconnected for 10 seconds.
Everything is restored when either controller reconnects.

It is disabled by default.
To use it, turn on "Save power when both are off" in the "Power" tab.
To lower the screen brightness as well, also turn on "Lower the brightness" in the same tab. This is also off by default.
Brightness fades down over about 2 seconds and comes back in about 0.5 seconds. "Brightness fade time" changes how long it takes; 0 switches instantly.

## Using it together with OyasumiVR

[OyasumiVR](https://github.com/Raphiiko/OyasumiVR) also changes the screen brightness of the Steam Frame.
If you use it while "Lower the brightness" is on, both tools write the same brightness setting.
Once this tool sees that something else has changed the brightness, it stops changing it and does not restore the original value either.
Even so, the brightness while you sleep can differ depending on which tool starts lowering it first.

To keep the brightness exactly as OyasumiVR sets it, turn on "Leave brightness to OyasumiVR" under "OyasumiVR" in the "Integration" tab.
While the helper that OyasumiVR installs on the headset is running and Steam Link is connected to a PC, this tool then does not change the brightness during power saving.
Power-saving rendering and long-press disconnecting stay the same.

While Steam Link is not connected to a PC, this tool changes the brightness as power saving is configured, even with the setting on.
The helper keeps running without a PC connection, and OyasumiVR on the PC stays connected to it, but OyasumiVR only changes the brightness while you are viewing the PC's SteamVR in the headset.

It is off by default.
The same tab shows whether the helper was found, whether it is running, its version, and whether Steam Link is connected.

## Updating

By default, the tool checks for a new version every 6 hours, and if one exists, installs it and restarts.
If the new version fails to start, the previous version is restored.

To update without waiting, press "Update now" twice in the "Update" tab of the settings screen.
The tool restarts when a new version is installed, so the tab disappears once and comes back.
You can also update from a terminal with the following command. Running the [installation](../README.en.md#installation) line again does the same.

```sh
~/.local/bin/kx-frame-controller-manager update
```

To stop automatic updates, turn off "Update automatically" in the "Update" tab.

## Quitting and autostart

If you point at the KxFCM icon at the bottom of the dashboard and press the "Close" button that appears, the tool rests until SteamVR starts the next time.
While it rests, the tab is gone, and neither the long-press power-off nor power saving works. Restarting SteamVR brings it back.

To stop the tool, press "Quit KxFCM" twice in the "General" tab of the settings screen.
The tab disappears when the tool quits.
The tool starts again the next time Frame starts.
Whether it is resting or stopped, to bring it back right away, choose "KxFrameControllerManager" from "Launch a program" in the VR menu.
Running the following command in a terminal does the same.

```sh
~/.local/bin/kx-frame-controller-manager start
```

If you do not want the tool to start with Frame, turn off "Start automatically with Frame" in the same tab.
Turning it off does not stop the running tool.
From then on, the tool runs only when you choose it from "Launch a program" or run `start` above.
From a terminal, `autostart on` and `autostart off` switch it, and `autostart` alone shows the current state.

## Uninstalling

The following command stops the background service and automatic updates and removes their registration.

```sh
~/.local/bin/kx-frame-controller-manager uninstall
```

This leaves the executable and settings in place.
To remove everything, run the following as well.

```sh
rm -f ~/.local/bin/kx-frame-controller-manager ~/.local/bin/kx-frame-controller-manager.old
rm -rf ~/.config/KxFrameControllerManager ~/.local/share/KxFrameControllerManager ~/.local/state/KxFrameControllerManager
```

If you used power saving, first make sure that `~/.local/state/KxFrameControllerManager/power_save.json` does not exist.
If the file is still there, the brightness and rendering settings changed by power saving have not been restored yet.
Start the tool once while SteamVR is running to restore them.

## Troubleshooting

Start by running `status` to see where things stop.

```sh
~/.local/bin/kx-frame-controller-manager status
```

- **`SteamVR: not connected`**: check that SteamVR is running. If it is, see "うまく動かないとき" (troubleshooting) in the [setup guide](setup.md#うまく動かないとき) (Japanese)
- **`27062: not reachable`** (shown as "Disconnect: unavailable" on the settings screen): the mechanism inside SteamVR that disconnects controllers is not responding. Restart SteamVR and try again. A SteamVR update may also have broken it
- **`Long-press detection: not working`**: the tool cannot read the button input. The reason is shown in parentheses. Right after SteamVR starts, wait about 10 seconds and run `status` again. If it continues, see "うまく動かないとき" (troubleshooting) in the [setup guide](setup.md#うまく動かないとき) (Japanese)
- **The serials do not match**: for safety, that hand is never disconnected by a long press. Reconnect the controller and run `status` again
- **The long press does nothing only while in a game**: the game may be taking the input. Set "Input priority" to "Highest" in the "Long press" tab and enable "Experimental overlay input overrides" in SteamVR. The assigned button then no longer works inside the game
- **The "KxFCM" tab does not appear**: check that the tool is running with `systemctl --user status kx-frame-controller-manager`. If it is not, start it with `~/.local/bin/kx-frame-controller-manager start`

Logs are available with `journalctl --user -u kx-frame-controller-manager`.
They are also kept per day in `~/.local/state/KxFrameControllerManager/logs/`.
If the problem remains, please report it in a [GitHub issue](https://github.com/limit7412/KxFrameControllerManager/issues) with the logs attached.

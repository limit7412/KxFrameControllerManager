# Development status

[日本語](status.md) | English

This page lists the implemented features, what has been verified on a real Steam Frame, and what has not been verified yet.
How to use the tool is in the [README](../README.en.md) and the [usage guide](usage.en.md), and how to verify on real hardware is in the [development guide](development.en.md#what-can-only-be-verified-on-real-hardware).

## Implemented features

The features planned for v1 are all in place.

- Reads a long press as a SteamVR Input action and sends a disconnect request to the SteamVR web server inside the headset (`127.0.0.1:27062`). The default assignment is a long press of View on the left and Menu on the right
- `status`, `list` and `disconnect` check connectivity and serial matching and can disconnect without a long press. `status` also shows whether the background service can detect long presses
- A settings screen tab, "KxFCM", appears in the SteamVR dashboard. It can show the state, disconnect manually, set the button assignment, the times and power saving, update, and switch the display language. "Disconnect" in the status shows whether `127.0.0.1:27062` above is reachable
- Runs in the background as a systemd user unit. Installation takes a single `curl ... | bash` line
- The settings screen or the `start`, `stop` and `autostart` commands can end and start the service and switch autostart
- "KxFrameControllerManager" appears in "Launch a program" in the VR menu, and choosing it starts the service
- The automatic update timer checks for a new version and replaces the executable, and restores the previous version if the new one does not start
- Power saving, which lowers brightness and image quality while both controllers are disconnected, is available. Both power saving and the item that lowers brightness are disabled by default, so enable them in the settings screen or the config file. If another tool or the user changes the brightness that power saving changed, this tool changes it no further and does not restore the original brightness either
- The settings screen and `status` show whether the OyasumiVR helper is installed, whether it is running, and its version. With the setting `oyasumivr.delegate` enabled, while the helper is running and the headset is connected to a PC over Steam Link, power saving does not change the brightness and leaves it to OyasumiVR (disabled by default)

## Verified on real hardware

- A disconnect request to 27062 disconnects the controller (2026-11-09)
- Power saving is entered and is left on reconnection (2026-11-10)
- How the screen changes when the brightness and the rendering profile are written (2026-11-17)
  - Writing `analogGain` once changes the backlight in a single step within 5 to 21 milliseconds. SteamVR does not smooth it
  - Whether `analogGain` is written at 10 Hz or 50 Hz, the backlight changes about once every 120 milliseconds. Lowering it over 2 seconds at 10 Hz shows steps, but they are not bothersome and there is no flicker
  - Switching `performanceProfile` while the screen is bright blacks the screen out for about 0.47 seconds. Lowering `analogGain` to the minimum before switching makes the blackout about 0.1 seconds and the drop in brightness about one sixth
  - Setting `performanceProfile` to Powersave makes SteamVR lower the backlight to about 70% over about 10 seconds. Going back to Performance restores it just as slowly
  - The range of `analogGain` on the HMD is 0.005 to 1.25, and the current value was 1.0
- Where the OyasumiVR helper is placed, and how things behave when used together (2026-12-06)
  - The helper is in `~/.local/share/oyasumivr_helper/`, and `current` is a link to `releases/<version>`. It keeps running even when not connected to a PC
  - When OyasumiVR is running on the PC, the connection from the PC to the helper (38440) is established even without Steam Link. The same goes for the connection to Steam on the PC (27036)
  - While not connected over Steam Link, there is neither a `vrlink` process nor a listener on UDP 10400. For the time it was connected, the log shows that SteamVR started `vrlink` and ended it on disconnect
  - With this tool's power saving disabled and only disconnecting in use, there was no contention over the brightness while OyasumiVR lowered and restored it. Disconnecting with a long press worked with the helper running

## Not verified yet

- That the detection of the helper and the display of its version match the actual state of the helper on the device (added 2026-12-06)
- That the `vrlink` process can be detected while connected to a PC over Steam Link (added 2026-12-06). Its absence while not connected was confirmed from the process list, but its presence while connected was only read from the log
- That power saving with `oyasumivr.delegate` enabled does not contend with OyasumiVR's fade (added 2026-12-06)
- That power saving does not overwrite brightness changed from elsewhere (added 2026-12-06). There are two points to check
  - That reading `analogGain` right after writing it returns a value within 0.00001. If a value further off is returned, this tool mistakes its own write for a change from elsewhere and stops restoring the brightness it lowered
  - That, when used together with OyasumiVR with `oyasumivr.delegate` disabled and the two fades overlap, one of them stops writing

- How the brightness fade of power saving (`power_save.fade_ms`) looks in a version that includes it (added 2026-11-17). The measurements above were made with a verification script that writes in the same way
- Whether a Background app can read SteamVR Input
- That "Long-press detection" in `status` matches the actual state of the service on the device (added 2026-11-17)
- Whether vibration is produced
- Quitting and switching autostart from the settings screen (added 2026-11-10)
- That the entry appears in the "Launch a program" list and that choosing it starts the service (added 2026-11-10)

The list of items that can only be verified on real hardware is in the [development guide](development.en.md#what-can-only-be-verified-on-real-hardware).

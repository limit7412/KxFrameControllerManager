<img src="docs/images/logo.svg" alt="KxFrameControllerManager logo" width="96" height="96">

# KxFrameControllerManager

[日本語](README.md) | English

KxFrameControllerManager disconnects a Steam Frame controller (equivalent to powering it off) when you hold one of its buttons.
It runs in the background on the headset and can be operated from inside VR.
While both controllers are disconnected, it can also lower screen brightness and rendering quality to save battery and reduce heat (disabled by default).

## Features

- Hold View on the left controller, or Menu on the right controller, for 2 seconds to disconnect that controller
- A disconnected controller reconnects when you press a button on it
- A "KxFCM" tab in the SteamVR dashboard lets you check status, disconnect right away, change buttons, timings and power saving, update, and switch the display language
- New versions are checked for and installed automatically. If a new version fails to start, the previous version is restored

## Requirements

- Steam Frame (SteamOS), with a way to run commands in a terminal on the headset
- SteamVR

While SteamVR is not running, the tool waits without doing anything.

## Installation

Run the following line in a terminal on the headset.
You can open a terminal with Konsole in desktop mode, or over ssh from a PC after enabling Developer Mode.

```sh
curl -fsSL https://raw.githubusercontent.com/limit7412/KxFrameControllerManager/master/packaging/get.sh | bash
```

This installs the latest stable release, registers it to run whenever you are logged in, and starts it.
sudo is not required, and nothing is written outside your home directory.

After installing, start SteamVR, connect both controllers, and check with the following command.

```sh
~/.local/bin/kx-frame-controller-manager status
```

If you see `SteamVR: connected`, `27062: reachable`, and `the OpenVR and 27062 serials match` for each hand, it is ready.
How to install a specific version, or install the tar.gz by hand, is described in the [setup guide](docs/setup.en.md).

## Usage

### Disconnecting a controller

Hold the button on the controller you want to disconnect.
By default this is View on the left and Menu on the right.

1. After 1 second, the controller vibrates once briefly. This is a warning; release the button now to cancel
2. After 2 seconds, it vibrates twice briefly and the controller you pressed is disconnected

To reconnect a disconnected controller, press any of its buttons.

### Settings tab

While the tool is running and connected to SteamVR, a "KxFCM" tab appears in the row at the bottom of the SteamVR dashboard.
Open it and use the controller pointer.
Changes are saved and applied immediately.

How to read the status, what each tab can change, power saving and use with OyasumiVR are described in the [usage guide](docs/usage.en.md).
Updating, quitting and autostart, uninstalling and troubleshooting are in the same guide.

## Documentation

- [Usage guide](docs/usage.en.md): the settings tab, power saving, use with OyasumiVR, updating, quitting and autostart, uninstalling, and troubleshooting
- [Setup guide](docs/setup.en.md): installation details, file locations, managing the background service
- [Configuration reference](docs/configuration.en.md): every item in the config file
- [Development status](docs/status.en.md): implemented features, and what has and has not been verified on real hardware
- [Architecture](docs/architecture.en.md)
- [Development guide](docs/development.en.md)
- [Messages on 27062](docs/protocol-27062.en.md)

## License

MIT License. Notices for third-party software are in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

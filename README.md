<!-- no-claude-badge:start -->
[![Anthropic Claude: Opted Out](https://img.shields.io/badge/Anthropic_Claude-Opted_Out-dc2626.svg)](./CLAUDE.md)
<!-- no-claude-badge:end -->

<p align="center">
  <img src="Support/AppIcon.png" width="120" alt="VolumeControl icon">
</p>

<h1 align="center">VolumeControl</h1>

<p align="center">
  A small macOS menu bar app for controlling the volume of external displays over DDC/CI.
</p>

<p align="center">
  <a href="README.zh-CN.md">简体中文</a> · English
</p>

---

VolumeControl is a volume-only fork of [MonitorControl](https://github.com/MonitorControl/MonitorControl). Brightness, contrast, gamma and software dimming have been removed. What remains is the part this app is meant to do: adjust an external display's hardware volume from the menu bar, the keyboard, or a shortcut.

## Features

- Volume icon in the menu bar instead of the original brightness/sun icon.
- One slider per DDC-capable display, plus an optional combined slider for all displays.
- Hardware volume and mute over DDC/CI.
- Native-looking volume OSD.
- Standard volume and mute keys, with fine adjustment support.
- Custom global shortcuts for volume up, volume down and mute.
- Per-display settings: polling, mute support, friendly name, DDC value range, curve, invert and remap.
- Settings stay focused: only DDC-capable external displays are listed, and advanced options appear only when needed.
- English and Simplified Chinese interface, following the system language.
- Optional launch at login.
- No network access, analytics, auto-updater or background services.

## Requirements

- macOS 13 Ventura or newer.
- An external display that supports DDC/CI volume control.
- A connection that passes DDC/CI through. Some USB-C hubs, DisplayLink docks, adapters and certain HDMI ports do not.

Built-in displays and most Apple displays do not expose volume over DDC, so they are not listed as controllable displays. This app intentionally does not fall back to software dimming or simulated volume.

## Install

Download the prebuilt Apple Silicon disk image from [GitHub Releases](https://github.com/usxs/VolumeControl/releases/latest).

1. Open the DMG.
2. Drag **VolumeControl** into **Applications**.
3. Launch it. The speaker icon appears in the menu bar.

To build it yourself instead, see [Build from source](#build-from-source).

If macOS blocks the ad-hoc signed build, right-click the app and choose **Open** once, or allow it under **System Settings → Privacy & Security**.

### Accessibility permission

Accessibility permission is only needed for the hardware volume and mute keys. Custom keyboard shortcuts work without it.

Grant permission in **System Settings → Privacy & Security → Accessibility** if you want the volume keys to control the external display.

## Usage

- Click the speaker icon to show the display volume slider.
- Open **Settings…** to configure menu behavior, keyboard control and per-display DDC options.
- Drag a slider or use the mute button to change the display volume.
- Use the keyboard volume keys, or set custom shortcuts under **Settings → Keyboard**.
- Hold Option while pressing a volume key to open the Sound settings pane, matching the system behavior.

## Build from source

Requirements:

- macOS 13 or newer.
- Command Line Tools. Xcode is not required.

```sh
xcode-select --install   # only if the tools are missing
./build-app.sh
open dist/VolumeControl.app
```

For a debug build:

```sh
swift run VolumeControl
```

The release build is ad-hoc signed. It is built for the architecture of the Mac that runs the build.

## Troubleshooting

**No display appears**

Check that the display supports DDC/CI and that the cable, adapter or dock passes DDC through. Try another input or a direct USB-C/DisplayPort connection.

**The slider moves but the display volume does not change**

Open **Settings → Displays**, select the display and try a different polling mode. Some monitors require a specific DDC value range; advanced settings expose minimum, maximum, curve, invert and remap options.

**Volume keys still change the Mac's internal audio**

Make sure VolumeControl has Accessibility permission. By default the app follows the original MonitorControl behavior and leaves the keys to macOS when the current audio output can handle them itself. Select the matching display as the audio output, or choose a different multi-display mode under **Settings → Keyboard**.

## Credits

VolumeControl is based on [MonitorControl](https://github.com/MonitorControl/MonitorControl) and reuses its DDC, OSD and keyboard handling ideas. Thanks to the MonitorControl contributors, [MediaKeyTap](https://github.com/MonitorControl/MediaKeyTap), [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts), [ddcctl](https://github.com/kfix/ddcctl) and the original Intel DDC work by [@reitermarkus](https://github.com/reitermarkus).

The app icon is derived from the MonitorControl project artwork.

## License

MIT. See [License.txt](License.txt) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

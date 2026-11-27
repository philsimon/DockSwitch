# Dock Switch

A small macOS menu bar app that shows or hides the Dock with one switch.

<img src="docs/menu.png" width="232" alt="The Dock Switch menu, showing the Dock switch, the Open at login checkbox, and the Quit button">

## How It Works

Click the menu bar icon and flip the Dock switch:

- On: the Dock stays on screen.
- Off: the Dock hides until you point at it.

The icon shows the current state. A filled pill means the Dock stays on screen, and an outlined pill means it hides.

Behind the switch, the app runs two standard commands:

```sh
defaults write com.apple.dock autohide -bool <true|false>
killall Dock
```

The second command restarts the Dock, so expect it to blink briefly. If you change the setting elsewhere, the app catches up the next time you open its menu.

The menu also offers an "Open at login" checkbox and a Quit button.

## Requirements

- macOS 13 or later.
- Xcode or the Command Line Tools (`xcode-select --install`).

## Build and Install

```sh
git clone https://github.com/philsimon/DockSwitch.git
cd DockSwitch
./build.sh
cp -R "build/Dock Switch.app" /Applications/
open "/Applications/Dock Switch.app"
```

The script builds for your Mac's processor and signs the app locally (ad hoc). The project does not ship a notarized download.

Turn on "Open at login" only after you copy the app to Applications. Each build deletes the `build` folder.

## Uninstall

1. Clear the "Open at login" checkbox.
2. Quit Dock Switch.
3. Delete the app from Applications.

The Dock keeps your last setting.

## Project Layout

| Path | Purpose |
|---|---|
| `Sources/DockSwitch.swift` | The app. |
| `Tools/make_icon.swift` | Draws the app icon at build time. |
| `Info.plist` | App bundle settings. |
| `build.sh` | Builds and signs the app. |

## License

[MIT](LICENSE)

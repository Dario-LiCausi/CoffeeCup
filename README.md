# CoffeeCup ☕

A tiny native macOS app that keeps your Mac awake with one click.
It is a friendly front end for the built-in `caffeinate` command: click the cup to turn it on, and click again to turn it off.

| ON: hot cup, Mac stays awake | OFF: cold cup, Mac sleeps normally |
|:---:|:---:|
| <img src="docs/screens/cup-on.png" width="200"> | <img src="docs/screens/cup-off.png" width="200"> |

## Features

- **One-click toggle.** Click the app in the Dock, Launchpad, Finder or the menu bar.
- **See the state at a glance.** A hot red lid with steam means ON. A cold blue lid with snowflakes means OFF.
- **Timers.** Stay awake for 15 min, 30 min, 1 h, 2 h, 4 h, 8 h, until 6 PM, or indefinitely. While a timer runs, the lid slowly cools from red to blue, and caffeinate switches off by itself when time is up.
- **Menu bar cup.** Left-click toggles and right-click opens the menu. The time left is shown next to the cup.
- **Dock badge.** Shows `ON` or the time left (e.g. `1:23`). You can hide it.
- **Keep Display Awake.** Choose whether the screen stays on too, or only the Mac.
- **Open at Login**, plus an option for whether it turns on when the app opens.
- **No leftovers.** caffeinate stops when you quit, and also if the app crashes (`caffeinate -w`).

<img src="docs/screens/menu.png" width="420">

<img src="docs/screens/dock-badge.png" width="420">

The same menu is available by right-clicking the Dock icon or the menu bar cup, and from the app menu.

## Requirements

- macOS 13 Ventura or later
- Xcode Command Line Tools (for `swiftc`): `xcode-select --install`

## Build & install

```sh
git clone https://github.com/Dario-LiCausi/CoffeeCup.git ~/CoffeeCup
cd ~/CoffeeCup
./build.sh
```

This compiles the app, generates the icon, signs it locally (ad-hoc) and installs it to `/Applications/CoffeeCup.app`.
To put it in the Dock, open it, right-click its Dock icon and choose **Options → Keep in Dock**.

## Check that it's working

To check CoffeeCup's own caffeinate process:

```sh
pgrep -P "$(pgrep -x CoffeeCup)" caffeinate >/dev/null && echo "CoffeeCup: ON" || echo "CoffeeCup: OFF"
```

(A plain `pgrep caffeinate` also finds caffeinate processes started by other programs or by hand in a terminal.)

To see what macOS reports is keeping the Mac awake:

```sh
pmset -g assertions | grep -i caffeinate
```

## How it works

- `Sources/main.swift`: the app. It runs `/usr/bin/caffeinate -di -w <app pid>` (`-i` only if *Keep Display Awake* is off), and adds `-t <seconds>` for timers as a safety net.
- `Sources/CupDrawing.swift`: all icons are drawn in code. There are no image assets. The `.icns` file is generated at build time.
- `tools/render-screens.sh`: regenerates the images in `docs/screens/`.

## Notes

- **Open at Login** may not work for a locally signed build on some macOS versions. If it fails, add CoffeeCup manually in **System Settings → General → Login Items**.
- The first time you open the app, macOS might ask you to confirm. If it does, right-click the app and choose **Open**.

## License

[MIT](LICENSE) © 2026 Dario Li Causi

# Cyber Singing Bowl

[中文](README.md)

Worn out from reading papers? From running experiments? From the daily grind? Come cleanse your soul with a cyber singing bowl, fam 👪

A little singing bowl that floats on your Mac desktop and rings when your mouse passes over it.

**[Play online · Touch supported](https://chenypovo.github.io/cyber-singing-bowl/)**  ·  **[Download for macOS · v1.0.0 · DMG](https://github.com/Chenypovo/cyber-singing-bowl/releases/download/v1.0.0/Singing-Bowl-1.0.dmg)**

[![Simulated Mac desktop showing a strike, circling the rim, switching styles and moving the bowl](docs/mac-demo.webp)](https://chenypovo.github.io/cyber-singing-bowl/docs/mac-demo.mp4)

**[▶ Watch with sound · 13 seconds](https://chenypovo.github.io/cyber-singing-bowl/docs/mac-demo.mp4)**

## Realistic and pixel styles

Right-click the bowl and choose Realistic or Pixel. Pair either style with the Deep or Bright tone.

![The bowl in its realistic and pixel styles](docs/demo.webp)

## Install

Requires macOS 14 or later, on Apple silicon or Intel.

1. Download `Singing-Bowl-1.0.dmg` from the Releases page.
2. Open the DMG, drag Singing Bowl (颂钵) into Applications, then open it from Applications.
3. This build is ad hoc signed and has not been notarized by Apple. If macOS cannot verify the developer, dismiss the alert. If you trust the download, go to System Settings → Privacy & Security, find Singing Bowl, click Open Anyway and confirm. Stop if macOS reports damage or malware.

## Usage

- **Pass over it** to strike it. Faster is louder.
- **Circle the rim** to make it sing.
- **Click** to strike on release.
- **Drag** to reposition the bowl without striking it.
- **The small round button** at the upper right stops it reacting, so it can only be dragged. Press again to resume.
- **Right-click** to switch between the realistic and pixel styles, and to change tone, volume and size.

Click the Dock icon for the settings window. Closing that window hides it. In the same window you can choose to hide the Dock icon as well, or to quit. With the Dock icon hidden, open Settings from the bowl in the menu bar.

![Settings window](docs/settings.png)

## Build

You only need the Xcode command line tools (`xcode-select --install`).

```bash
./app/build.sh      # makes dist/颂钵.app
./app/make_dmg.sh   # also packs it into a DMG
```

| File | What it holds |
|---|---|
| `index.html` | The web prototype, and the source for both bowls and their sound |
| `app/pet.template.html` | The desktop page. The build copies the bowl code in from `index.html` |
| `app/main.swift` | Floating window, mouse tracking, menus |
| `app/settings.swift` | Settings window |
| `app/make_icon.sh` | Renders the app icon again |

To change how it feels, edit `strikeFeel` in `index.html`. To change how it sounds, edit `MODES`.

## License

[MIT](LICENSE). The realistic bowl uses [three.js](https://threejs.org), see [THIRD-PARTY.md](THIRD-PARTY.md).

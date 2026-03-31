<p align="center">
  <img src="icon.png" width="128" height="128" alt="Sprite Sheet Slicer icon">
</p>

<h1 align="center">Sprite Sheet Slicer for macOS</h1>

<p align="center">
  A fast, lightweight tool to slice sprite sheets into individual frames — built natively for Mac.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS-blue" alt="Platform">
  <img src="https://img.shields.io/badge/macOS-13.0%2B%20(Ventura)-green" alt="macOS Version">
  <img src="https://img.shields.io/badge/architecture-Apple%20Silicon%20(arm64)-orange" alt="Architecture">
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="License">
</p>

---

## Download

**[⬇ Download SpriteSheetSlicer-macOS-arm64.zip]([SpriteSheetSlicer-macOS-arm64.zip](https://github.com/SonyPan82/SpriteSheetSlicer-macOS/releases/tag/release))**

> Unzip, drag to Applications, and double-click to launch.
>
> On first launch, macOS may block the app. Go to **System Settings → Privacy & Security** and click **Open Anyway**.

---

## Features

- **Interactive sprite preview** — visual grid overlay, hover highlighting, click to select/deselect
- **Flexible grid configuration** — sprite dimensions, margins, and spacing between frames
- **Zoom & pan** — scroll to zoom, drag to pan across large sprite sheets
- **Batch export** — extract all selected sprites as individual PNG files
- **JSON export** — generate a metadata file with sprite coordinates for use in game engines
- **Custom sprite naming** — right-click any sprite to give it a custom export name
- **Drag & drop** — drop an image directly onto the preview area to load it
- **Native macOS interface** — built with SwiftUI, dark mode support, lightweight (~500 KB)

---

## Compatibility

| Requirement | Minimum |
|---|---|
| **macOS version** | macOS 13.0 Ventura or later |
| **Architecture** | Apple Silicon (M1, M2, M3, M4) |
| **Compatible Macs** | MacBook Air 2022+, MacBook Pro 2021+, iMac 2021+, Mac mini 2020+, Mac Studio 2022+, Mac Pro 2023+ |

> Intel Macs are not supported by this build. To run on Intel, clone the repo and build from source (see below).

---

## Build from source

Requires Swift 5.9+ (included with Xcode 15+ or Command Line Tools).

```bash
git clone <this-repo>
cd SpriteSheetSlicer
swift build -c release
```

The compiled binary will be at `.build/release/SpriteSheetSlicer`.

To create a full `.app` bundle:

```bash
# Build
swift build -c release

# Assemble .app
mkdir -p dist/SpriteSheetSlicer.app/Contents/{MacOS,Resources}
cp .build/release/SpriteSheetSlicer dist/SpriteSheetSlicer.app/Contents/MacOS/
cp AppIcon.icns dist/SpriteSheetSlicer.app/Contents/Resources/
cp SpriteSheetSlicer/Info.plist dist/SpriteSheetSlicer.app/Contents/

open dist/SpriteSheetSlicer.app
```

---

## Usage

1. **Load an image** — click Browse or drag & drop a sprite sheet (PNG, JPG, BMP, TIFF)
2. **Configure the grid** — set sprite width/height, margins, and spacing
3. **Select sprites** — click individual sprites to toggle selection, or use Select All / Deselect All
4. **Export** — choose an output folder, then click **Extract Selected Sprites** for PNGs or **Export JSON** for metadata

---

## Credits

This project is a native macOS port of the original open-source [Sprite Sheet Slicer](https://github.com/Miisan-png/sprite-sheet-slicer) by [Miisan-png](https://github.com/Miisan-png).

The original tool was built with C++/OpenGL/ImGui for cross-platform use. This version rewrites it entirely in Swift/SwiftUI for a native Mac experience.

---

## License

MIT — see [LICENSE](LICENSE) for details.

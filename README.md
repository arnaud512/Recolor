<p align="center"><img src="docs/icon.png" width="128" height="128" alt="Recolor icon"></p>

<h1 align="center">Recolor</h1>

A macOS menu bar app for color-blind people. It recolors **only the apps you choose**, such as a git client whose red and green diff lines look the same, or the whole screen.

![A git diff in Tower, as seen with deuteranopia, before and after Recolor](docs/diff.png)

macOS has built-in color filters (Accessibility > Display > Color Filters), but they always cover the whole screen. Recolor applies the same corrections window by window, and adds daltonization and a color-blindness simulator, so designers and developers can also check how their own app looks to color-blind users.

<p align="center">
  <img src="docs/panel.png" width="300" alt="Menu bar panel: filtered apps, whole screen switch, current filter">
  <img src="docs/settings.png" width="520" alt="Settings: filter, method (Apple, daltonization, simulation) and intensity">
</p>

## Features

- **Per-app filtering**: tick apps in the menu bar panel; their windows, sheets, menus and popovers are filtered, nothing else.
- **Whole screen mode**: one switch to filter every display.
- **Filters**: Grayscale, Red/Green (protanopia), Green/Red (deuteranopia), Blue/Yellow (tritanopia), each with an intensity slider (mild forms, the "-anomaly" ones, use the same filter at a lower intensity).
- **Two correction methods**:
  - **Apple**: the exact matrices of the macOS color filters.
  - **Daltonization** (Fidaner et al. 2005): simulates the color-blind view, then moves what is lost to green and blue, so colors already seen well change less. Red-green only; Blue/Yellow keeps Apple's recipe because the simulation model does not hold for tritanopia.
- **Simulator** (Machado et al. 2009): shows what a color-blind person sees, to check your own app's accessibility or to show others how you see (see [Test your app for color blindness](#test-your-app-for-color-blindness)). The intensity is the severity (mild forms at low values); Gray simulates achromatopsia.
- **Own setting per app**, or one global setting for all apps.
- **Shortcuts**: `⌃⌥⌘B` turns Recolor on or off, `⌃⌥⌘A` filters (or stops filtering) the app in front, `⌃⌥⌘G` turns whole screen mode on or off, each with a confirmation bubble.
- **Screenshots and screen sharing** keep the original colors.
- Menu bar icon shows the state: struck through when off, one circle filled when at least one app is filtered, both filled in whole screen mode.
- Open at login, link to an online color-blindness test.
- Localized in English, French, German, Spanish, Italian, Portuguese (Brazil and Portugal), Dutch, Russian, Japanese, Korean and Chinese (Simplified and Traditional).

## Test your app for color blindness

About 1 in 12 men and 1 in 200 women have a color vision deficiency. Recolor's simulator shows your app, website or design the way they see it, live, while you use it:

1. Open Recolor's settings, choose **Simulation** as the method, then the type: Red/Green (protanopia), Green/Red (deuteranopia, the most common), Blue/Yellow (tritanopia) or Gray (achromatopsia).
2. Set the intensity: it is the severity. Low values show the mild forms (protanomaly, deuteranomaly, tritanomaly), 100% the complete ones.
3. Tick your app in the menu bar panel (Xcode's Simulator, a browser, Figma…), or press `⌃⌥⌘G` for the whole screen.
4. Press `⌃⌥⌘A` (or `⌃⌥⌘G`) to flip between normal and simulated vision while you look at the same screen.

What to look for: information carried by color alone (red error vs green success, chart series, status dots, links, form validation), which the WCAG success criterion 1.4.1 "Use of Color" asks to back up with text, icons or patterns.

Limits: the simulation is a model (Machado et al. 2009), close to what most color-blind people report but not exact for everyone. Screenshots and screen recordings show the original colors, so they cannot capture the simulated view.

## Install

Requirements: macOS 15 or later, Xcode command line tools. Tested on macOS 27 (Apple Silicon).

```sh
git clone <this repo> && cd Recolor
./build.sh run      # builds build/Recolor.app (ad-hoc signed) and opens it
```

Copy `build/Recolor.app` to `/Applications` to keep it, then turn on "Open Recolor at login" in its settings.

No permission is needed: Recolor never reads the screen.

## How it works

For each window of a chosen app, Recolor keeps a transparent, click-through window exactly over it and just in front of it. That window holds a `CABackdropLayer` with a CoreAnimation `lut` filter: WindowServer applies a 3D color table to whatever is behind it, on the GPU, while compositing. There is no screen capture and no extra rendering pass in the app itself.

- Window positions come from `CGWindowListCopyWindowInfo`, polled at 30 Hz while a mouse button is down (dragging) and 7.5 Hz otherwise.
- The color table is a 32 × 1024 sRGB image (red = x, green = y mod 32, blue = y / 32), stored with a 0.888 power to cancel the gamma the filter adds. This format was found by probing.
- Apple's matrices were read from `MADisplayFilterCreate…` / `MADisplayFilterGetMatrix` (MediaAccessibility framework) on macOS 27 and are hard-coded in `Filters.swift`. Apple's intensity is a linear blend with the identity.

### Limits

- `CABackdropLayer`, `CAFilter` and its `lut` type are **private APIs**: a macOS update can break them. Recolor checks they exist and shows "Not compatible with this version of macOS" instead of crashing.
- A newly shown window or menu can appear unfiltered for a fraction of a second, until the next poll.
- The matrices are applied to display (sRGB) values. If Apple applies them to linear light instead, colors differ slightly; `defaults write com.qeezon.Recolor matrixInLinearLight -bool true` switches to linear light for comparison (restart the app).

## Tests

```sh
swift test                          # 40 tests (Swift Testing)
swift test --enable-code-coverage   # with coverage
```

The tests cover the color maths (Apple matrices, daltonization, Machado simulation, intensity, color table layout and cache) and the settings model (defaults, persistence, migration of old settings). WindowServer rendering, window tracking, global shortcuts and SwiftUI views are not unit-tested: they need a real desktop.

## Project layout

| File | Role |
|---|---|
| `Sources/Recolor/RecolorApp.swift` | App entry, menu bar icon |
| `Sources/Recolor/PanelView.swift` | Menu bar panel (apps, whole screen, filter summary) |
| `Sources/Recolor/SettingsView.swift` | Settings window (filter, method, intensity, general) |
| `Sources/Recolor/Components.swift` | Filter tiles, spectrum strips, intensity slider |
| `Sources/Recolor/HUD.swift` | Confirmation bubble of the front-app shortcut |
| `Sources/Recolor/Model.swift` | Settings, persistence, shortcuts |
| `Sources/Recolor/Filters.swift` | Filters, methods, color table |
| `Sources/Recolor/Machado.swift` | Simulation matrices by severity (Machado et al. 2009) |
| `Sources/Recolor/Tracker.swift` | Filter windows that follow the apps' windows |
| `Sources/Recolor/HotKey.swift`, `AppInfo.swift` | Global shortcuts, app names and icons |
| `Tests/RecolorTests/` | Unit tests |
| `Resources/*.lproj` | Translations (keys are the English strings) |
| `tools/make-icon.swift` | Draws the app icon (`swift tools/make-icon.swift`) |

## License

MIT, see [LICENSE](LICENSE).

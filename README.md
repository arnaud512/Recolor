<p align="center"><img src="docs/icon.png" width="128" height="128" alt="Recolor icon"></p>

<h1 align="center">Recolor</h1>

<p align="center">
  <strong>Tell red from green again, only where it matters.</strong><br>
  A free macOS menu bar app that recolors the apps you choose for color-blind eyes,<br>
  and shows everyone else how color-blind people see their work.
</p>

<p align="center">
  <img src="https://img.shields.io/github/v/release/arnaud512/Recolor?label=version" alt="Latest version">
  <img src="https://img.shields.io/badge/macOS-15%2B-black?logo=apple" alt="macOS 15+">
  <img src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white" alt="Swift 6">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license">
  <img src="https://img.shields.io/badge/languages-13-informational" alt="13 languages">
  <img src="https://img.shields.io/badge/price-free-brightgreen" alt="Free">
</p>

<p align="center">
  <a href="https://github.com/arnaud512/Recolor/releases/latest/download/Recolor.zip"><img src="docs/download.png" width="368" alt="Download Recolor for macOS"></a><br>
  <sub>Free · signed and notarized by Apple · macOS 15 or later · Apple Silicon and Intel</sub>
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/hero-dark.png">
  <img src="docs/hero-light.png" alt="The same git diff in Tower: with normal vision, as seen with deuteranopia, and as seen with deuteranopia through Recolor">
</picture>

<p align="center"><em>One git diff, three ways. With deuteranopia, deleted and added lines turn the same brown. Through Recolor, they become blue and yellow.</em></p>

## The problem

Around **1 in 12 men** and **1 in 200 women** are color-blind. For most of them, red and green look alike, and that is exactly the pair our software loves: git diffs, test results, stock charts, status dots, error messages, maps.

macOS has color filters built in (Accessibility > Display > Color Filters), but they recolor **the whole screen**. Your photos, your videos, your design work, everything shifts, just to read one diff. So most people turn them off and squint.

## The fix

Recolor applies the correction **only to the apps you tick**. Your git client gets readable diffs; Photos, Safari and the rest of your screen keep their true colors.

<p align="center">
  <img src="docs/panel.png" width="300" alt="Menu bar panel: filtered apps, whole screen switch, current filter">
  <img src="docs/settings.png" width="520" alt="Settings: filter, method (Apple, daltonization, simulation) and intensity">
</p>

- **Per app, in one click.** Tick an app in the menu bar panel: its windows, sheets, menus and popovers are recolored, nothing else. Or press `⌃⌥⌘A` to toggle the app in front.
- **Or the whole screen**, with one switch or `⌃⌥⌘G`.
- **All the main types of color blindness**: Red/Green (protanopia), Green/Red (deuteranopia), Blue/Yellow (tritanopia) and Gray, each with an intensity slider for the milder forms (protanomaly, deuteranomaly, tritanomaly).
- **Two ways to correct**:
  - **Apple**: the exact color filters of macOS, now per app.
  - **Daltonization**: simulates your vision, then moves what you miss to colors you see well. Colors you already see correctly barely change.
- **One setting for all apps, or one per app.** A stronger filter for your git client, a gentle one for your charts.
- **See it instantly**: every filter shows its effect on a color spectrum, before and after.
- **Out of the way**: `⌃⌥⌘B` turns everything on or off, a small bubble confirms each shortcut, and the menu bar icon tells you what is filtered.
- **Not sure which type you have?** A link to a free online test is one click away in the settings.

## See through color-blind eyes

Recolor is also a **color-blindness simulator**, for two kinds of people:

**Designers and developers**: check your app, website or mockup the way color-blind users see it, live, while you work.

1. In the settings, choose **Simulation** as the method, then a type (Green/Red is the most common).
2. Set the intensity: it is the severity, from mild forms to complete color blindness.
3. Tick your app (Xcode's Simulator, a browser, Figma…) or press `⌃⌥⌘G` for the whole screen.
4. Flip between normal and simulated vision with `⌃⌥⌘A` or `⌃⌥⌘G` on the same screen.

Look for information carried by color alone: red error versus green success, chart series, status dots, links, form validation. WCAG success criterion 1.4.1 "Use of Color" asks to back it up with text, icons or patterns.

**Color-blind people**: show your friends, family or team how you actually see their slides, dashboards and maps. It explains more than any description.

![A git diff in Tower with normal vision, then as seen with protanopia, deuteranopia and tritanopia, without and with Recolor](docs/diff.png)

<p align="center"><em>The same diff with each type of color blindness (simulated), without and with Recolor's matching filter. Tritanopia keeps red and green apart, so there the filter changes little.</em></p>

The simulation uses the model of Machado et al. (2009), the reference in research and in most simulators. It is close to what most color-blind people report, but no model is exact for everyone.

## Why you can trust it

- **No permissions.** Recolor never reads your screen: macOS itself applies the colors, on the GPU, while drawing.
- **Your screenshots stay true.** Screenshots and screen sharing show the original colors, not the filtered ones.
- **Light.** About 1% of one CPU core at idle on an Apple Silicon Mac (measured on the author's machine).
- **Private.** No network, no account, no analytics. Settings stay on your Mac.
- **Free and open source**, MIT licensed. Read every line.

## Install

1. [Download **Recolor.zip**](https://github.com/arnaud512/Recolor/releases/latest/download/Recolor.zip) and open it.
2. Drag **Recolor** to your Applications folder and open it. It is signed and notarized by Apple, so it opens without a warning.
3. The icon appears in the menu bar: two crossing circles. Tick the apps to recolor, and turn on **Open Recolor at login** in the settings.

Requires macOS 15 or later, on Apple Silicon or Intel.

Speaks English, French, German, Spanish, Italian, Portuguese (Brazil and Portugal), Dutch, Russian, Japanese, Korean and Chinese (Simplified and Traditional).

### Build from source

You need the Xcode command line tools (`xcode-select --install`).

```sh
git clone https://github.com/arnaud512/Recolor.git && cd Recolor
./build.sh run      # builds build/Recolor.app (ad-hoc signed) and opens it
```

## FAQ

**Is it really free?** Yes. No trial, no in-app purchase, no ads.

**Why isn't it on the Mac App Store?** Recolor uses private macOS APIs to recolor single windows, which the App Store does not allow.

**Will a macOS update break it?** It can: those private APIs are not guaranteed by Apple. Recolor checks for them at launch and tells you "Not compatible with this version of macOS" instead of misbehaving. It is tested on macOS 27.

**Which filter should I pick?** Start with Green/Red (deuteranopia), the most common type, at 100%, with your app open next to the settings window: it changes live. Try Daltonization too, and keep what makes the two colors you confuse easiest to tell apart.

**Does it work with the macOS color filters on?** Yes, but both effects add up. Turn the macOS filter off (`⌥⌘F5`) for apps that Recolor handles.

## Under the hood

For each window of a chosen app, Recolor keeps a transparent, click-through window exactly over it and just in front of it. That window holds a `CABackdropLayer` with a CoreAnimation `lut` filter: WindowServer applies a 3D color table to whatever is behind it, on the GPU, while compositing. There is no screen capture and no extra rendering pass in the app itself.

- Window positions come from `CGWindowListCopyWindowInfo`, polled at 60 Hz while a mouse button is down and for half a second after, 7.5 Hz otherwise. A newly shown window or menu can appear unfiltered for a fraction of a second.
- When no other window overlaps a chosen window from the front, its filter window sits one window level above it, so a click that brings the app's window forward cannot pass in front of the filter.
- The color table is a 32 × 1024 sRGB image (red = x, green = y mod 32, blue = y / 32), stored with a 0.888 power to cancel the gamma the filter adds. This format was found by probing.
- **Apple method**: the matrices were read from `MADisplayFilterCreate…` / `MADisplayFilterGetMatrix` (MediaAccessibility framework) on macOS 27 and are hard-coded in `Filters.swift`. Apple's intensity is a linear blend with the identity. They are applied to display (sRGB) values; `defaults write com.qeezon.Recolor matrixInLinearLight -bool true` applies them to linear light instead, for comparison (restart the app).
- **Daltonization**: Fidaner et al. (2005) with Viénot's LMS model. Red-green only: Blue/Yellow keeps Apple's recipe, because that simulation model does not hold for tritanopia.
- **Simulation**: Machado, Oliveira & Fernandes (2009), Table 1 (one matrix per 0.1 of severity, interpolated), applied to linear RGB. Gray uses Rec. 709 luminance (achromatopsia).

### Tests

```sh
swift test                          # 40 tests (Swift Testing)
swift test --enable-code-coverage   # with coverage
```

The tests cover the color maths (Apple matrices, daltonization, Machado simulation, intensity, color table layout and cache) and the settings model (defaults, persistence, migration of old settings). WindowServer rendering, window tracking, global shortcuts and SwiftUI views are not unit-tested: they need a real desktop.

### Releasing

`./build.sh release` builds a universal app, signs it with a "Developer ID Application" certificate and the hardened runtime, notarizes it, staples the ticket and writes `build/Recolor-<version>.zip`. Notarization credentials come from `NOTARY_PROFILE` (a `notarytool store-credentials` profile) or from `NOTARY_KEY`, `NOTARY_KEY_ID` and `NOTARY_ISSUER` (an App Store Connect API key).

### Project layout

| File | Role |
|---|---|
| `Sources/Recolor/RecolorApp.swift` | App entry, menu bar icon |
| `Sources/Recolor/PanelView.swift` | Menu bar panel (apps, whole screen, filter summary) |
| `Sources/Recolor/SettingsView.swift` | Settings window (filter, method, intensity, general) |
| `Sources/Recolor/Components.swift` | Filter tiles, spectrum strips, intensity slider |
| `Sources/Recolor/HUD.swift` | Confirmation bubble of the shortcuts |
| `Sources/Recolor/Model.swift` | Settings, persistence, shortcuts |
| `Sources/Recolor/Filters.swift` | Filters, methods, color table |
| `Sources/Recolor/Machado.swift` | Simulation matrices by severity (Machado et al. 2009) |
| `Sources/Recolor/Tracker.swift` | Filter windows that follow the apps' windows |
| `Sources/Recolor/HotKey.swift`, `AppInfo.swift` | Global shortcuts, app names and icons |
| `Tests/RecolorTests/` | Unit tests |
| `Resources/*.lproj` | Translations (keys are the English strings) |
| `tools/make-icon.swift` | Draws the app icon (`swift tools/make-icon.swift`) |

## Contributing

Issues and pull requests are welcome, especially:

- **Translations**: each language is one `Resources/<language>.lproj/Localizable.strings` file whose keys are the English strings.
- **Feedback from color-blind users**: which filter and method work best for you, and in which apps.

## Credits

- Color filter matrices: Apple, macOS Accessibility.
- Daltonization: O. Fidaner, P. Lin, N. Ozguven, *Analysis of Color Blindness* (2005), with the LMS model of F. Viénot, H. Brettel, J. Mollon (1999).
- Simulation: G. M. Machado, M. M. Oliveira, L. A. F. Fernandes, *A Physiologically-based Model for Simulation of Color Vision Deficiency*, IEEE TVCG (2009).
- Online test: [EnChroma](https://enchroma.com/pages/test).

## License

MIT, see [LICENSE](LICENSE).

# Accessibility Statement

**Shattered4D** is committed to making 4D geometry and linear algebra visualization accessible to as many users as possible on macOS.

---

## Current Accessibility Features

* **Full Keyboard Navigation:** All 4D planar rotations (`XY`, `XZ`, `YZ`, `XW`, `YW`, `ZW`), polytope switching (Tesseract / Hypersphere), and screen controls can be operated entirely via keyboard shortcuts without requiring mouse or trackpad precision (MANUAL ROTATION HAS BEEN SCRAPPED).
* **Native macOS Windowing & Menu Bar:** Built using standard `AppKit` (`NSWindow` and `NSMenu`), ensuring full compatibility with **VoiceOver**, macOS keyboard focus navigation, and standard system shortcuts (`Cmd+Q`, `Cmd+M`, window resizing).
* **High-Contrast Wireframe Rendering:** Renders crisp, high-contrast cyan/violet vector lines against a dark background (`#0D0D14`) to maximize edge legibility across Retina and standard displays.
* **Adjustable Rotation & Motion Control:** Users can pause auto-rotation or manually step through 4D rotation angles to inspect projections comfortably without continuous motion.

---

## Photosensitivity & Motion Notice

Rotating 4D polytopes (particularly high-density wireframes like the 4D Hypersphere along `XW` or `ZW` planes) can create rapid geometric intersections and visual motion. If you are sensitive to motion or rapid visual changes, we recommend pausing continuous auto-rotation and using manual step controls. (MANUAL STEP CONTROLS ALSO REMOVED)

---

## Planned Improvements

* Respecting macOS **Reduce Motion** (`NSWorkspace.accessibilityDisplayShouldReduceMotion`) automatically on launch by disabling default auto-rotation.
* Respecting macOS **Increase Contrast** (`NSWorkspace.accessibilityDisplayShouldIncreaseContrast`) with thicker wireframe primitives and higher-luminance color palettes.
* Adding customizable colorblind-friendly shader themes in `Shader4D.metal`.

---

## Feedback & Reporting Accessibility Barriers

If you encounter any accessibility barriers while using **Shattered4D** or navigating this repository, please open an issue using our [Bug Report Template](.github/ISSUE_TEMPLATE/bug_report.yml) or reach out via the contact info on the maintainer's GitHub profile.

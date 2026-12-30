## Summary
<!-- Briefly describe what this Pull Request does (e.g., adds 16-cell polytope, fixes ZW rotation math, updates Shader4D.metal) -->

## Related Issue
<!-- Link any related issue using "Closes #123" -->
Closes #

## Type of Change
- [ ] Bug fix (non-breaking change that resolves an issue)
- [ ] New 4D geometry / polytope
- [ ] Metal shader / rendering improvement
- [ ] Build system / CMake update
- [ ] Documentation update

## Testing & Verification
Please confirm you have tested the following before submitting:
- [ ] Compiles cleanly with `cmake -B build && cmake --build build` (zero new compiler warnings)
- [ ] Universal binary builds properly (`x86_64` and `arm64`) targeting macOS 12.0+
- [ ] `Shader4D.metal` compiles at runtime with no Metal validation errors
- [ ] Tested interactively in `Shattered4D.app` (verified 4D rotations and window resizing)

## Screenshots / Screen Recording (If Applicable)
<!-- Drag and drop a screenshot or short screen recording showing visual or shader changes -->

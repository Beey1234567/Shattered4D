# Contributing to Shattered4D

Thank you for your interest in contributing to **Shattered4D**! Whether you are adding a new 4D polytope, refining the Metal shaders, or improving macOS UI controls, your help is welcome.

Please make sure to review our [Code of Conduct](CODE_OF_CONDUCT.md) before participating.

---

## Project Architecture & Philosophy

To keep **Shattered4D** lightweight, readable, and easy to port to higher dimensions in the future, please adhere to these core design rules:

1. **Zero Third-Party Dependencies:** Only use the C++17 standard library and native Apple frameworks (`Cocoa`, `Metal`, `MetalKit`, `QuartzCore`, and `<simd/simd.h>`).
2. **Decoupled 4D Math (`src/Math4D.hh` & `src/Math4D.cpp`):** Keep all 4D linear algebra, rotation planes, and polytope generators in pure C++17 with **no Objective-C or Metal imports**.
3. **Runtime Metal Shader Compilation (`src/shaders/Shader4D.metal`):** Shaders are bundled into `Resources/shaders/` and compiled at runtime via `newLibraryWithSource:` so the entire project builds using only **XcodeCommand Line Tools** (no full Xcode installation required).
4. **Universal macOS 12.0+ Support:** All changes must compile cleanly for both Intel (`x86_64`) and Apple Silicon (`arm64`) targeting macOS 12.0 or newer.

---

## Local Development Setup

### Prerequisites
* macOS 12.0 (Monterey) or later
* **Xcode Command Line Tools** (`xcode-select --install`)
* **CMake** 3.16+ (`brew install cmake`)

### Building & Running
```bash
git clone https://github.com/Beey1234567/Shattered4D
cd Shattered4D

# Configure & build the Universal .app bundle
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build

# Launch Shattered4D
open build/Shattered4D.app

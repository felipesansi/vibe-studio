# Vibe Studio

Vibe Studio is a native Linux development environment focused on a practical, keyboard-friendly workflow for .NET and general-purpose projects.

## Project status

This repository is the initial foundation. The current implementation is an early Qt 6 / C++20 / QML prototype; features such as language-server integration, debugging, NuGet workflows, and advanced .NET scaffolding are planned and are not yet complete.

## Direction

- Native desktop application for Linux.
- Qt 6, C++20, and QML.
- Project explorer and editor workflow.
- Integrated terminal with explicit user-initiated commands.
- Planned integrations: Git, .NET SDK, NuGet, LSP, and DAP.

## Build prerequisites

- CMake 3.21 or newer
- C++20 compiler
- Qt 6 with Qt Quick and Qt Quick Controls

## Build

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
```

## Principles

Vibe Studio is an independent project. It may learn from publicly observable IDE workflows, but does not copy proprietary source code, binaries, or assets from other products.

## License

License to be selected before the first public release.
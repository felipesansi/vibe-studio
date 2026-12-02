# Vibe Studio

Vibe Studio is an independent native Linux IDE foundation built with Qt 6, C++20 and QML. It targets .NET and general-purpose projects, including modest hardware.

## Implemented in the current workbench branch

- Native desktop shell and project explorer.
- Bounded workspace scan; skips common generated/dependency folders and symbolic links.
- Text-file open, save and Save As, with atomic writes through QSaveFile.
- Integrated command panel with a persistent working directory.
- Explicit command execution; opening a project never runs its scripts.
- Open and Save keyboard shortcuts.
- CMake install rule for the desktop launcher.

The terminal executes the command explicitly submitted by the user through /bin/bash -lc. Review commands before running. Opening a workspace does not execute build scripts, tasks, extensions or project files.

## Not implemented yet

Git UI, .NET template discovery, NuGet UI, LSP, DAP/debugger, multi-document tabs, settings persistence and a complete Debian package remain future milestones. The terminal can run installed tools such as git and dotnet, but that is not a native integration.

## Requirements and build

Requirements: CMake 3.21+, C++20 compiler, Qt 6.4+ development packages (Quick and Quick Controls 2), and a Linux desktop session.

On Linux Mint, install the toolchain and Qt packages available for your Mint/Ubuntu base:

    sudo apt update
    sudo apt install -y build-essential cmake ninja-build qt6-base-dev qt6-declarative-dev qt6-tools-dev

Then build and run:

    git clone https://github.com/felipesansi/vibe-studio.git
    cd vibe-studio
    chmod +x scripts/build-linux.sh
    ./scripts/build-linux.sh
    ./build/vibe-studio

If CMake cannot find Qt Quick Controls or QML runtime modules, install matching Qt 6 packages for your distribution. Avoid mixing Qt versions from unrelated repositories.

## Design principles

- Independent implementation; no proprietary source code, binaries or assets from other IDEs.
- No project execution on workspace open.
- No implicit builds, telemetry or network calls.
- Core editor operation does not require an AI service or remote account.
- Optional tooling is invoked only after a clear user action.

## License

A license must be selected before a public release.

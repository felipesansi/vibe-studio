# Vibe Studio

Vibe Studio is an independent native Linux IDE foundation built with Qt 6, C++20 and QML. It targets .NET and general-purpose projects, including modest hardware.

## Implemented in the workbench branch

- Native desktop shell and bounded project explorer.
- Skips common generated/dependency folders and symbolic links.
- Text-file open, save and Save As, using atomic writes through QSaveFile.
- Integrated command panel with persistent workspace directory and streamed output.
- Git status, .NET SDK discovery and .NET build quick actions (executed through the terminal).
- Explicit command execution; opening a project never runs its scripts.
- Open and Save keyboard shortcuts.
- CPack Debian package generation.

The terminal executes commands explicitly submitted by the user through /bin/bash -lc. Review commands before running. Opening a workspace does not execute build scripts, tasks, extensions or project files.

## Not implemented yet

Native Git staging/commit/diff UI, .NET template discovery, NuGet UI, LSP, DAP/debugger, multi-document tabs, settings persistence, file operations and clean-install validation remain future milestones. The Git and .NET toolbar actions currently call the installed command-line tools; they are not full native integrations.

## Requirements

- CMake 3.21+
- C++20 compiler
- Qt 6.5+ development packages: Quick, Quick Controls 2 and Widgets
- dpkg-dev for Debian package generation
- Linux desktop session

## Build on Linux Mint

Install the toolchain and Qt development packages available for your Mint/Ubuntu base:

    sudo apt update
    sudo apt install -y build-essential cmake ninja-build qt6-base-dev qt6-declarative-dev qt6-tools-dev

Build the application and create a Debian package:

    git clone https://github.com/felipesansi/vibe-studio.git
    cd vibe-studio
    chmod +x scripts/build-linux.sh
    ./scripts/build-linux.sh

Run the built application:

    ./build/vibe-studio

The generated .deb is placed in the build directory. CMake requires Qt 6.5 or newer; some Linux Mint releases ship an older Qt version in their default repositories. If your package manager offers Qt 6.4, the current code will not configure against it. Do not mix Qt versions from unrelated repositories.

## Design principles

- Independent implementation; no proprietary source code, binaries or assets from other IDEs.
- No project execution on workspace open.
- No implicit builds, telemetry or network calls.
- Core editor operation does not require an AI service or remote account.
- Optional tooling is invoked only after a clear user action.

## License

A license must be selected before a public release.

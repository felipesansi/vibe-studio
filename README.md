# Vibe Studio

Independent native Linux IDE/workbench built with Qt 6, C++20 and QML. The current development branch targets Linux Mint and general-purpose projects, with .NET tooling as the first integrated workflow.

## Current workbench capabilities

- Bounded project explorer with filename filtering; ignores common generated/dependency directories and symbolic links.
- Multi-document tabs with dirty markers.
- UTF-8 text editor, open/save/Save As, atomic writes and a 4 MiB file-size guard.
- Create, rename and delete file operations.
- Basic find in the active document.
- Integrated terminal with streamed stdout/stderr, cancellation and project working directory.
- Git status, diff, stage-all and commit actions backed by the installed Git CLI.
- Integrated Vibe AI chat with an OpenAI-compatible endpoint, conversation history and optional read-only context from the active editor. Default configuration targets a local Ollama model.
- .NET 10/11 SDK and project workflows, ASP.NET Core templates, build/run/test and NuGet package management.
- CPack Debian packaging configuration and GitHub Actions Linux build workflow.

Opening a workspace only scans file metadata. It does not run project code. Commands are executed only after a user action and run with the current desktop user's permissions. Review terminal commands before execution.

## Vibe AI assistant

Open **Vibe AI** in the top toolbar to chat about code, ask for explanations, debugging help and refactoring suggestions. The assistant can include the active editor buffer as read-only context. It does not modify files or execute commands on its own.

The default local provider is Ollama at `http://localhost:11434/v1/chat/completions`, using `qwen2.5-coder:1.5b`. Install Ollama, download the model with `ollama pull qwen2.5-coder:1.5b`, and ensure the Ollama service is running. The endpoint and model can be changed in the chat panel. Remote OpenAI-compatible providers must use HTTPS; set `VIBE_AI_API_KEY` (or `OPENAI_API_KEY`) in the environment before launching Vibe Studio. API keys are not stored in the project or sent to Git.

## Important current limitations

This is an actively developed workbench, not yet a full Visual Studio replacement. The editor currently has no syntax highlighting, LSP client or DAP debugger. Git and .NET operations use command-line tools rather than full native interfaces. Workspace-wide search/replace, settings persistence, crash recovery, full LSP/DAP integration and clean-install validation remain outstanding. Vibe AI currently provides advisory chat; it does not apply code edits automatically. The Linux CI workflow has not yet been confirmed green, and local Linux Mint runtime testing is still required.

## Linux Mint and Zorin OS compatibility

Vibe Studio uses one Qt 6/C++20 codebase for Linux Mint and Zorin OS. At startup it reads `/etc/os-release` and displays the detected distribution in the status bar. The IDE does not depend on Cinnamon or GNOME-specific APIs for its core editor, file explorer, terminal, Git and .NET workflows. Both distributions use APT and can install the same architecture-specific Debian package when the required Qt runtime libraries are available.

The distribution label is identification, not a claim that every desktop configuration has been tested. Validate the package and Qt Quick runtime on each supported release. Commands launched from the integrated terminal run as the logged-in user; do not run the IDE with `sudo`.

## Build on Linux Mint or Zorin OS

Required: CMake 3.21+, C++20 compiler, Qt 6.4+ (Quick, Quick Controls 2 and Widgets), Ninja and dpkg-dev.

    sudo apt update
    sudo apt install -y build-essential cmake ninja-build qt6-base-dev qt6-declarative-dev qt6-tools-dev dpkg-dev qml6-module-qtquick qml6-module-qtquick-controls qml6-module-qtquick-layouts qml6-module-qtqml-workerscript qml6-module-qtquick-window qml6-module-qtquick-templates

    git clone -b feature/ide-workbench --single-branch https://github.com/felipesansi/vibe-studio.git
    cd vibe-studio
    chmod +x scripts/build-linux.sh
    ./scripts/build-linux.sh

Run:

    ./build/vibe-studio

The build script also attempts to create a Debian package. The CI workflow builds against the distribution's Qt packages so dpkg can calculate runtime dependencies. If your Linux Mint release does not provide Qt 6 development packages, a matching Qt 6 SDK must be installed separately.

## Documentation

- Architecture: docs/ARCHITECTURE.md
- Roadmap: docs/ROADMAP.md
- Linux Mint smoke tests: docs/TESTING.md
- CI toolchain: docs/CI.md
- Language tooling status: docs/TOOLING.md

## Independence and licensing

Vibe Studio is an independent implementation. It does not contain proprietary Visual Studio source code, binaries, branding or assets. A license must be selected before a public release.

## Implementation status

See [the complete implementation plan](docs/IMPLEMENTATION_PLAN.md) for delivery milestones, acceptance criteria, AI file-editing safeguards, .NET/NuGet work, language services, debugging, and Linux Mint/Zorin validation. The plan distinguishes existing code from features still requiring implementation and runtime tests.

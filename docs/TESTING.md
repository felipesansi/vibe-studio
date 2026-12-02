# Linux Mint smoke test

Run these checks after building the feature branch.

## 1. Build

    sudo apt update
    sudo apt install -y build-essential cmake ninja-build qt6-base-dev qt6-declarative-dev qt6-tools-dev dpkg-dev
    ./scripts/build-linux.sh

The build script should produce the application in build/ and a .deb package in build/.

## 2. Launch

    ./build/vibe-studio

Confirm that the window opens without a QWidget/QApplication error. Open a small source-code project and check that the explorer lists files while skipping .git, build, bin, obj and node_modules.

## 3. File operations

- Open a small text file from the explorer.
- Edit it and press Ctrl+S.
- Reopen it and confirm the saved contents.
- Use Save As and confirm that a new file is created.
- Do not test with large binary files; this editor is text-only.

## 4. Terminal and tool discovery

- Run: pwd
- Run: git status --short --branch in a Git project.
- Click .NET SDK and confirm installed SDKs are displayed.
- If a .NET project is open, click Build .NET.
- Run a long command and use Parar to verify cancellation.

Commands execute as the current desktop user. Never launch the IDE with sudo.

## 5. Debian package

Install the generated package in a test environment:

    sudo apt install ./build/vibe-studio_0.2.0_amd64.deb

The exact package filename can vary by architecture. Verify that Vibe Studio appears in the Development menu and launches. Remove it after testing with apt remove vibe-studio.

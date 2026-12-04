# Linux Mint and Zorin OS smoke test

The feature branch must pass the GitHub Actions compile/package workflow and these manual checks before release.

## 1. Build

Run the same build steps on a supported Linux Mint release and on Zorin OS. The project uses the same source and DEB packaging configuration for both.

    sudo apt update
    sudo apt install -y build-essential cmake ninja-build qt6-base-dev qt6-declarative-dev qt6-tools-dev dpkg-dev libgl1-mesa-dev libopengl-dev libegl1-mesa-dev
    ./scripts/build-linux.sh

The build script should produce build/vibe-studio and a Debian package in build/.

## 2. Launch and workspace

    ./build/vibe-studio

Confirm that the window opens without QML import or platform-plugin errors. Open a small project. The explorer should omit .git, build, bin, obj, node_modules and symlinks. Use the filter box and refresh action.

## 3. Editor

- Open at least two UTF-8 source files and switch between tabs.
- Edit one file; verify its tab receives a dirty marker.
- Save with Ctrl+S and verify the marker clears.
- Use Ctrl+F to find text in the active document.
- Create a new file, rename a file and delete a disposable test file.
- Confirm that binary files and files larger than 4 MiB are rejected by the text editor.

## 4. Terminal and developer tools

- Run pwd and verify the working directory is the selected project.
- Run Git status, Diff and Stage all in a disposable Git repository.
- Test Commit only when you intentionally want to create a commit.
- Use .NET and Templates to inspect the installed SDK and templates.
- Create a throwaway console project in a test folder.
- Run dotnet build, dotnet test and dotnet run only on projects you trust.
- Add a NuGet package only to a disposable test project.
- Run a long command and use Parar to test cancellation.

Commands execute as the current desktop user. Never launch the IDE with sudo. The terminal is a real shell; review commands before running them.

## 5. Debian package

Install the generated package in a test environment:

    sudo apt install ./build/vibe-studio_0.2.0_amd64.deb

The exact filename can vary by version and architecture. Verify that Vibe Studio appears in the Development menu and launches. Remove it after testing with apt remove vibe-studio.

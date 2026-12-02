# Roadmap

Features are only marked complete when implemented and tested on a supported Linux installation.

## Workbench foundation
- [x] Qt 6 / C++20 / QML application shell.
- [x] Project folder selection and bounded file explorer.
- [x] Exclude common generated/dependency directories and skip symlinks.
- [x] Open, edit, save and Save As for text files.
- [x] Atomic file replacement through QSaveFile.
- [x] Integrated explicit-command terminal with working-directory support.
- [x] Toolbar shortcuts for Git status, .NET SDK discovery and dotnet build.
- [ ] Build and runtime validation on Linux Mint.
- [ ] Multi-document tabs, dirty-state tracking and unsaved-change prompts.
- [ ] File creation, rename, delete and context menus.
- [ ] Search across workspace and editor find/replace.

## Developer tooling
- [ ] Native Git status, diff, stage, commit and branch UI.
- [ ] Detect .NET SDKs and installed workloads.
- [ ] List and run dotnet templates through explicit user actions.
- [ ] NuGet package browser and project package operations.
- [ ] LSP client with diagnostics, completion, hover and go-to-definition.
- [ ] DAP integration, breakpoints and debug controls.
- [ ] Build/task profiles with confirmation and visible output.

## Productization
- [x] CPack Debian package configuration.
- [x] Linux CI build workflow.
- [ ] Validate CI and clean installation on Linux Mint.
- [ ] Settings, themes, keybindings and accessibility review.
- [ ] Icons, application metadata and translations.
- [ ] Performance and memory profiling on 8 GB systems.

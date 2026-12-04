# Roadmap

Status labels distinguish code added from functionality validated on a real Linux desktop. Nothing is considered production-ready until build, runtime and packaging tests pass.

## Workbench
- [x] Qt 6 / C++20 / QML desktop shell.
- [x] Bounded project explorer with hidden generated/dependency folders and symlink exclusion.
- [x] Explorer filename filtering.
- [x] Multi-document tabs and dirty markers.
- [x] Open, edit, save and Save As for UTF-8 text files (4 MiB safety limit).
- [x] Atomic file writes.
- [x] Create, rename and delete file actions with confirmation for deletion.
- [x] Basic current-file find.
- [x] Save all open documents.
- [x] Persistent last-workspace and editor font-size settings.
- [x] Original SVG application icon and desktop launcher metadata.
- [x] Integrated terminal with streamed output, cancellation and workspace directory.
- [ ] Syntax highlighting, code folding, minimap and advanced editor navigation.
- [ ] Full-text workspace search and replace.
- [ ] Unsaved prompts when closing the entire application and recovery after crashes.
- [ ] Folder creation, move, drag/drop and complete context menus.

## Developer tools
- [x] Git status, diff, stage-all and commit actions using the installed Git CLI.
- [x] .NET SDK/workload information, template listing and project creation actions.
- [x] dotnet build, run and test actions.
- [x] Add NuGet package action.
- [ ] Native Git branch, staging/unstaging, commit history and conflict resolution UI.
- [ ] NuGet package search, update and remove UI.
- [ ] LSP client: diagnostics, completion, hover, references and go-to-definition.
- [ ] DAP client: launch/attach, breakpoints, variables, watches and call stack.
- [ ] Task runner profiles, launch configurations and environment editor.
- [ ] Python, C/C++, JavaScript/TypeScript and web project workflows.

## Productization
- [x] CPack Debian package configuration.
- [x] GitHub Actions Linux build and package workflow configuration.
- [x] Headless application startup smoke-test mode (runtime CI check still being stabilized).
- [ ] Green CI compile/package run.
- [x] Startup detection of Linux Mint, Zorin OS and Ubuntu using `/etc/os-release`.
- [x] Display detected distribution in the application status bar.
- [ ] Runtime smoke test on Linux Mint and the target notebook.
- [ ] Runtime smoke test on Zorin OS and a clean installation.
- [ ] Verify package dependencies and desktop launcher on a clean install.
- [ ] Persistent settings, themes, keybindings and accessibility.
- [ ] App icon, translations, license and release metadata.
- [ ] Performance profiling and memory testing on 8 GB systems.

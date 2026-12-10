# Roadmap

## Foundation
- [x] Create the public repository and initial Qt/QML application skeleton.
- [x] Add native open/save dialogs and a basic text editor surface.
- [ ] Build and test on Linux Mint.
- [ ] Verify the recursive project file list and its exclusions for generated and dependency folders (implementation is present).
- [ ] Verify the asynchronous command panel and .NET build/test/run workflows (implementation is present).

## Developer tooling
- [ ] Detect installed .NET SDKs and list `dotnet` templates (implementation is present).
- [ ] Git status/diff/stage/commit/branch/pull/push workflows (implementation is present).
- [ ] NuGet search, list, and add workflows (implementation is present).
- [ ] LSP launch, diagnostics, document sync, completion, definition, and hover (implementation is present; external servers required).
- [ ] Basic .NET DAP launch, breakpoints, stack, local variables, and stepping (implementation is present; `netcoredbg` required).
- [ ] Add advanced refactoring and richer debugger watches/evaluation.

## Productization
- [ ] Settings, themes, configurable keybindings, and full session/document persistence (recent workspaces are persisted).
- [ ] Accessibility and keyboard navigation review.
- [ ] Debian package and clean-install validation.

Items are not considered complete until implemented and tested.

# Vibe Studio implementation plan

This plan is the delivery contract for turning Vibe Studio into a dependable Linux IDE.
A feature is complete only after automated checks pass and runtime behavior is verified
on a clean Linux Mint installation. Zorin OS receives a separate runtime verification.

## Product baseline
- Keep the desktop application native: C++20, Qt 6.4+, and QML.
- Treat .NET SDKs as external toolchains selected by the user; do not bundle SDKs in the IDE.
- Support Linux Mint and Zorin OS through distro detection plus capability checks.
- Keep local AI usable without a cloud account through an OpenAI-compatible local endpoint.

## 1. Vibe AI: safe coding workflow
- [x] OpenAI-compatible chat transport and cancellation.
- [x] Optional read-only context from the active editor.
- [ ] Persist conversations and provider/model settings.
- [ ] Add project-scoped context indexing with explicit file selection and size limits.
- [ ] Add structured edit proposals: operation, relative path, full replacement content, rationale.
- [ ] Reject malformed operations and paths outside the selected workspace.
- [ ] Show a unified diff before any write.
- [ ] Require explicit approval per file; provide Reject and Apply actions.
- [ ] Reject absolute paths, traversal segments, symlinks, and writes outside the workspace.
- [ ] Keep recoverable backups or use atomic writes; show results and allow Undo.
- [ ] Never execute model-generated shell commands automatically.
- [ ] Warn before sending project data to remote endpoints and redact likely secrets.

Acceptance: a model response alone can never modify a file or execute a process. Applying a
proposal changes only the approved workspace file, after the exact diff is shown.

## 2. Editor and workbench
- [x] Multi-tab UTF-8 editor, save/save-as, dirty markers, basic find.
- [ ] Add syntax highlighting and language-aware indentation.
- [ ] Add workspace-wide search/replace with build/dependency exclusions.
- [ ] Add safe folder creation, move, and rename operations.
- [ ] Prompt to save or discard all dirty documents on application exit.
- [ ] Add editor recovery after unexpected shutdown.

Acceptance: multi-file editing, saving, reopening, searching, and closing with unsaved changes
must behave consistently.

## 3. .NET and NuGet
- [x] Detect installed .NET SDKs and list templates.
- [x] Create supported .NET project templates.
- [x] Run build, test, and run commands.
- [ ] Select an installed SDK/framework and validate the requested target framework.
- [ ] Add NuGet search, package details, add/remove, outdated and vulnerable package views.
- [ ] Parse build/test output into navigable diagnostics.
- [ ] Generate ASP.NET Core API templates with Controllers or Minimal APIs, OpenAPI, DI, and
  optional persistence/authentication choices.

Acceptance: generated projects restore, build, start, and pass a smoke test with the selected
installed SDK. Do not claim a target framework is usable when its SDK is unavailable.

## 4. Language services and debugging
- [ ] Implement an LSP client for diagnostics, completion, hover, references, and navigation.
- [ ] Implement a DAP client for launch/attach, breakpoints, variables, and call stack.
- [ ] Keep language servers and debuggers optional and report missing tools clearly.

Acceptance: exercise at least one supported language server and debugger in CI or a repeatable
integration test before marking the UI supported.

## 5. Linux packaging and quality
- [x] Build and package through GitHub Actions.
- [x] Detect Mint, Zorin OS, and Ubuntu through /etc/os-release.
- [ ] Test install, launch, upgrade, and uninstall on clean Linux Mint.
- [ ] Repeat those checks on clean Zorin OS.
- [ ] Verify desktop entry, icons, Qt QML runtime dependencies, and package metadata.
- [ ] Add accessibility, keyboard navigation, translations, license, and release notes.
- [ ] Profile startup, memory, and responsiveness on the target 8 GB notebook.

Acceptance: publish a DEB only when build, package integrity, launch smoke test, and clean
installation checks pass. Hardware-dependent functions remain unverified until tested.

## Current known limitations
The current Vibe AI is advisory chat: it sends a prompt and optional active-file text to an
OpenAI-compatible endpoint and displays the answer. It does not yet implement structured file
patches, diff review, approval-based writes, or automatic command execution. The workbench also
remains short of a full language-aware editor and debugger.

The current pull request is based on feature/ide-workbench. It is not yet merged into main;
preserve that dependency until the workbench branch is integrated deliberately.
# Architecture

## Runtime

- main.cpp: Qt application bootstrap and QML context.
- FileService: native dialogs, guarded text-file reads and atomic saves.
- WorkspaceModel: bounded flat workspace listing exposed as a Qt item model.
- CommandService: one explicit user-submitted command at a time, with streamed stdout/stderr and a workspace working directory.
- qml/Main.qml: workbench layout, explorer, editor surface, terminal and status bar.

## Safety and filesystem behavior

Opening a workspace only scans metadata. It does not execute project code, build scripts, extensions or tasks. The explorer skips symbolic links and common generated/dependency folders, and caps entries and recursion depth. The terminal is an explicit shell surface; commands typed by the user execute with the current user's permissions. It must never be started with elevated privileges by default.

Text writes use QSaveFile so a failed write does not truncate the original file. Binary files are not yet supported by the editor.

## Planned service boundaries

Future components should remain separate:
- GitService: structured Git operations and diff/status models.
- DotnetService: SDK detection and template/workload discovery.
- LanguageClient: JSON-RPC/LSP transport and diagnostics.
- DebugSession: DAP lifecycle and breakpoint state.
- SettingsStore: versioned user/workspace settings.

Long-running tools must be asynchronous, cancellable and stream output. No network service or AI provider is required for core editor operation.

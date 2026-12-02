# Tooling integration status

## Available now

The workbench invokes locally installed tools through its terminal service:
- Git: status, diff, stage all and commit.
- .NET: SDK/workload information, template listing, project creation, build, run and test.
- NuGet: add a package to the project selected by the dotnet CLI.

These actions are explicit user-triggered commands. They run with the current user's permissions; they do not run automatically when a folder is opened.

## Language servers (planned)

The next language intelligence layer should use the Language Server Protocol (LSP) over stdio, with one managed process per workspace/language. Candidate servers include:
- C#: a Roslyn-based language server compatible with the installed .NET SDK.
- C/C++: clangd.
- Python: basedpyright or python-lsp-server.
- TypeScript/JavaScript: typescript-language-server.

The editor does not yet implement JSON-RPC/LSP. Installing a language server alone will not enable IntelliSense until the client, document synchronization, diagnostics and completion UI are implemented.

## Debug Adapter Protocol (planned)

The debugger requires a DAP transport/session manager, launch configuration model, breakpoints, stack frames, scopes, variables and event-driven UI. The current terminal can run dotnet run and dotnet test, but that is not an interactive debugger.

## Security

Never run the IDE as root. Do not automatically execute workspace tasks, build scripts or project hooks on folder open. Any future task runner must show the command and working directory before execution.

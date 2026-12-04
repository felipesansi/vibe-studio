# Tooling integration status

## Available now

The workbench invokes locally installed tools through its terminal service:
- Git: status, diff, stage all and commit.
- .NET 10 and .NET 11: SDK/workload information, template listing, project creation with an explicit target framework, build, run and test.
- ASP.NET Core: create Web API projects (Minimal API or Controllers), MVC, Razor Pages, Blazor and gRPC templates targeting net10.0 or net11.0.
- NuGet: add packages with optional version, remove packages, search NuGet, list installed packages and inspect outdated packages.

These actions are explicit user-triggered commands. They run with the current user's permissions; they do not run automatically when a folder is opened.

## Vibe AI coding assistant\n\nThe integrated Vibe AI chat uses Qt Network and the OpenAI-compatible Chat Completions format. It sends the conversation history and, when a file is open, the current editor buffer as read-only system context. It does not write files, apply patches or execute shell commands.\n\nDefault local configuration:\n- Endpoint: `http://localhost:11434/v1/chat/completions`\n- Model: `qwen2.5-coder:1.5b`\n- Runtime: Ollama\n\nInstall Ollama and run `ollama pull qwen2.5-coder:1.5b`. Make sure the Ollama service is running before sending a prompt. The endpoint and model are editable in the chat window. For remote providers, use HTTPS and set `VIBE_AI_API_KEY` or `OPENAI_API_KEY` in the environment before launching the IDE. Credentials are read from the process environment and are not persisted by Vibe Studio.\n\nThe current chat is advisory: generated code must be reviewed and copied/applied by the developer.\n\n## Language servers (planned)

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

## .NET 10 and .NET 11 project workflow

The project wizard lets the user select .NET 10 (net10.0) or .NET 11 (net11.0) and a template. Web API creation supports Controllers; leave the option unchecked for the template's default Minimal API style. The selected SDK must be installed locally and must include the selected target framework. The IDE does not silently install SDKs or change an existing project's TargetFramework.

The NuGet dialog runs package operations in the currently opened workspace directory:
- Add: `dotnet package add <ID> [--version <version>]`
- Remove: `dotnet package remove <ID>`
- Search: `dotnet package search <term> --take 20` (SDK 10 or newer)
- List: `dotnet package list`
- Outdated: `dotnet package list --outdated`
- Update all: `dotnet package update`
- Update packages with known vulnerabilities: `dotnet package update --vulnerable` (SDK 10 or newer).

For a workspace containing multiple project files, open the specific project directory before package operations to avoid ambiguous CLI targeting. Review package versions and transitive dependencies before accepting changes.

# Architecture

The first milestone is deliberately small:

- `src/main.cpp`: Qt application bootstrap and QML engine.
- `src/FileService.*`: native file and folder dialogs plus text-file I/O.
- `qml/Main.qml`: initial editor shell.
- `CMakeLists.txt`: Qt 6 / CMake build definition.

The next architectural step is to separate workspace discovery, project tree state, editor documents, and terminal sessions into independent services. Filesystem traversal must exclude generated and dependency directories by default and must never execute project content automatically.

External commands will only run after an explicit user action. Future Git, .NET, NuGet, LSP, and DAP integrations will be isolated behind service interfaces.
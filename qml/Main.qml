import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    visible: true
    width: 1440
    height: 900
    minimumWidth: 940
    minimumHeight: 640
    title: "Vibe Studio" + (activeIndex >= 0 ? " — " + documents.get(activeIndex).path.split("/").pop() + (documents.get(activeIndex).dirty ? " •" : "") : "")
    color: "#171a21"
    property string projectPath: ""
    property string selectedPath: ""
    property int activeIndex: -1
    property bool syncingEditor: false
    property bool terminalVisible: true

    ListModel { id: documents }

    function shellQuote(value) { return "'" + value.replace(/'/g, "'\\''") + "'" }
    function activateDocument(index) {
        if (index < 0 || index >= documents.count) return
        activeIndex = index
        syncingEditor = true
        editor.text = documents.get(index).content
        editor.cursorPosition = 0
        syncingEditor = false
    }
    function openResult(result) {
        if (!result || result.length === 0) { statusText.text = "Não foi possível abrir o arquivo (texto até 4 MB)."; return }
        const splitAt = result.indexOf("\u0000")
        if (splitAt < 0) return
        const path = result.slice(0, splitAt)
        const content = result.slice(splitAt + 1)
        for (let i = 0; i < documents.count; i++) {
            if (documents.get(i).path === path) { activateDocument(i); return }
        }
        documents.append({ path: path, content: content, dirty: false })
        activateDocument(documents.count - 1)
        statusText.text = "Arquivo aberto: " + path
    }
    function openFile(path) { openResult(fileService.openPath(path)) }
    function saveCurrentFile() {
        if (activeIndex < 0) { saveAs(); return }
        const doc = documents.get(activeIndex)
        if (!fileService.saveTextFile(doc.path, doc.content)) {
            statusText.text = "Falha ao salvar: " + doc.path
            return
        }
        documents.setProperty(activeIndex, "dirty", false)
        statusText.text = "Salvo: " + doc.path
    }
    function saveAll() {
        let saved = 0
        for (let i = 0; i < documents.count; i++) {
            const doc = documents.get(i)
            if (doc.dirty && fileService.saveTextFile(doc.path, doc.content)) {
                documents.setProperty(i, "dirty", false)
                saved++
            }
        }
        statusText.text = saved + " arquivo(s) salvo(s)."
    }
    function saveAs() {
        if (activeIndex < 0) return
        const path = fileService.chooseSaveFile(documents.get(activeIndex).path)
        if (path.length && fileService.saveTextFile(path, editor.text)) {
            documents.setProperty(activeIndex, "path", path)
            documents.setProperty(activeIndex, "content", editor.text)
            documents.setProperty(activeIndex, "dirty", false)
            statusText.text = "Salvo como: " + path
        }
    }
    function closeActiveDocument() {
        if (activeIndex < 0) return
        if (documents.get(activeIndex).dirty) { unsavedDialog.open(); return }
        removeActiveDocument()
    }
    function removeActiveDocument() {
        if (activeIndex < 0) return
        documents.remove(activeIndex)
        if (documents.count === 0) {
            activeIndex = -1
            syncingEditor = true
            editor.clear()
            syncingEditor = false
        } else activateDocument(Math.min(activeIndex, documents.count - 1))
    }
    function runGit(command) {
        if (projectPath.length && !commandService.running)
            commandService.runCommand("git -C " + shellQuote(projectPath) + " " + command)
    }
    function appendTerminal(text) {
        terminalOutput.text += text
        terminalOutput.cursorPosition = terminalOutput.length
    }
    function sendAssistantMessage() {
        const prompt = assistantPrompt.text.trim()
        if (!prompt.length || assistantService.busy) return
        chatMessages.append({ role: "user", content: prompt })
        assistantPrompt.clear()
        const history = []
        for (let i = 0; i < chatMessages.count; i++)
            history.push({ role: chatMessages.get(i).role, content: chatMessages.get(i).content })
        const context = activeIndex >= 0 ? editor.text : ""
        assistantService.sendMessage(aiEndpoint.text, aiModel.text, history, context)
    }

    Shortcut { sequence: StandardKey.Save; onActivated: saveCurrentFile() }
    Shortcut { sequence: "Ctrl+Shift+Alt+S"; onActivated: saveAll() }
    Shortcut { sequence: StandardKey.Open; onActivated: openResult(fileService.openTextFile()) }
    Shortcut { sequence: StandardKey.Find; onActivated: { findField.forceActiveFocus(); findField.selectAll() } }
    Shortcut { sequence: "Ctrl+W"; onActivated: closeActiveDocument() }
    Shortcut { sequence: "Ctrl+Shift+S"; onActivated: saveAs() }

    header: ToolBar {
        background: Rectangle { color: "#202630" }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 4
            Label { text: "VIBE"; color: "#e7edf7"; font.pixelSize: 17; font.bold: true }
            Label { text: "STUDIO"; color: "#70b7ff"; font.pixelSize: 17; font.bold: true }
            ToolButton {
                text: "Projeto"
                onClicked: {
                    const path = fileService.chooseFolder()
                    if (path.length) {
                        projectPath = path
                        workspaceModel.setRootPath(path)
                        commandService.setWorkingDirectory(path)
                        settingsService.setLastWorkspace(path)
                        statusText.text = "Projeto: " + path
                    }
                }
            }
            ToolButton { text: "Abrir"; onClicked: openResult(fileService.openTextFile()) }
            ToolButton { text: "Salvar"; enabled: activeIndex >= 0; onClicked: saveCurrentFile() }
            ToolButton { text: "Salvar tudo"; enabled: documents.count > 0; onClicked: saveAll() }
            ToolButton { text: "A−"; onClicked: settingsService.setEditorFontSize(settingsService.editorFontSize - 1) }
            ToolButton { text: "A+"; onClicked: settingsService.setEditorFontSize(settingsService.editorFontSize + 1) }
            ToolButton { text: "Fechar aba"; enabled: activeIndex >= 0; onClicked: closeActiveDocument() }
            ToolButton { text: "Novo arquivo"; enabled: projectPath.length > 0; onClicked: newFileDialog.open() }
            ToolButton { text: "Renomear"; enabled: selectedPath.length > 0; onClicked: { renameField.text = selectedPath.split("/").pop(); renameDialog.open() } }
            ToolButton { text: "Excluir"; enabled: selectedPath.length > 0; onClicked: deleteDialog.open() }
            Item { Layout.fillWidth: true }
            ToolButton { text: "Vibe AI"; onClicked: assistantDialog.open() }
            ToolButton { text: "Terminal"; onClicked: terminalVisible = !terminalVisible }
        }
    }

    SplitView {
        anchors.fill: parent
        orientation: Qt.Horizontal
        Rectangle {
            SplitView.preferredWidth: 285
            SplitView.minimumWidth: 205
            SplitView.maximumWidth: 430
            color: "#1d222b"
            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                Label { text: "EXPLORADOR"; color: "#aab7c8"; font.bold: true; font.pixelSize: 11; Layout.fillWidth: true; padding: 13 }
                Label { text: projectPath.length ? projectPath.split("/").pop() : "Nenhum projeto aberto"; color: "#e4eaf3"; elide: Text.ElideMiddle; Layout.fillWidth: true; leftPadding: 13; rightPadding: 8; bottomPadding: 9 }
                TextField {
                    id: explorerSearch
                    Layout.fillWidth: true
                    Layout.margins: 8
                    placeholderText: "Filtrar arquivos e pastas…"
                    onTextChanged: workspaceModel.filter = text
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: "#303744" }
                ListView {
                    id: fileList
                    Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                    model: workspaceModel
                    delegate: ItemDelegate {
                        width: ListView.view.width; height: 29; leftPadding: 9 + depth * 12
                        highlighted: selectedPath === path
                        contentItem: RowLayout {
                            spacing: 6
                            Label { text: isDirectory ? "▸" : "·"; color: isDirectory ? "#e5b567" : "#8393a8" }
                            Label { text: name; color: isDirectory ? "#e7c98c" : "#c8d2e0"; elide: Text.ElideMiddle; Layout.fillWidth: true }
                        }
                        background: Rectangle { color: parent.highlighted ? "#34445a" : (parent.hovered ? "#2b3442" : "transparent") }
                        onClicked: {
                            selectedPath = path
                            if (!isDirectory) openFile(path)
                        }
                    }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: "#303744" }
                RowLayout {
                    Layout.fillWidth: true
                    ToolButton { text: "Atualizar"; onClicked: workspaceModel.refresh() }
                    Label { text: "Até 4.000 itens"; color: "#78869a"; font.pixelSize: 10 }
                }
            }
        }

        SplitView {
            orientation: Qt.Vertical
            SplitView.fillWidth: true
            SplitView.fillHeight: true
            Rectangle {
                SplitView.fillWidth: true; SplitView.fillHeight: true; color: "#171a21"
                ColumnLayout {
                    anchors.fill: parent; spacing: 0
                    TabBar {
                        id: tabBar
                        Layout.fillWidth: true
                        currentIndex: activeIndex
                        background: Rectangle { color: "#202630" }
                        Repeater {
                            model: documents
                            TabButton {
                                text: (dirty ? "● " : "") + path.split("/").pop()
                                width: Math.max(110, implicitWidth)
                                onClicked: activateDocument(index)
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        TextField {
                            id: findField
                            Layout.fillWidth: true
                            placeholderText: "Localizar no arquivo (Ctrl+F)"
                            visible: findMode.checked
                            onAccepted: {
                                const at = editor.text.indexOf(text, editor.cursorPosition)
                                if (at >= 0) { editor.select(at, at + text.length); editor.forceActiveFocus() }
                                else statusText.text = "Texto não encontrado."
                            }
                        }
                        CheckBox { id: findMode; text: "Buscar"; checked: false; onToggled: if (checked) findField.forceActiveFocus() }
                        Label { text: activeIndex >= 0 ? documents.get(activeIndex).path : "Bem-vindo ao Vibe Studio"; color: "#9aaac0"; elide: Text.ElideMiddle; Layout.fillWidth: true }
                    }
                    TextArea {
                        id: editor
                        Layout.fillWidth: true; Layout.fillHeight: true
                        color: "#dce5f2"; selectionColor: "#315b89"; selectedTextColor: "white"
                        font.family: "monospace"; font.pixelSize: settingsService.editorFontSize
                        wrapMode: TextEdit.NoWrap; selectByMouse: true; tabStopDistance: 32
                        leftPadding: 16; topPadding: 14
                        placeholderText: "Abra uma pasta ou arquivo para começar.\nCtrl+O abrir · Ctrl+S salvar · Ctrl+F localizar · Ctrl+W fechar aba"
                        background: Rectangle { color: "#171a21" }
                        onTextChanged: {
                            if (!syncingEditor && activeIndex >= 0) {
                                documents.setProperty(activeIndex, "content", text)
                                documents.setProperty(activeIndex, "dirty", true)
                            }
                        }
                    }
                }
            }
            Rectangle {
                SplitView.preferredHeight: terminalVisible ? 230 : 0
                SplitView.minimumHeight: terminalVisible ? 110 : 0
                SplitView.maximumHeight: 440
                visible: terminalVisible
                color: "#11151c"
                ColumnLayout {
                    anchors.fill: parent; spacing: 0
                    RowLayout {
                        Layout.fillWidth: true; height: 34
                        Label { text: "TERMINAL / SAÍDA"; color: "#aebbd0"; font.bold: true; font.pixelSize: 11; leftPadding: 12 }
                        Item { Layout.fillWidth: true }
                        ToolButton { text: "Git status"; enabled: projectPath.length > 0 && !commandService.running; onClicked: runGit("status --short --branch") }
                        ToolButton { text: "Diff"; enabled: projectPath.length > 0 && !commandService.running; onClicked: runGit("diff --") }
                        ToolButton { text: "Stage all"; enabled: projectPath.length > 0 && !commandService.running; onClicked: runGit("add -A") }
                        ToolButton { text: "Commit"; enabled: projectPath.length > 0 && !commandService.running; onClicked: commitDialog.open() }
                        ToolButton { text: ".NET"; enabled: !commandService.running; onClicked: commandService.runCommand("dotnet --info && dotnet workload list") }
                        ToolButton { text: "Novo projeto"; enabled: projectPath.length > 0 && !commandService.running; onClicked: templateDialog.open() }
                        ToolButton { text: "Run"; enabled: projectPath.length > 0 && !commandService.running; onClicked: commandService.runCommand("cd " + shellQuote(projectPath) + " && dotnet run") }
                        ToolButton { text: "Test"; enabled: projectPath.length > 0 && !commandService.running; onClicked: commandService.runCommand("cd " + shellQuote(projectPath) + " && dotnet test") }
                        ToolButton { text: "Templates"; enabled: !commandService.running; onClicked: commandService.runCommand("dotnet new list") }
                        ToolButton { text: "NuGet"; enabled: !commandService.running && projectPath.length > 0; onClicked: nugetDialog.open() }
                        ToolButton { text: commandService.running ? "Parar" : "Limpar"; onClicked: { if (commandService.running) commandService.stop(); else terminalOutput.clear() } }
                    }
                    ScrollView {
                        Layout.fillWidth: true; Layout.fillHeight: true
                        TextArea {
                            id: terminalOutput; readOnly: true; selectByMouse: true
                            color: "#c7d4e5"; font.family: "monospace"; font.pixelSize: 12
                            wrapMode: TextEdit.Wrap
                            background: Rectangle { color: "#11151c" }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        TextField {
                            id: commandInput; Layout.fillWidth: true; enabled: !commandService.running
                            placeholderText: "Comando explícito — executado como usuário atual…"
                            color: "#e1e8f2"; background: Rectangle { color: "#202630"; radius: 4 }
                            onAccepted: { commandService.runCommand(text); text = "" }
                        }
                        Button { text: "Executar"; enabled: !commandService.running && commandInput.text.trim().length > 0; onClicked: { commandService.runCommand(commandInput.text); commandInput.text = "" } }
                    }
                }
            }
        }
    }

    Dialog {
        id: unsavedDialog
        title: "Alterações não salvas"
        modal: true
        standardButtons: Dialog.NoButton
        contentItem: ColumnLayout {
            spacing: 14
            Label { text: "Salvar as alterações antes de fechar esta aba?" }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                Button {
                    text: "Salvar"
                    onClicked: {
                        if (activeIndex >= 0) {
                            const doc = documents.get(activeIndex)
                            if (fileService.saveTextFile(doc.path, doc.content)) {
                                documents.setProperty(activeIndex, "dirty", false)
                                unsavedDialog.close()
                                removeActiveDocument()
                            } else statusText.text = "Falha ao salvar o arquivo."
                        }
                    }
                }
                Button { text: "Descartar"; onClicked: { unsavedDialog.close(); removeActiveDocument() } }
                Button { text: "Cancelar"; onClicked: unsavedDialog.close() }
            }
        }
    }
    Dialog {
        id: newFileDialog
        title: "Criar arquivo"
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        contentItem: TextField { id: newFileName; placeholderText: "Ex.: src/main.cpp"; width: 360 }
        onAccepted: {
            const path = projectPath + "/" + newFileName.text
            if (/^[A-Za-z0-9_.-]+$/.test(newFileName.text) && newFileName.text !== "." && newFileName.text !== ".." && fileService.createTextFile(path)) {
                workspaceModel.refresh(); openFile(path); selectedPath = path
            } else statusText.text = "Não foi possível criar o arquivo."
            newFileName.clear()
        }
    }
    Dialog {
        id: renameDialog
        title: "Renomear arquivo"
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        contentItem: TextField { id: renameField; width: 360 }
        onAccepted: {
            const parentPath = selectedPath.substring(0, selectedPath.lastIndexOf("/"))
            const newPath = parentPath + "/" + renameField.text
            if (/^[A-Za-z0-9_.-]+$/.test(renameField.text) && renameField.text !== "." && renameField.text !== ".." && fileService.renamePath(selectedPath, newPath)) {
                if (activeIndex >= 0 && documents.get(activeIndex).path === selectedPath) {
                    documents.setProperty(activeIndex, "path", newPath)
                }
                selectedPath = newPath; workspaceModel.refresh()
            } else statusText.text = "Não foi possível renomear."
        }
    }
    Dialog {
        id: deleteDialog
        title: "Excluir arquivo"
        modal: true
        standardButtons: Dialog.Yes | Dialog.No
        Label { text: "Excluir permanentemente " + selectedPath + "? Pastas não são excluídas por esta ação." }
        onAccepted: {
            if (fileService.deleteFile(selectedPath)) {
                for (let i = documents.count - 1; i >= 0; i--)
                    if (documents.get(i).path === selectedPath) { activeIndex = i; removeActiveDocument() }
                selectedPath = ""; workspaceModel.refresh()
            } else statusText.text = "Não foi possível excluir. Selecione um arquivo."
        }
    }
    Dialog {
        id: commitDialog
        title: "Criar commit Git"
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        contentItem: TextField { id: commitMessage; width: 400; placeholderText: "Mensagem do commit" }
        onAccepted: {
            if (commitMessage.text.trim().length)
                runGit("commit -m " + shellQuote(commitMessage.text.trim()))
            commitMessage.clear()
        }
    }
    Dialog {
        id: templateDialog
        title: "Criar projeto .NET 10 / .NET 11"
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        contentItem: ColumnLayout {
            width: 410
            Label { text: "Tipo de projeto"; color: "#aebbd0" }
            ComboBox {
                id: templateName
                Layout.fillWidth: true
                model: [
                    { text: "Web API (ASP.NET Core)", value: "webapi" },
                    { text: "MVC (ASP.NET Core)", value: "mvc" },
                    { text: "Aplicação Web (Razor Pages)", value: "webapp" },
                    { text: "Blazor", value: "blazor" },
                    { text: "gRPC", value: "grpc" },
                    { text: "Console", value: "console" },
                    { text: "Biblioteca", value: "classlib" },
                    { text: "Worker Service", value: "worker" }
                ]
                textRole: "text"
                valueRole: "value"
            }
            Label { text: "Framework de destino"; color: "#aebbd0" }
            ComboBox {
                id: targetFramework
                Layout.fillWidth: true
                model: [".NET 11 (net11.0)", ".NET 10 (net10.0)"]
                currentIndex: 0
            }
            TextField { id: projectName; Layout.fillWidth: true; text: "NovaApi"; placeholderText: "Nome do projeto" }
            CheckBox { id: useControllers; text: "Usar controllers na Web API"; checked: true }
            Label {
                text: "A criação usa o SDK instalado e gera o TargetFramework selecionado."
                color: "#8e9caf"; wrapMode: Text.WordWrap; Layout.fillWidth: true
            }
        }
        onAccepted: {
            const template = templateName.currentValue
            const name = projectName.text.trim()
            const framework = targetFramework.currentIndex === 0 ? "net11.0" : "net10.0"
            if (/^[A-Za-z0-9_.-]+$/.test(name) && projectPath.length) {
                let command = "cd " + shellQuote(projectPath) + " && dotnet new " + shellQuote(template)
                    + " --name " + shellQuote(name) + " --framework " + framework
                if (template === "webapi" && useControllers.checked)
                    command += " --use-controllers"
                commandService.runCommand(command)
            } else statusText.text = "Nome inválido ou nenhum projeto aberto."
        }
    }
    Dialog {
        id: nugetDialog
        title: "Gerenciador NuGet"
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        contentItem: ColumnLayout {
            width: 410
            Label { text: "Operação"; color: "#aebbd0" }
            ComboBox {
                id: nugetAction
                Layout.fillWidth: true
                model: [
                    "Adicionar pacote",
                    "Remover pacote",
                    "Pesquisar no NuGet",
                    "Listar pacotes instalados",
                    "Ver pacotes desatualizados",
                    "Atualizar todos os pacotes",
                    "Atualizar pacotes vulneráveis"
                ]
            }
            TextField {
                id: nugetPackage
                Layout.fillWidth: true
                placeholderText: "ID do pacote ou termo de pesquisa"
            }
            TextField {
                id: nugetVersion
                Layout.fillWidth: true
                placeholderText: "Versão (opcional, somente para adicionar)"
                visible: nugetAction.currentIndex === 0
            }
            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: "#8e9caf"
                text: "As operações usam o projeto .NET localizado na pasta aberta. Pesquisar requer SDK .NET 10 ou 11."
            }
        }
        onAccepted: {
            const pkg = nugetPackage.text.trim()
            const version = nugetVersion.text.trim()
            let command = ""
            if (nugetAction.currentIndex === 0 && /^[A-Za-z0-9_.-]+$/.test(pkg)) {
                command = "dotnet package add " + shellQuote(pkg)
                if (version.length && /^[A-Za-z0-9_.+-]+$/.test(version))
                    command += " --version " + shellQuote(version)
            } else if (nugetAction.currentIndex === 1 && /^[A-Za-z0-9_.-]+$/.test(pkg)) {
                command = "dotnet package remove " + shellQuote(pkg)
            } else if (nugetAction.currentIndex === 2 && pkg.length) {
                command = "dotnet package search " + shellQuote(pkg) + " --take 20"
            } else if (nugetAction.currentIndex === 3) {
                command = "dotnet package list"
            } else if (nugetAction.currentIndex === 4) {
                command = "dotnet package list --outdated"
            } else if (nugetAction.currentIndex === 5) {
                command = "dotnet package update"
            } else if (nugetAction.currentIndex === 6) {
                command = "dotnet package update --vulnerable"
            }
            if (command.length && projectPath.length)
                commandService.runCommand("cd " + shellQuote(projectPath) + " && " + command)
            else
                statusText.text = "Informe um pacote válido e verifique a operação selecionada."
            nugetPackage.clear()
            nugetVersion.clear()
        }
    }

    Dialog {
        id: assistantDialog
        title: "Vibe AI — Assistente de programação"
        modal: false
        width: 720
        height: 760
        standardButtons: Dialog.NoButton
        contentItem: ColumnLayout {
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Label { text: "Endpoint"; color: "#aebbd0" }
                TextField {
                    id: aiEndpoint
                    Layout.fillWidth: true
                    text: "http://localhost:11434/v1/chat/completions"
                    selectByMouse: true
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Label { text: "Modelo"; color: "#aebbd0" }
                TextField {
                    id: aiModel
                    Layout.fillWidth: true
                    text: "qwen2.5-coder:1.5b"
                    selectByMouse: true
                }
                Button { text: "Limpar conversa"; onClicked: chatMessages.clear() }
            }
            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: "#8e9caf"
                text: "Padrão local: Ollama. O conteúdo do arquivo aberto pode ser enviado como contexto ao modelo."
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: "#303744" }
            ListView {
                id: chatList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 8
                model: ListModel { id: chatMessages }
                delegate: Rectangle {
                    width: chatList.width
                    height: messageText.implicitHeight + 18
                    radius: 6
                    color: role === "user" ? "#263b53" : "#202a36"
                    Text {
                        id: messageText
                        anchors.fill: parent
                        anchors.margins: 9
                        text: (role === "user" ? "Você" : "Vibe AI") + "\n" + content
                        color: "#e0e8f3"
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }
                }
                ScrollBar.vertical: ScrollBar {}
            }
            TextArea {
                id: assistantPrompt
                Layout.fillWidth: true
                Layout.preferredHeight: 92
                placeholderText: "Pergunte sobre código, peça uma refatoração ou explique um erro…"
                wrapMode: TextEdit.Wrap
                selectByMouse: true
                background: Rectangle { color: "#202630"; radius: 5 }
                color: "#e0e8f3"
            }
            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    color: assistantService.busy ? "#78c99a" : "#8e9caf"
                    text: assistantService.busy ? "Consultando o modelo…" : "O assistente não executa alterações sem sua ação."
                    wrapMode: Text.WordWrap
                }
                Button { text: "Cancelar"; enabled: assistantService.busy; onClicked: assistantService.cancel() }
                Button { text: "Enviar"; enabled: !assistantService.busy && assistantPrompt.text.trim().length > 0; onClicked: sendAssistantMessage() }
            }
        }
    }
    Connections {
        target: assistantService
        function onResponseReceived(text) { chatMessages.append({ role: "assistant", content: text }) }
        function onErrorOccurred(message) { chatMessages.append({ role: "assistant", content: "Erro: " + message }) }
    }

    footer: Rectangle {
        height: 27; color: "#202630"
        RowLayout {
            anchors.fill: parent
            Label { id: statusText; text: projectPath.length ? projectPath : "Pronto"; color: "#a9b8ca"; elide: Text.ElideMiddle; Layout.fillWidth: true; leftPadding: 10; font.pixelSize: 11 }
            Label { text: commandService.running ? "Processo em execução" : linuxDistributionLabel + " · Qt 6 · C++20"; color: commandService.running ? "#78c99a" : "#8090a5"; rightPadding: 10; font.pixelSize: 11 }
        }
    }
    Component.onCompleted: {
        if (settingsService.lastWorkspace.length) {
            projectPath = settingsService.lastWorkspace
            workspaceModel.setRootPath(projectPath)
            commandService.setWorkingDirectory(projectPath)
            statusText.text = "Projeto restaurado: " + projectPath
        }
    }
    Connections {
        target: commandService
        function onOutputReceived(text) { appendTerminal(text) }
        function onErrorReceived(text) { appendTerminal(text) }
    }
}

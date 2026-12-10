import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    visible: true
    width: 1440
    height: 900
    minimumWidth: 980
    minimumHeight: 680
    title: (isDirty ? "● " : "") + (currentFile.length ? "Vibe Studio — " + currentFile : "Vibe Studio")
    color: "#17171c"

    property string currentFile: ""
    property string savedContent: ""
    property int activeDocumentIndex: -1
    property bool loadingDocument: false
    property bool isDirty: activeDocumentIndex >= 0 && editor.text !== savedContent
    property var completionItems: []
    property var recentProjectPaths: []
    property var nugetSearchResults: []
    property string hoverContents: ""

    ListModel { id: documentsModel }
    property string projectDirectory: ""
    property string statusMessage: "Tudo pronto para começar"
    property bool showEditor: false
    property string updateResult: ""
    property color accent: "#9b7bea"
    property color panel: "#202027"
    property color panelRaised: "#262630"
    property color borderColor: "#383844"
    property color muted: "#aaa8b5"

    function openFile() {
        const result = fileService.openTextFile()
        const splitAt = result.indexOf("\u0000")
        if (splitAt >= 0) openDocument(result.slice(0, splitAt), result.slice(splitAt + 1))
    }

    function openDocument(path, contents) {
        let index = -1
        for (let i = 0; i < documentsModel.count; ++i)
            if (documentsModel.get(i).path === path) { index = i; break }
        if (index < 0) {
            documentsModel.append({ path: path, content: contents, saved: contents })
            index = documentsModel.count - 1
        }
        activateDocument(index)
    }

    function activateDocument(index) {
        if (index < 0 || index >= documentsModel.count) return
        activeDocumentIndex = index
        currentFile = documentsModel.get(index).path
        savedContent = documentsModel.get(index).saved
        loadingDocument = true
        editor.text = documentsModel.get(index).content
        loadingDocument = false
        fileService.setSyntax(editor.textDocument, currentFile)
        lspClient.openFile(workspaceForCurrentFile(), currentFile, editor.text)
        documentTabs.currentIndex = index
        showEditor = true
        statusMessage = "Arquivo ativo: " + currentFile
    }

    function closeActiveDocument(discardChanges) {
        if (activeDocumentIndex < 0) return
        if (isDirty && !discardChanges) { closeDocumentDialog.open(); return }
        const removed = activeDocumentIndex
        documentsModel.remove(removed)
        if (documentsModel.count) activateDocument(Math.min(removed, documentsModel.count - 1))
        else {
            activeDocumentIndex = -1
            currentFile = ""
            savedContent = ""
            loadingDocument = true
            editor.text = ""
            loadingDocument = false
            lspClient.stop()
        }
    }

    function saveCurrentFile() {
        if (!currentFile.length) { saveFileAs(); return }
        if (fileService.saveTextFile(currentFile, editor.text)) {
            savedContent = editor.text
            if (activeDocumentIndex >= 0) documentsModel.setProperty(activeDocumentIndex, "saved", editor.text)
            statusMessage = "Arquivo salvo com sucesso"
        } else statusMessage = "Não foi possível salvar o arquivo"
    }

    function saveFileAs() {
        const path = fileService.saveTextFileAs(editor.text)
        if (path.length) {
            currentFile = path
            savedContent = editor.text
            if (activeDocumentIndex >= 0) {
                documentsModel.setProperty(activeDocumentIndex, "path", path)
                documentsModel.setProperty(activeDocumentIndex, "saved", editor.text)
            } else openDocument(path, editor.text)
            fileService.setSyntax(editor.textDocument, currentFile)
            lspClient.openFile(workspaceForCurrentFile(), currentFile, editor.text)
            showEditor = true
            statusMessage = "Arquivo salvo: " + path
        }
    }

    function workspaceForCurrentFile() {
        if (projectDirectory.length && currentFile.startsWith(projectDirectory + "/")) return projectDirectory
        const slash = currentFile.lastIndexOf("/")
        return slash > 0 ? currentFile.substring(0, slash) : projectDirectory
    }

    function openProject(path) {
        projectDirectory = path
        recentProjectPaths = fileService.recentProjects()
        showEditor = true
        statusMessage = "Projeto aberto: " + path
    }

    function findNext() {
        if (!searchText.text.length) return
        let at = editor.text.indexOf(searchText.text, editor.cursorPosition)
        if (at < 0) at = editor.text.indexOf(searchText.text, 0)
        if (at >= 0) { editor.select(at, at + searchText.text.length); editor.forceActiveFocus() }
        else statusMessage = "Texto não encontrado"
    }

    function openDefinition(path, line, character) {
        const result = fileService.openAbsoluteTextFile(path)
        const splitAt = result.indexOf("\u0000")
        if (splitAt < 0) { statusMessage = "A definição está fora de um arquivo de texto acessível"; return }
        openDocument(result.slice(0, splitAt), result.slice(splitAt + 1))
        const lines = editor.text.split("\n")
        let offset = 0
        for (let i = 0; i < Math.min(line, lines.length); ++i) offset += lines[i].length + 1
        editor.cursorPosition = Math.min(editor.text.length, offset + character)
        editor.forceActiveFocus()
    }

    component PrimaryButton: Button {
        id: control
        property color buttonColor: "#7656b8"
        contentItem: Text {
            text: control.text
            color: "#ffffff"
            font.pixelSize: 13
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
        background: Rectangle {
            radius: 7
            color: control.down ? Qt.darker(control.buttonColor, 1.18)
                                : control.hovered ? Qt.lighter(control.buttonColor, 1.12)
                                                  : control.buttonColor
            border.color: Qt.lighter(control.buttonColor, 1.18)
        }
    }

    component QuietButton: Button {
        id: control
        contentItem: Text {
            text: control.text
            color: "#ddd9e8"
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 7
            color: control.down ? "#393342" : control.hovered ? "#302d39" : "#292832"
            border.color: "#45414f"
        }
    }

    header: Rectangle {
        height: 58
        color: "#202027"
        border.color: "#34343e"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 14
            Image {
                source: "qrc:/assets/vibe-studio.svg"
                sourceSize.width: 32
                sourceSize.height: 32
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
            }
            ColumnLayout {
                spacing: 0
                Label { text: "VIBE STUDIO"; color: "#f5f1ff"; font.pixelSize: 14; font.bold: true }
                Label { text: "AMBIENTE DE DESENVOLVIMENTO"; color: "#8f8b9b"; font.pixelSize: 9; font.letterSpacing: 1.1 }
            }
            Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 26; color: "#41404b"; Layout.leftMargin: 8; Layout.rightMargin: 4 }
            ToolButton {
                text: "Início"
                onClicked: showEditor = false
                contentItem: Text { text: parent.text; color: "#ded9e9"; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter }
            }
            ToolButton {
                text: "Abrir arquivo"
                onClicked: openFile()
                contentItem: Text { text: parent.text; color: "#ded9e9"; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter }
            }
            ToolButton {
                text: "Salvar"
                enabled: currentFile.length > 0
                onClicked: saveCurrentFile()
                contentItem: Text { text: parent.text; color: parent.enabled ? "#ded9e9" : "#686672"; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter }
            }
            ToolButton { text: "Salvar como"; onClicked: saveFileAs(); contentItem: Text { text: parent.text; color: "#ded9e9"; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter } }
            ToolButton { text: "Localizar"; onClicked: findDialog.open(); contentItem: Text { text: parent.text; color: "#ded9e9"; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter } }
            Item { Layout.fillWidth: true }
            QuietButton {
                text: "Verificar atualizações"
                Layout.preferredHeight: 34
                onClicked: {
                    updateResult = "Consultando atualizações do Vibe Studio e do .NET…"
                    updateDialog.open()
                    fileService.checkForUpdates()
                }
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.preferredWidth: 246
            Layout.fillHeight: true
            color: "#1d1d24"
            border.color: "#30303a"
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 7
                Label {
                    text: "AMBIENTE"
                    color: "#777583"
                    font.pixelSize: 10
                    font.bold: true
                    font.letterSpacing: 1.4
                    Layout.leftMargin: 10
                    Layout.topMargin: 10
                    Layout.bottomMargin: 8
                }
                Repeater {
                    model: [
                        { label: "Página inicial", glyph: "⌂", page: "start" },
                        { label: "Abrir projeto ou pasta", glyph: "▣", page: "open" },
                        { label: "Clonar repositório Git", glyph: "⑂", page: "clone" }
                    ]
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        height: 42
                        radius: 7
                        color: (modelData.page === "start" && !showEditor) ? "#373044" : navMouse.containsMouse ? "#292832" : "transparent"
                        border.color: (modelData.page === "start" && !showEditor) ? "#59477a" : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 12
                            Label { text: modelData.glyph; color: "#bba1f4"; font.pixelSize: 18; Layout.preferredWidth: 20; horizontalAlignment: Text.AlignHCenter }
                            Label { text: modelData.label; color: "#e2deea"; font.pixelSize: 12; Layout.fillWidth: true }
                        }
                        MouseArea {
                            id: navMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                if (modelData.page === "start") showEditor = false
                                else if (modelData.page === "open") {
                                    projectDirectory = fileService.chooseFolder()
                                    if (projectDirectory.length) {
                                        fileService.rememberProject(projectDirectory)
                                        recentProjectPaths = fileService.recentProjects()
                                        statusMessage = "Pasta selecionada: " + projectDirectory
                                        showEditor = true
                                    }
                                } else {
                                    statusMessage = fileService.cloneRepository()
                                }
                            }
                        }
                    }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: "#34343e"; Layout.topMargin: 16; Layout.bottomMargin: 12 }
                Label {
                    text: "FERRAMENTAS"
                    color: "#777583"
                    font.pixelSize: 10
                    font.bold: true
                    font.letterSpacing: 1.4
                    Layout.leftMargin: 10
                    Layout.bottomMargin: 8
                }
                Label { text: "Desenvolvimento .NET"; color: "#c9c5d2"; font.pixelSize: 12; Layout.leftMargin: 12 }
                Label { text: "Git e controle de versão"; color: "#c9c5d2"; font.pixelSize: 12; Layout.leftMargin: 12 }
                Label { text: "Editor de código"; color: "#c9c5d2"; font.pixelSize: 12; Layout.leftMargin: 12 }
                Item { Layout.fillHeight: true }
                Rectangle { Layout.fillWidth: true; height: 1; color: "#34343e" }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 9
                    Rectangle { width: 8; height: 8; radius: 4; color: "#77c99b" }
                    Label { text: "Vibe Studio  •  0.4.0"; color: "#858291"; font.pixelSize: 10 }
                }
                Label { text: "Qt 6  /  C++  /  .NET"; color: "#666472"; font.pixelSize: 10; Layout.leftMargin: 17 }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: "#17171c"

            StackLayout {
                anchors.fill: parent
                currentIndex: showEditor ? 1 : 0

                Flickable {
                    clip: true
                    contentWidth: availableWidth
                    contentHeight: homeContent.implicitHeight + 72
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    ColumnLayout {
                        id: homeContent
                        width: parent.width - 108
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.leftMargin: 54
                        anchors.rightMargin: 54
                        anchors.topMargin: 42
                        anchors.bottomMargin: 34
                        spacing: 0

                        Label {
                            text: "BEM-VINDO AO VIBE STUDIO"
                            color: "#b99cf1"
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 1.8
                        }
                        Label {
                            text: "No que vamos trabalhar hoje?"
                            color: "#f3f0f8"
                            font.pixelSize: 30
                            font.weight: Font.DemiBold
                            Layout.topMargin: 12
                        }
                        Label {
                            text: "Crie uma solução .NET, abra um projeto existente ou clone um repositório para começar."
                            color: "#aaa7b4"
                            font.pixelSize: 13
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                            Layout.topMargin: 8
                            Layout.bottomMargin: 28
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 116
                            radius: 12
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#302742" }
                                GradientStop { position: 1.0; color: "#24222e" }
                            }
                            border.color: "#514166"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 24
                                anchors.rightMargin: 22
                                spacing: 18
                                Rectangle {
                                    Layout.preferredWidth: 54
                                    Layout.preferredHeight: 54
                                    radius: 12
                                    color: "#493965"
                                    Label { anchors.centerIn: parent; text: "＋"; color: "#d8c5ff"; font.pixelSize: 30 }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 5
                                    Label { text: "Comece um novo projeto"; color: "#f4effa"; font.pixelSize: 16; font.bold: true }
                                    Label { text: "Escolha um modelo .NET e crie a estrutura inicial da aplicação."; color: "#bbb4c9"; font.pixelSize: 12; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                }
                                PrimaryButton {
                                    text: "Criar projeto"
                                    Layout.preferredWidth: 132
                                    Layout.preferredHeight: 38
                                    onClicked: projectTypeMenu.open()
                                }
                            }
                        }

                        Label {
                            text: "AÇÕES RÁPIDAS"
                            color: "#9995a4"
                            font.pixelSize: 10
                            font.bold: true
                            font.letterSpacing: 1.5
                            Layout.topMargin: 30
                            Layout.bottomMargin: 12
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: width > 760 ? 2 : 1
                            columnSpacing: 14
                            rowSpacing: 14

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 154
                                radius: 10
                                color: "#22222a"
                                border.color: "#3b3945"
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 18
                                    spacing: 7
                                    RowLayout {
                                        Label { text: "⑂"; color: "#a9c8ff"; font.pixelSize: 22 }
                                        Label { text: "CONTROLE DE VERSÃO"; color: "#8d8a99"; font.pixelSize: 9; font.bold: true; font.letterSpacing: 1 }
                                    }
                                    Label { text: "Clonar repositório"; color: "#f0edf5"; font.pixelSize: 15; font.bold: true }
                                    Label { text: "Traga código do GitHub, GitLab ou de qualquer servidor Git. Aceita repositórios públicos e privados."; color: "#aaa7b4"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                    Item { Layout.fillHeight: true }
                                    QuietButton { text: "Clonar repositório"; Layout.preferredWidth: 150; Layout.preferredHeight: 32; onClicked: statusMessage = fileService.cloneRepository() }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 154
                                radius: 10
                                color: "#22222a"
                                border.color: "#3b3945"
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 18
                                    spacing: 7
                                    RowLayout {
                                        Label { text: "▣"; color: "#9ed6ba"; font.pixelSize: 22 }
                                        Label { text: "PROJETO LOCAL"; color: "#8d8a99"; font.pixelSize: 9; font.bold: true; font.letterSpacing: 1 }
                                    }
                                    Label { text: "Abrir projeto ou pasta"; color: "#f0edf5"; font.pixelSize: 15; font.bold: true }
                                    Label { text: "Abra uma pasta de solução ou projeto que já esteja no computador."; color: "#aaa7b4"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                    Item { Layout.fillHeight: true }
                                    QuietButton {
                                        text: "Selecionar pasta"
                                        Layout.preferredWidth: 140
                                        Layout.preferredHeight: 32
                                        onClicked: {
                                            projectDirectory = fileService.chooseFolder()
                                            if (projectDirectory.length) {
                                                fileService.rememberProject(projectDirectory)
                                                recentProjectPaths = fileService.recentProjects()
                                                statusMessage = "Pasta selecionada: " + projectDirectory
                                                showEditor = true
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 154
                                radius: 10
                                color: "#22222a"
                                border.color: "#3b3945"
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 18
                                    spacing: 7
                                    RowLayout {
                                        Label { text: "▤"; color: "#e8c58d"; font.pixelSize: 22 }
                                        Label { text: "EDIÇÃO"; color: "#8d8a99"; font.pixelSize: 9; font.bold: true; font.letterSpacing: 1 }
                                    }
                                    Label { text: "Abrir arquivo"; color: "#f0edf5"; font.pixelSize: 15; font.bold: true }
                                    Label { text: "Abra e edite arquivos de código ou texto no editor integrado."; color: "#aaa7b4"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                    Item { Layout.fillHeight: true }
                                    QuietButton { text: "Abrir arquivo"; Layout.preferredWidth: 120; Layout.preferredHeight: 32; onClicked: openFile() }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 154
                                radius: 10
                                color: "#22222a"
                                border.color: "#3b3945"
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 18
                                    spacing: 7
                                    RowLayout {
                                        Label { text: "◇"; color: "#d4b5fa"; font.pixelSize: 22 }
                                        Label { text: "PLATAFORMA .NET"; color: "#8d8a99"; font.pixelSize: 9; font.bold: true; font.letterSpacing: 1 }
                                    }
                                    Label { text: "Modelos de projeto"; color: "#f0edf5"; font.pixelSize: 15; font.bold: true }
                                    Label { text: "Console, ASP.NET Core Web API, MVC e biblioteca de classes."; color: "#aaa7b4"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                    Item { Layout.fillHeight: true }
                                    QuietButton { text: "Ver modelos"; Layout.preferredWidth: 120; Layout.preferredHeight: 32; onClicked: projectTypeMenu.open() }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 30
                            Label { text: "PROJETOS RECENTES"; color: "#9995a4"; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.5 }
                            Item { Layout.fillWidth: true }
                            Label { text: "Histórico local"; color: "#696775"; font.pixelSize: 10 }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: recentProjectPaths.length ? 210 : 62
                            Layout.topMargin: 12
                            radius: 8
                            color: "#202027"
                            border.color: "#34343e"
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                Label { visible: recentProjectPaths.length === 0; text: "Nenhum projeto recente. Os projetos abertos aparecerão aqui."; color: "#777482"; font.pixelSize: 10; Layout.leftMargin: 8; Layout.alignment: Qt.AlignVCenter }
                                ListView {
                                    visible: recentProjectPaths.length > 0
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    model: recentProjectPaths
                                    delegate: ItemDelegate {
                                        width: ListView.view.width
                                        height: 36
                                        contentItem: Text { text: modelData; color: "#d5d1dd"; font.pixelSize: 11; elide: Text.ElideMiddle; verticalAlignment: Text.AlignVCenter }
                                        onClicked: openProject(modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 26
                    spacing: 14
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: currentFile.length ? currentFile : projectDirectory; color: "#f3f0f7"; font.pixelSize: 17; font.bold: true; elide: Text.ElideMiddle; Layout.fillWidth: true }
                        QuietButton {
                            visible: projectDirectory.length > 0
                            text: "Build"
                            onClicked: { terminalPanel.visible = true; terminalOutput.text = "Executando dotnet build…"; fileService.buildDotnetProject(projectDirectory) }
                        }
                        QuietButton {
                            visible: projectDirectory.length > 0
                            text: "Git status"
                            onClicked: { terminalPanel.visible = true; terminalOutput.text = "Executando git status…"; fileService.gitStatus(projectDirectory) }
                        }
                        QuietButton { visible: projectDirectory.length > 0; text: "Diff"; onClicked: { terminalPanel.visible = true; terminalOutput.text = "Executando git diff…"; fileService.gitDiff(projectDirectory) } }
                        QuietButton { visible: projectDirectory.length > 0; text: "Test"; onClicked: { terminalPanel.visible = true; terminalOutput.text = "Executando dotnet test…"; fileService.testDotnetProject(projectDirectory) } }
                        QuietButton { visible: projectDirectory.length > 0; text: "Run"; onClicked: { terminalPanel.visible = true; terminalOutput.text = "Executando dotnet run…"; fileService.runDotnetProject(projectDirectory) } }
                        QuietButton { visible: projectDirectory.length > 0; text: "Debug"; onClicked: { const target = fileService.chooseDotnetDebugTarget(projectDirectory); if (target.length) { terminalPanel.visible = true; debugAdapter.startDotnet(projectDirectory, target) } } }
                        QuietButton { text: "Stop debug"; onClicked: debugAdapter.stop() }
                        QuietButton { text: "Voltar ao início"; onClicked: showEditor = false }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 12
                        Rectangle {
                            visible: projectDirectory.length > 0
                            Layout.preferredWidth: visible ? 230 : 0
                            Layout.fillHeight: true
                            color: "#1d1d24"
                            radius: 9
                            border.color: "#383844"
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                Label { text: "EXPLORER"; color: "#9995a4"; font.pixelSize: 10; font.bold: true; Layout.leftMargin: 5 }
                                ListView {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    model: projectDirectory.length ? fileService.listProjectFiles(projectDirectory) : []
                                    delegate: ItemDelegate {
                                        width: ListView.view.width
                                        height: 30
                                        text: modelData
                                        contentItem: Text { text: modelData; color: "#d5d1dd"; font.family: "monospace"; font.pixelSize: 10; elide: Text.ElideMiddle; verticalAlignment: Text.AlignVCenter }
                                        background: Rectangle { color: parent.hovered ? "#302d39" : "transparent"; radius: 4 }
                                        onClicked: {
                                            const result = fileService.openWorkspaceFile(projectDirectory, modelData)
                                            const splitAt = result.indexOf("\u0000")
                                            if (splitAt >= 0) openDocument(result.slice(0, splitAt), result.slice(splitAt + 1))
                                        }
                                    }
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                                }
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 10
                            RowLayout {
                                Layout.fillWidth: true
                                TabBar {
                                    id: documentTabs
                                    Layout.fillWidth: true
                                    visible: documentsModel.count > 0
                                    currentIndex: activeDocumentIndex
                                    onCurrentIndexChanged: if (currentIndex !== activeDocumentIndex) activateDocument(currentIndex)
                                    Repeater {
                                        model: documentsModel
                                        TabButton {
                                            text: model.path.split("/").pop() + (index === activeDocumentIndex && isDirty ? " •" : "")
                                            width: Math.max(100, Math.min(220, implicitWidth))
                                            onClicked: activateDocument(index)
                                        }
                                    }
                                }
                                ToolButton { visible: documentsModel.count > 0; text: "×"; onClicked: closeActiveDocument(false) }
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                color: "#141419"
                                radius: 9
                                border.color: "#383844"
                                ScrollView {
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    TextArea {
                                        id: editor
                                        color: "#e5e7eb"
                                        selectionColor: "#59466f"
                                        selectedTextColor: "white"
                                        font.family: "monospace"
                                        font.pixelSize: 13
                                        wrapMode: TextEdit.NoWrap
                                        placeholderText: "Abra um arquivo de código para começar a editar…"
                                        background: null
                                        padding: 12
                                            onTextChanged: {
                                                if (!loadingDocument && activeDocumentIndex >= 0) {
                                                    documentsModel.setProperty(activeDocumentIndex, "content", text)
                                                    lspClient.updateDocument(text)
                                                }
                                            }
                                    }
                                }
                            }
                            Rectangle {
                                id: terminalPanel
                                visible: false
                                Layout.fillWidth: true
                                Layout.preferredHeight: 250
                                color: "#141419"
                                radius: 9
                                border.color: "#383844"
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Label { text: "TERMINAL"; color: "#9995a4"; font.pixelSize: 10; font.bold: true }
                                        Item { Layout.fillWidth: true }
                                        ToolButton { text: "■"; onClicked: fileService.cancelCommand() }
                                        ToolButton { text: "×"; onClicked: terminalPanel.visible = false }
                                    }
                                    TextArea { id: terminalOutput; Layout.fillWidth: true; Layout.fillHeight: true; readOnly: true; color: "#c9c5d2"; font.family: "monospace"; font.pixelSize: 10; wrapMode: TextEdit.Wrap; background: null }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        TextField { id: terminalInput; Layout.fillWidth: true; placeholderText: "Comando (executado ao pressionar Enter)"; onAccepted: { terminalOutput.text = "Executando…"; fileService.runCommand(projectDirectory, text); text = "" } }
                                        QuietButton { text: "Executar"; onClicked: { terminalOutput.text = "Executando…"; fileService.runCommand(projectDirectory, terminalInput.text); terminalInput.text = "" } }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        TextField { id: commitMessage; Layout.fillWidth: true; placeholderText: "Mensagem do commit" }
                                        QuietButton { text: "Stage all"; onClicked: { terminalPanel.visible = true; fileService.gitStageAll(projectDirectory) } }
                                        QuietButton { text: "Commit"; onClicked: { terminalPanel.visible = true; fileService.gitCommit(projectDirectory, commitMessage.text) } }
                                        TextField { id: branchName; Layout.preferredWidth: 160; placeholderText: "Nova branch" }
                                        QuietButton { text: "Criar branch"; onClicked: { terminalPanel.visible = true; fileService.gitCreateBranch(projectDirectory, branchName.text) } }
                                        TextField { id: nugetPackage; Layout.preferredWidth: 150; placeholderText: "ID NuGet" }
                                        QuietButton { text: "Adicionar pacote"; onClicked: { terminalPanel.visible = true; fileService.addNugetPackage(projectDirectory, nugetPackage.text) } }
                                        QuietButton { text: "Pesquisar NuGet"; onClicked: { nugetDialog.open(); nugetQuery.forceActiveFocus() } }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        QuietButton { text: "Diff staged"; onClicked: fileService.gitStagedDiff(projectDirectory) }
                                        QuietButton { text: "Pull (fast-forward)"; onClicked: fileService.gitPull(projectDirectory) }
                                        QuietButton { text: "Push"; onClicked: fileService.gitPush(projectDirectory) }
                                        QuietButton { text: "Pacotes instalados"; onClicked: fileService.listNugetPackages(projectDirectory) }
                                        QuietButton { text: "SDKs .NET"; onClicked: fileService.showInstalledDotnetSdks(projectDirectory) }
                                        QuietButton { text: "Modelos .NET"; onClicked: fileService.listDotnetTemplates(projectDirectory) }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        TextField { id: breakpointLine; Layout.preferredWidth: 150; placeholderText: "Linha breakpoint"; validator: IntValidator { bottom: 1 } }
                                        QuietButton { text: "Breakpoint no arquivo atual"; enabled: currentFile.length > 0; onClicked: debugAdapter.setBreakpoint(currentFile, Number(breakpointLine.text)) }
                                        QuietButton { text: "Continue"; onClicked: debugAdapter.continueExecution() }
                                        QuietButton { text: "Pause"; onClicked: debugAdapter.pause() }
                                        QuietButton { text: "Step over"; onClicked: debugAdapter.stepOver() }
                                        QuietButton { text: "Step in"; onClicked: debugAdapter.stepInto() }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Dialog {
        id: closeDocumentDialog
        title: "Alterações não salvas"
        modal: true
        anchors.centerIn: parent
        standardButtons: Dialog.NoButton
        contentItem: ColumnLayout {
            spacing: 12
            Label { text: "Salvar alterações em " + currentFile + " antes de fechar?"; color: "#e5e1eb"; wrapMode: Text.WordWrap; Layout.fillWidth: true }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                QuietButton { text: "Cancelar"; onClicked: closeDocumentDialog.close() }
                QuietButton { text: "Descartar"; onClicked: { closeDocumentDialog.close(); closeActiveDocument(true) } }
                PrimaryButton { text: "Salvar e fechar"; onClicked: { saveCurrentFile(); if (!isDirty) { closeDocumentDialog.close(); closeActiveDocument(true) } } }
            }
        }
    }

    Dialog {
        id: findDialog
        title: "Localizar e substituir"
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width - 40, 520)
        standardButtons: Dialog.Close
        contentItem: ColumnLayout {
            spacing: 10
            TextField { id: searchText; Layout.fillWidth: true; placeholderText: "Texto a localizar"; onAccepted: findNext() }
            TextField { id: replaceText; Layout.fillWidth: true; placeholderText: "Substituir por" }
            RowLayout {
                Layout.fillWidth: true
                Item { Layout.fillWidth: true }
                QuietButton { text: "Próximo"; onClicked: findNext() }
                QuietButton {
                    text: "Substituir"
                    onClicked: {
                        if (!searchText.text.length) return
                        const start = editor.selectionStart
                        const end = editor.selectionEnd
                        if (start >= 0 && editor.selectedText === searchText.text) {
                            editor.remove(start, end)
                            editor.insert(start, replaceText.text)
                        }
                        findNext()
                    }
                }
                QuietButton {
                    text: "Substituir tudo"
                    onClicked: { if (searchText.text.length) editor.text = editor.text.split(searchText.text).join(replaceText.text) }
                }
            }
        }
    }

    Dialog {
        id: hoverDialog
        title: "Informações do símbolo"
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width - 50, 620)
        height: Math.min(window.height - 70, 420)
        standardButtons: Dialog.Ok
        contentItem: TextArea { text: hoverContents; readOnly: true; wrapMode: TextEdit.Wrap; color: "#e5e1eb"; background: null; padding: 12 }
    }

    Dialog {
        id: nugetDialog
        title: "Pesquisar pacotes NuGet"
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width - 48, 720)
        height: Math.min(window.height - 60, 560)
        standardButtons: Dialog.Close
        contentItem: ColumnLayout {
            spacing: 10
            RowLayout {
                Layout.fillWidth: true
                TextField { id: nugetQuery; Layout.fillWidth: true; placeholderText: "Nome, ID ou palavra-chave"; onAccepted: fileService.searchNugetPackages(text) }
                QuietButton { text: "Buscar"; onClicked: fileService.searchNugetPackages(nugetQuery.text) }
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: nugetSearchResults
                delegate: ItemDelegate {
                    width: ListView.view.width
                    height: 72
                    contentItem: ColumnLayout {
                        Label { text: modelData.id + "  •  " + modelData.version; color: "#eee9f6"; font.pixelSize: 12; font.bold: true }
                        Label { text: modelData.description || ""; color: "#aaa6b2"; font.pixelSize: 10; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; Layout.fillWidth: true }
                        Label { text: "Downloads: " + Number(modelData.downloads || 0).toLocaleString(); color: "#827d8d"; font.pixelSize: 9 }
                    }
                    onClicked: {
                        terminalPanel.visible = true
                        fileService.addNugetPackage(projectDirectory, modelData.id)
                        nugetDialog.close()
                    }
                }
            }
        }
    }

    Popup {
        id: completionPopup
        width: 430
        height: Math.min(300, Math.max(80, completionItems.length * 34))
        x: Math.max(8, (window.width - width) / 2)
        y: Math.max(70, (window.height - height) / 2)
        padding: 6
        background: Rectangle { color: "#24222e"; border.color: "#665189"; radius: 8 }
        contentItem: ListView {
            clip: true
            model: completionItems
            delegate: ItemDelegate {
                width: ListView.view.width
                height: 32
                contentItem: RowLayout {
                    Label { text: modelData.label || ""; color: "#ece7f4"; font.pixelSize: 12; Layout.fillWidth: true; elide: Text.ElideRight }
                    Label { text: modelData.detail || ""; color: "#9f99ad"; font.pixelSize: 10; elide: Text.ElideRight }
                }
                background: Rectangle { color: parent.highlighted || parent.hovered ? "#403652" : "transparent"; radius: 4 }
                onClicked: {
                    const insertion = modelData.insertText || modelData.label || ""
                    const before = editor.text.slice(0, editor.cursorPosition)
                    const match = before.match(/[A-Za-z0-9_$]*$/)
                    const start = editor.cursorPosition - (match ? match[0].length : 0)
                    editor.remove(start, editor.cursorPosition)
                    editor.insert(start, insertion)
                    completionPopup.close()
                    editor.forceActiveFocus()
                }
            }
        }
    }

    Dialog {
        id: updateDialog
        title: "Atualizações"
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width - 40, 560)
        standardButtons: Dialog.Ok
        contentItem: Label {
            text: updateResult
            textFormat: Text.RichText
            color: "#e5e1eb"
            wrapMode: Text.WordWrap
            padding: 18
            onLinkActivated: function(link) { Qt.openUrlExternally(link) }
        }
    }

    Connections {
        target: fileService
        function onCommandFinished(result, exitCode) {
            terminalPanel.visible = true
            terminalOutput.text = result + "\n[exit " + exitCode + "]"
            statusMessage = exitCode === 0 ? "Comando concluído" : "Comando finalizado com código " + exitCode
        }
        function onNugetSearchFinished(json) {
            try { nugetSearchResults = JSON.parse(json) }
            catch (error) { nugetSearchResults = [] }
        }
        function onUpdatesCheckFinished(result) {
            updateResult = result
            if (result.indexOf("há uma nova versão") >= 0 || result.indexOf("há uma atualização disponível") >= 0)
                updateDialog.open()
        }
    }

    Connections {
        target: lspClient
        function onServerStateChanged(message) { statusMessage = message }
        function onDiagnosticsChanged(json) {
            try {
                const diagnostics = JSON.parse(json)
                statusMessage = diagnostics.length ? diagnostics.length + " diagnostic(s) do servidor de linguagem" : "Nenhum diagnóstico"
                if (diagnostics.length) {
                    terminalPanel.visible = true
                    terminalOutput.text = diagnostics.map(function(d) { return "Linha " + (d.range.start.line + 1) + ": " + d.message }).join("\n")
                }
            } catch (error) { statusMessage = "Resposta inválida do servidor de linguagem" }
        }
        function onCompletionReady(json) {
            try { completionItems = JSON.parse(json); if (completionItems.length) completionPopup.open() }
            catch (error) { completionItems = [] }
        }
        function onDefinitionReady(path, line, character) { openDefinition(path, line, character) }
        function onHoverReady(contents) { hoverContents = contents; if (contents.length) hoverDialog.open() }
    }

    Connections {
        target: debugAdapter
        function onStateChanged(state) { statusMessage = state }
        function onOutputReceived(output) { terminalPanel.visible = true; terminalOutput.text += output }
        function onStackTraceReceived(json) {
            try {
                const frames = JSON.parse(json)
                terminalPanel.visible = true
                terminalOutput.text = frames.map(function(f) { return f.name + " — " + (f.source ? f.source.path : "") + ":" + f.line }).join("\n")
            } catch (error) { terminalOutput.text = "Não foi possível interpretar a pilha de chamadas." }
        }
        function onVariablesReceived(json) {
            try {
                const scopes = JSON.parse(json)
                const lines = []
                for (const scope of scopes) {
                    lines.push("\n" + scope.scope)
                    for (const value of scope.variables) lines.push("  " + value.name + ": " + value.value + (value.type ? "  (" + value.type + ")" : ""))
                }
                if (lines.length) terminalOutput.text += "\n" + lines.join("\n")
            } catch (error) { statusMessage = "Não foi possível ler variáveis do depurador" }
        }
    }

    Menu {
        id: projectTypeMenu
        title: "Escolha um modelo .NET"
        MenuItem { text: "Aplicativo de Console .NET"; onTriggered: statusMessage = fileService.createDotnetProject("console") }
        MenuItem { text: "API Web ASP.NET Core"; onTriggered: statusMessage = fileService.createDotnetProject("webapi") }
        MenuItem { text: "ASP.NET Core MVC"; onTriggered: statusMessage = fileService.createDotnetProject("mvc") }
        MenuItem { text: "Biblioteca de classes"; onTriggered: statusMessage = fileService.createDotnetProject("classlib") }
    }

    Shortcut { sequence: "Ctrl+S"; onActivated: saveCurrentFile() }
    Shortcut { sequence: "Ctrl+Shift+S"; onActivated: saveFileAs() }
    Shortcut { sequence: "Ctrl+O"; onActivated: openFile() }
    Shortcut { sequence: "Ctrl+W"; onActivated: closeActiveDocument(false) }
    Shortcut { sequence: "Ctrl+F"; onActivated: { findDialog.open(); searchText.forceActiveFocus() } }
    Shortcut { sequence: "Ctrl+Space"; onActivated: lspClient.requestCompletion(editor.cursorPosition, editor.text) }
    Shortcut { sequence: "F12"; onActivated: lspClient.requestDefinition(editor.cursorPosition, editor.text) }
    Shortcut { sequence: "Alt+F12"; onActivated: lspClient.requestHover(editor.cursorPosition, editor.text) }

    Component.onCompleted: { recentProjectPaths = fileService.recentProjects(); fileService.checkForUpdates() }

    footer: Rectangle {
        height: 28
        color: "#202027"
        border.color: "#34343e"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 8
            Rectangle { width: 7; height: 7; radius: 4; color: "#79c99c" }
            Label {
                text: statusMessage
                color: "#aaa6b2"
                font.pixelSize: 10
                elide: Text.ElideMiddle
                Layout.fillWidth: true
            }
            Label { text: "Linux  •  Qt 6"; color: "#777482"; font.pixelSize: 10 }
        }
    }
}

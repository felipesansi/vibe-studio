import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    visible: true
    width: 1440
    height: 900
    minimumWidth: 1000
    minimumHeight: 680
    title: currentFile.length ? "Vibe Studio — " + currentFile : "Vibe Studio"
    color: theme.background

    QtObject {
        id: theme
        readonly property color background: "#1e1e1e"
        readonly property color titleBar: "#181818"
        readonly property color sidebar: "#252526"
        readonly property color panel: "#181818"
        readonly property color border: "#333333"
        readonly property color foreground: "#cccccc"
        readonly property color muted: "#858585"
        readonly property color accent: "#007acc"
        readonly property color hover: "#2a2d2e"
        readonly property color active: "#37373d"
    }

    property string currentFile: ""
    property string projectDirectory: ""
    property string statusMessage: "Pronto"
    property bool showEditor: false
    property bool panelVisible: true
    property bool sidebarVisible: true
    property string activeActivity: "explorer"
    property string activePanel: "Problemas"
    property string updateResult: ""

    function openFile() {
        const result = fileService.openTextFile()
        const splitAt = result.indexOf("\u0000")
        if (splitAt >= 0) {
            currentFile = result.slice(0, splitAt)
            editor.text = result.slice(splitAt + 1)
            showEditor = true
            statusMessage = "Arquivo aberto: " + currentFile
        }
    }

    function saveFile() {
        if (!currentFile.length)
            return
        if (fileService.saveTextFile(currentFile, editor.text))
            statusMessage = "Arquivo salvo"
        else
            statusMessage = "Falha ao salvar o arquivo"
    }

    function openFolder() {
        const folder = fileService.chooseFolder()
        if (folder.length) {
            projectDirectory = folder
            statusMessage = "Pasta aberta: " + folder
            showEditor = true
            activeActivity = "explorer"
        }
    }

    function createProject(kind) {
        statusMessage = fileService.createDotnetProject(kind)
    }

    component FlatButton: ToolButton {
        id: control
        property bool selected: false
        contentItem: Text {
            text: control.text
            color: control.selected ? "#ffffff" : theme.foreground
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            color: control.down ? "#383838" : control.hovered ? theme.hover : "transparent"
            radius: 4
        }
    }

    header: Rectangle {
        height: 38
        color: theme.titleBar
        border.color: theme.border
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 10
            Image {
                source: "qrc:/assets/vibe-studio.svg"
                sourceSize.width: 22
                sourceSize.height: 22
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
            }
            Label { text: "Vibe Studio"; color: theme.foreground; font.pixelSize: 12 }
            FlatButton { text: "Arquivo"; onClicked: fileMenu.open() }
            FlatButton { text: "Editar"; onClicked: editMenu.open() }
            FlatButton { text: "Exibir"; onClicked: viewMenu.open() }
            FlatButton { text: "Executar"; onClicked: statusMessage = "Selecione um projeto para executar" }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: Math.min(420, window.width * 0.34)
                Layout.preferredHeight: 27
                radius: 5
                color: "#2d2d2d"
                border.color: "#454545"
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 8
                    Label { text: "⌕"; color: theme.muted; font.pixelSize: 17 }
                    Label {
                        text: "Pesquisar ou executar um comando"
                        color: theme.muted
                        font.pixelSize: 11
                        Layout.fillWidth: true
                    }
                    Label { text: "Ctrl+Shift+P"; color: "#777777"; font.pixelSize: 9 }
                }
                MouseArea { anchors.fill: parent; onClicked: commandPalette.open() }
            }
            FlatButton {
                text: "⌕"
                onClicked: {
                    updateResult = "Verificando atualizações..."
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
            Layout.preferredWidth: 48
            Layout.fillHeight: true
            color: theme.titleBar
            ColumnLayout {
                anchors.fill: parent
                spacing: 2
                Repeater {
                    model: [
                        { id: "explorer", glyph: "▤", tip: "Explorador" },
                        { id: "search", glyph: "⌕", tip: "Pesquisar" },
                        { id: "source", glyph: "⑂", tip: "Controle do código-fonte" },
                        { id: "run", glyph: "▷", tip: "Executar e depurar" },
                        { id: "extensions", glyph: "▦", tip: "Extensões" }
                    ]
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        height: 48
                        color: activeActivity === modelData.id ? "#252526" : activityMouse.containsMouse ? "#2a2d2e" : "transparent"
                        Rectangle {
                            width: 2
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            color: activeActivity === modelData.id ? "#ffffff" : "transparent"
                        }
                        Label {
                            anchors.centerIn: parent
                            text: modelData.glyph
                            color: activeActivity === modelData.id ? "#ffffff" : "#858585"
                            font.pixelSize: 23
                        }
                        MouseArea {
                            id: activityMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                activeActivity = modelData.id
                                sidebarVisible = true
                            }
                        }
                        ToolTip.visible: activityMouse.containsMouse
                        ToolTip.text: modelData.tip
                    }
                }
                Item { Layout.fillHeight: true }
                Rectangle {
                    Layout.fillWidth: true
                    height: 48
                    Label { anchors.centerIn: parent; text: "⚙"; color: "#858585"; font.pixelSize: 21 }
                    MouseArea { anchors.fill: parent; onClicked: statusMessage = "Configurações serão abertas nesta área" }
                }
            }
        }

        Rectangle {
            visible: sidebarVisible
            Layout.preferredWidth: 252
            Layout.fillHeight: true
            color: theme.sidebar
            border.color: theme.border
            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    Layout.leftMargin: 16
                    Layout.rightMargin: 10
                    Label {
                        text: activeActivity === "explorer" ? "EXPLORADOR" :
                              activeActivity === "search" ? "PESQUISA" :
                              activeActivity === "source" ? "CONTROLE DO CÓDIGO-FONTE" :
                              activeActivity === "run" ? "EXECUTAR E DEPURAR" : "EXTENSÕES"
                        color: theme.foreground
                        font.pixelSize: 10
                        font.bold: true
                        font.letterSpacing: 0.6
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                    FlatButton { text: "⋯"; onClicked: sidebarMenu.open() }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: theme.border }

                StackLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: ["explorer", "search", "source", "run", "extensions"].indexOf(activeActivity)

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.margins: 10
                            Label { text: "⌄"; color: theme.muted; font.pixelSize: 12 }
                            Label { text: projectDirectory.length ? projectDirectory.split("/").pop().toUpperCase() : "NENHUMA PASTA ABERTA"; color: theme.foreground; font.pixelSize: 10; font.bold: true; Layout.fillWidth: true; elide: Text.ElideMiddle }
                            FlatButton { text: "＋"; onClicked: openFolder() }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: theme.border }
                        Item { Layout.fillHeight: true }
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.margins: 16
                            visible: !projectDirectory.length
                            spacing: 9
                            Label { text: "Nenhuma pasta aberta"; color: theme.foreground; font.pixelSize: 12 }
                            Label { text: "Abra uma pasta para começar a trabalhar com seus arquivos e projetos."; color: theme.muted; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                            Button {
                                text: "Abrir pasta"
                                onClicked: openFolder()
                                contentItem: Text { text: parent.text; color: "#ffffff"; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                background: Rectangle { color: theme.accent; radius: 3 }
                            }
                        }
                        Item { Layout.fillHeight: true }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.margins: 12
                        Label { text: "Pesquisar no projeto"; color: theme.foreground; font.pixelSize: 12 }
                        TextField { Layout.fillWidth: true; placeholderText: "Pesquisar"; enabled: false }
                        Label { text: "A pesquisa em arquivos será conectada ao explorador de projetos."; color: theme.muted; font.pixelSize: 10; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                        Item { Layout.fillHeight: true }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.margins: 12
                        Label { text: "Git"; color: theme.foreground; font.pixelSize: 12 }
                        Button { text: "Clonar repositório"; onClicked: statusMessage = fileService.cloneRepository() }
                        Label { text: "O painel de alterações e commits será integrado ao serviço Git."; color: theme.muted; font.pixelSize: 10; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                        Item { Layout.fillHeight: true }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.margins: 12
                        Label { text: "Executar e depurar"; color: theme.foreground; font.pixelSize: 12 }
                        Label { text: "A integração de depuração .NET será adicionada nesta área."; color: theme.muted; font.pixelSize: 10; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                        Item { Layout.fillHeight: true }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.margins: 12
                        Label { text: "Extensões"; color: theme.foreground; font.pixelSize: 12 }
                        Label { text: "Catálogo de extensões e provedores de linguagem planejados."; color: theme.muted; font.pixelSize: 10; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                        Item { Layout.fillHeight: true }
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                height: 34
                color: theme.background
                RowLayout {
                    anchors.fill: parent
                    spacing: 0
                    Rectangle {
                        visible: showEditor
                        Layout.preferredWidth: Math.min(310, window.width * 0.32)
                        Layout.fillHeight: true
                        color: "#1e1e1e"
                        border.color: theme.border
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            Label { text: "◇"; color: "#519aba"; font.pixelSize: 13 }
                            Label { text: currentFile.length ? currentFile.split("/").pop() : "Editor"; color: theme.foreground; font.pixelSize: 11; Layout.fillWidth: true; elide: Text.ElideMiddle }
                            FlatButton { text: "×"; onClicked: { currentFile = ""; showEditor = false } }
                        }
                    }
                    Item { Layout.fillWidth: true }
                    FlatButton { text: "−"; onClicked: panelVisible = !panelVisible }
                    FlatButton { text: "□"; onClicked: sidebarVisible = !sidebarVisible }
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.border }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: showEditor ? 1 : 0

                Item {
                    ColumnLayout {
                        anchors.centerIn: parent
                        width: Math.min(parent.width - 80, 620)
                        spacing: 16
                        Image {
                            source: "qrc:/assets/vibe-studio.svg"
                            sourceSize.width: 68
                            sourceSize.height: 68
                            Layout.preferredWidth: 68
                            Layout.preferredHeight: 68
                            Layout.alignment: Qt.AlignHCenter
                        }
                        Label { text: "Vibe Studio"; color: "#e6e6e6"; font.pixelSize: 27; font.weight: Font.Light; Layout.alignment: Qt.AlignHCenter }
                        Label { text: "Desenvolvimento profissional com .NET"; color: theme.muted; font.pixelSize: 12; Layout.alignment: Qt.AlignHCenter }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: 30
                            rowSpacing: 10
                            Label { text: "Criar novo projeto"; color: "#4daafc"; font.pixelSize: 12; MouseArea { anchors.fill: parent; onClicked: projectMenu.open() } }
                            Label { text: "Abrir arquivo"; color: "#4daafc"; font.pixelSize: 12; MouseArea { anchors.fill: parent; onClicked: openFile() } }
                            Label { text: "Abrir pasta"; color: "#4daafc"; font.pixelSize: 12; MouseArea { anchors.fill: parent; onClicked: openFolder() } }
                            Label { text: "Clonar repositório"; color: "#4daafc"; font.pixelSize: 12; MouseArea { anchors.fill: parent; onClicked: statusMessage = fileService.cloneRepository() } }
                        }
                        Label { text: "ATALHOS"; color: theme.muted; font.pixelSize: 9; font.bold: true; Layout.topMargin: 12; Layout.alignment: Qt.AlignHCenter }
                        Label { text: "Ctrl + Shift + P    Paleta de comandos"; color: theme.muted; font.pixelSize: 10; Layout.alignment: Qt.AlignHCenter }
                        Label { text: "Ctrl + O    Abrir arquivo     •     Ctrl + S    Salvar"; color: theme.muted; font.pixelSize: 10; Layout.alignment: Qt.AlignHCenter }
                    }
                }

                Rectangle {
                    color: theme.background
                    TextArea {
                        id: editor
                        anchors.fill: parent
                        anchors.margins: 12
                        color: "#d4d4d4"
                        selectionColor: "#264f78"
                        selectedTextColor: "#ffffff"
                        font.family: "monospace"
                        font.pixelSize: 13
                        wrapMode: TextEdit.NoWrap
                        placeholderText: "Abra um arquivo de código para editar..."
                        background: null
                        selectByMouse: true
                    }
                }
            }

            Rectangle {
                visible: panelVisible
                Layout.fillWidth: true
                Layout.preferredHeight: 166
                color: theme.panel
                border.color: theme.border
                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 34
                        Layout.leftMargin: 14
                        spacing: 20
                        Repeater {
                            model: ["PROBLEMAS", "SAÍDA", "TERMINAL"]
                            delegate: Item {
                                Layout.preferredWidth: tabLabel.implicitWidth
                                Layout.fillHeight: true
                                Label {
                                    id: tabLabel
                                    anchors.centerIn: parent
                                    text: modelData
                                    color: activePanel.toUpperCase() === modelData ? "#ffffff" : theme.muted
                                    font.pixelSize: 10
                                    font.bold: true
                                }
                                Rectangle { visible: activePanel.toUpperCase() === modelData; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: theme.accent }
                                MouseArea { anchors.fill: parent; onClicked: activePanel = modelData.charAt(0) + modelData.slice(1).toLowerCase() }
                            }
                        }
                        Item { Layout.fillWidth: true }
                        FlatButton { text: "×"; onClicked: panelVisible = false }
                    }
                    Rectangle { Layout.fillWidth: true; height: 1; color: theme.border }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Label {
                            anchors.centerIn: parent
                            text: activePanel === "Terminal"
                                  ? "O terminal integrado será conectado ao processo de build e execução .NET."
                                  : activePanel === "Saída"
                                    ? statusMessage
                                    : "Nenhum problema reportado."
                            color: theme.muted
                            font.pixelSize: 11
                            wrapMode: Text.WordWrap
                            width: parent.width - 32
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }
                }
            }
        }
    }

    footer: Rectangle {
        height: 23
        color: "#007acc"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 14
            Label { text: "◉"; color: "#ffffff"; font.pixelSize: 10 }
            Label { text: statusMessage; color: "#ffffff"; font.pixelSize: 10; elide: Text.ElideMiddle; Layout.fillWidth: true }
            Label { text: projectDirectory.length ? projectDirectory : "Nenhuma pasta aberta"; color: "#ffffff"; font.pixelSize: 10; elide: Text.ElideMiddle; Layout.maximumWidth: 260 }
            Label { text: "Vibe Studio  •  .NET"; color: "#ffffff"; font.pixelSize: 10 }
        }
    }

    Menu {
        id: fileMenu
        MenuItem { text: "Novo projeto..."; onTriggered: projectMenu.open() }
        MenuItem { text: "Abrir arquivo..."; onTriggered: openFile() }
        MenuItem { text: "Abrir pasta..."; onTriggered: openFolder() }
        MenuItem { text: "Clonar repositório..."; onTriggered: statusMessage = fileService.cloneRepository() }
        MenuItem { text: "Salvar"; onTriggered: saveFile() }
        MenuItem { text: "Verificar atualizações"; onTriggered: { updateResult = "Verificando..."; updateDialog.open(); fileService.checkForUpdates() } }
    }

    Menu {
        id: editMenu
        MenuItem { text: "Desfazer"; onTriggered: editor.undo() }
        MenuItem { text: "Refazer"; onTriggered: editor.redo() }
        MenuItem { text: "Selecionar tudo"; onTriggered: editor.selectAll() }
    }

    Menu {
        id: viewMenu
        MenuItem { text: sidebarVisible ? "Ocultar barra lateral" : "Mostrar barra lateral"; onTriggered: sidebarVisible = !sidebarVisible }
        MenuItem { text: panelVisible ? "Ocultar painel inferior" : "Mostrar painel inferior"; onTriggered: panelVisible = !panelVisible }
        MenuItem { text: "Paleta de comandos"; onTriggered: commandPalette.open() }
    }

    Menu {
        id: sidebarMenu
        MenuItem { text: "Abrir pasta"; onTriggered: openFolder() }
        MenuItem { text: "Abrir arquivo"; onTriggered: openFile() }
    }

    Menu {
        id: projectMenu
        title: "Novo projeto .NET"
        MenuItem { text: "Aplicativo de Console"; onTriggered: createProject("console") }
        MenuItem { text: "ASP.NET Core Web API"; onTriggered: createProject("webapi") }
        MenuItem { text: "ASP.NET Core MVC"; onTriggered: createProject("mvc") }
        MenuItem { text: "Biblioteca de classes"; onTriggered: createProject("classlib") }
    }

    Popup {
        id: commandPalette
        anchors.centerIn: parent
        width: Math.min(620, window.width - 60)
        height: 300
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle { color: "#252526"; border.color: "#454545"; radius: 6 }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8
            TextField {
                id: commandSearch
                Layout.fillWidth: true
                placeholderText: "Digite um comando..."
                onAccepted: commandPalette.close()
                Keys.onEscapePressed: commandPalette.close()
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                model: [
                    "Arquivo: Novo projeto",
                    "Arquivo: Abrir arquivo",
                    "Arquivo: Abrir pasta",
                    "Git: Clonar repositório",
                    "Editor: Salvar arquivo",
                    "Exibir: Alternar painel inferior",
                    "Vibe Studio: Verificar atualizações"
                ].filter(item => item.toLowerCase().indexOf(commandSearch.text.toLowerCase()) >= 0)
                delegate: ItemDelegate {
                    width: parent.width
                    text: modelData
                    onClicked: {
                        const command = modelData
                        commandPalette.close()
                        if (command.indexOf("Novo projeto") >= 0) projectMenu.open()
                        else if (command.indexOf("Abrir arquivo") >= 0) openFile()
                        else if (command.indexOf("Abrir pasta") >= 0) openFolder()
                        else if (command.indexOf("Clonar") >= 0) statusMessage = fileService.cloneRepository()
                        else if (command.indexOf("Salvar") >= 0) saveFile()
                        else if (command.indexOf("painel") >= 0) panelVisible = !panelVisible
                        else { updateResult = "Verificando atualizações..."; updateDialog.open(); fileService.checkForUpdates() }
                    }
                }
            }
        }
        onOpened: { commandSearch.text = ""; commandSearch.forceActiveFocus() }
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
            color: theme.foreground
            wrapMode: Text.WordWrap
            padding: 18
        }
    }

    Connections {
        target: fileService
        function onUpdatesCheckFinished(result) {
            updateResult = result
            updateDialog.open()
        }
    }

    Shortcut { sequence: "Ctrl+Shift+P"; onActivated: commandPalette.open() }
    Shortcut { sequence: "Ctrl+O"; onActivated: openFile() }
    Shortcut { sequence: "Ctrl+S"; onActivated: saveFile() }
    Shortcut { sequence: "Ctrl+B"; onActivated: sidebarVisible = !sidebarVisible }
    Shortcut { sequence: "Ctrl+J"; onActivated: panelVisible = !panelVisible }

    Component.onCompleted: fileService.checkForUpdates()
}

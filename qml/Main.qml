import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    visible: true
    width: 1360
    height: 860
    minimumWidth: 1000
    minimumHeight: 680
    title: currentFile.length ? "Vibe Studio — " + currentFile : "Vibe Studio"
    color: "#1b1b1f"

    property string currentFile: ""
    property string projectDirectory: ""
    property string statusMessage: "Pronto"
    property bool showEditor: false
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

    header: ToolBar {
        height: 48
        background: Rectangle { color: "#242429"; border.color: "#34343b" }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 14
            Image { source: "qrc:/assets/vibe-studio.svg"; sourceSize.width: 30; sourceSize.height: 30; Layout.preferredWidth: 30; Layout.preferredHeight: 30 }
            Label {
                text: "VIBE STUDIO"
                color: "#f4f0ff"
                font.pixelSize: 15
                font.bold: true
            }
            Rectangle { width: 1; height: 22; color: "#414149" }
            ToolButton {
                text: "Início"
                onClicked: showEditor = false
            }
            ToolButton {
                text: "Abrir arquivo"
                onClicked: openFile()
            }
            ToolButton {
                text: "Salvar"
                enabled: currentFile.length > 0
                onClicked: {
                    if (fileService.saveTextFile(currentFile, editor.text))
                        statusMessage = "Arquivo salvo"
                    else
                        statusMessage = "Não foi possível salvar o arquivo"
                }
            }
            Item { Layout.fillWidth: true }
            Button {
                text: "Verificar atualizações"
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
            Layout.preferredWidth: 224
            Layout.fillHeight: true
            color: "#202025"
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10
                Label {
                    text: "DESENVOLVIMENTO"
                    color: "#8f8b99"
                    font.pixelSize: 10
                    font.bold: true
                    Layout.bottomMargin: 8
                }
                Repeater {
                    model: [
                        { label: "Página inicial", glyph: "⌂", page: "start" },
                        { label: "Abrir projeto", glyph: "▣", page: "open" },
                        { label: "Clonar repositório", glyph: "⑂", page: "clone" }
                    ]
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        height: 40
                        radius: 5
                        color: (modelData.page === "start" && !showEditor) ? "#37313f" : "transparent"
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            spacing: 12
                            Label { text: modelData.glyph; color: "#c5a7ff"; font.pixelSize: 17 }
                            Label { text: modelData.label; color: "#e5e1eb"; font.pixelSize: 13 }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (modelData.page === "start") showEditor = false
                                else if (modelData.page === "open") {
                                    projectDirectory = fileService.chooseFolder()
                                    if (projectDirectory.length) {
                                        statusMessage = "Pasta do projeto: " + projectDirectory
                                        showEditor = true
                                    }
                                } else {
                                    statusMessage = fileService.cloneRepository()
                                }
                            }
                        }
                    }
                }
                Item { Layout.fillHeight: true }
                Rectangle { Layout.fillWidth: true; height: 1; color: "#393840" }
                Label { text: "VIBE STUDIO"; color: "#77737f"; font.pixelSize: 10; font.bold: true }
                Label { text: "Versão 0.3.0 • Qt / C++"; color: "#77737f"; font.pixelSize: 10 }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: "#1b1b1f"

            StackLayout {
                anchors.fill: parent
                currentIndex: showEditor ? 1 : 0

                Flickable {
                    clip: true
                    contentWidth: availableWidth
                    contentHeight: startContent.implicitHeight + 64
                    ScrollBar.vertical: ScrollBar {}
                    ColumnLayout {
                        id: startContent
                        width: parent.width
                        anchors.margins: 44
                        anchors.leftMargin: 52
                        anchors.rightMargin: 52
                        spacing: 24

                        Item { Layout.preferredHeight: 4 }
                        Label {
                            text: "BEM-VINDO AO VIBE STUDIO"
                            color: "#b9a0e8"
                            font.pixelSize: 11
                            font.bold: true
                        }
                        Label {
                            text: "O que você deseja fazer?"
                            color: "#f3f0f7"
                            font.pixelSize: 30
                            font.weight: Font.DemiBold
                        }
                        Label {
                            text: "Crie um projeto, abra algo existente ou obtenha código de um repositório Git."
                            color: "#aaa6b2"
                            font.pixelSize: 14
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: width > 850 ? 2 : 1
                            columnSpacing: 16
                            rowSpacing: 16

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 190
                                radius: 8
                                color: "#29252f"
                                border.color: "#59466f"
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 20
                                    spacing: 10
                                    Label { text: "＋"; color: "#c5a7ff"; font.pixelSize: 28 }
                                    Label { text: "Criar um novo projeto"; color: "#f4effa"; font.pixelSize: 17; font.bold: true }
                                    Label {
                                        text: "Inicie uma aplicação .NET a partir de um modelo de projeto."
                                        color: "#b8b1c2"; wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                    Item { Layout.fillHeight: true }
                                    Button {
                                        text: "Criar projeto"
                                        onClicked: projectTypeMenu.open()
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 190
                                radius: 8
                                color: "#25282d"
                                border.color: "#454950"
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 20
                                    spacing: 10
                                    Label { text: "⑂"; color: "#9dc8ff"; font.pixelSize: 28 }
                                    Label { text: "Clonar um repositório"; color: "#f4effa"; font.pixelSize: 17; font.bold: true }
                                    Label {
                                        text: "Obtenha um projeto do GitHub ou de outro repositório Git."
                                        color: "#b8b1c2"; wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                    Item { Layout.fillHeight: true }
                                    Button {
                                        text: "Clonar repositório"
                                        onClicked: statusMessage = fileService.cloneRepository()
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 150
                                radius: 8
                                color: "#25282d"
                                border.color: "#454950"
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 20
                                    spacing: 8
                                    Label { text: "▣"; color: "#a9d5bd"; font.pixelSize: 24 }
                                    Label { text: "Abrir projeto ou solução"; color: "#f4effa"; font.pixelSize: 16; font.bold: true }
                                    Label { text: "Selecione uma pasta de projeto existente neste computador."; color: "#b8b1c2"; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                    Item { Layout.fillHeight: true }
                                    Button {
                                        text: "Abrir projeto local"
                                        onClicked: {
                                            projectDirectory = fileService.chooseFolder()
                                            if (projectDirectory.length) {
                                                statusMessage = "Pasta do projeto: " + projectDirectory
                                                showEditor = true
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 150
                                radius: 8
                                color: "#25282d"
                                border.color: "#454950"
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 20
                                    spacing: 8
                                    Label { text: "▤"; color: "#e6c58d"; font.pixelSize: 24 }
                                    Label { text: "Abrir arquivo"; color: "#f4effa"; font.pixelSize: 16; font.bold: true }
                                    Label { text: "Edite rapidamente um arquivo de código ou texto."; color: "#b8b1c2"; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                    Item { Layout.fillHeight: true }
                                    Button { text: "Abrir arquivo"; onClicked: openFile() }
                                }
                            }
                        }

                        Label {
                            text: "PROJETOS RECENTES"
                            color: "#b9a0e8"
                            font.pixelSize: 11
                            font.bold: true
                            Layout.topMargin: 6
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 64
                            radius: 6
                            color: "#242429"
                            border.color: "#393840"
                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 14
                                Label { text: "◷"; color: "#aaa6b2"; font.pixelSize: 20 }
                                Label {
                                    text: "Nenhum projeto recente"
                                    color: "#c5c1cb"
                                    font.pixelSize: 13
                                    Layout.fillWidth: true
                                }
                                Label { text: "Os projetos abertos neste computador aparecerão aqui."; color: "#77737f"; font.pixelSize: 11 }
                            }
                        }
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    Label { text: currentFile.length ? currentFile : "Área de trabalho do projeto"; color: "#f3f0f7"; font.pixelSize: 20; font.bold: true }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: "#151519"
                        radius: 6
                        border.color: "#393840"
                        ScrollView {
                            anchors.fill: parent
                            anchors.margins: 8
                            TextArea {
                                id: editor
                                color: "#e5e7eb"
                                selectionColor: "#59466f"
                                selectedTextColor: "white"
                                font.family: "monospace"
                                font.pixelSize: 14
                                wrapMode: TextEdit.NoWrap
                                placeholderText: "Abra um arquivo de código para começar a editar…"
                                background: null
                            }
                        }
                    }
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
            padding: 16
            onLinkActivated: function(link) { Qt.openUrlExternally(link) }
        }
    }

    Connections {
        target: fileService
        function onUpdatesCheckFinished(result) {
            updateResult = result
            if (result.indexOf("há uma nova versão") >= 0 || result.indexOf("há uma atualização disponível") >= 0)
                updateDialog.open()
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

    Component.onCompleted: fileService.checkForUpdates()

    footer: Rectangle {
        height: 26
        color: "#242429"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            Label {
                text: statusMessage
                color: "#b9b4c2"
                font.pixelSize: 10
                elide: Text.ElideMiddle
                Layout.fillWidth: true
            }
            Label { text: "Pronto"; color: "#a7d7b7"; font.pixelSize: 10 }
        }
    }
}

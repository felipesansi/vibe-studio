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
    title: currentFile.length ? "Vibe Studio — " + currentFile : "Vibe Studio"
    color: "#17171c"

    property string currentFile: ""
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
        if (splitAt >= 0) {
            currentFile = result.slice(0, splitAt)
            editor.text = result.slice(splitAt + 1)
            showEditor = true
            statusMessage = "Arquivo aberto: " + currentFile
        }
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
                onClicked: {
                    if (fileService.saveTextFile(currentFile, editor.text))
                        statusMessage = "Arquivo salvo com sucesso"
                    else
                        statusMessage = "Não foi possível salvar o arquivo"
                }
                contentItem: Text { text: parent.text; color: parent.enabled ? "#ded9e9" : "#686672"; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter }
            }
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
                    Label { text: "Vibe Studio  •  0.3.0"; color: "#858291"; font.pixelSize: 10 }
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
                            Layout.preferredHeight: 62
                            Layout.topMargin: 12
                            radius: 8
                            color: "#202027"
                            border.color: "#34343e"
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 16
                                spacing: 12
                                Label { text: "◷"; color: "#aaa6b2"; font.pixelSize: 20 }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Label { text: "Nenhum projeto recente"; color: "#d5d1dd"; font.pixelSize: 12 }
                                    Label { text: "Os projetos abertos aparecerão aqui."; color: "#777482"; font.pixelSize: 10 }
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
                        QuietButton { text: "Voltar ao início"; onClicked: showEditor = false }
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
            padding: 18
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

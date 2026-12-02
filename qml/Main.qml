import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    visible: true
    width: 1360
    height: 860
    minimumWidth: 900
    minimumHeight: 620
    title: currentFile.length ? "Vibe Studio — " + currentFile.split("/").pop() : "Vibe Studio"
    color: "#171a21"
    property string currentFile: ""
    property string projectPath: ""
    property bool terminalVisible: true

    function openResult(result) {
        if (!result || result.length === 0) return
        const splitAt = result.indexOf("\u0000")
        if (splitAt < 0) return
        currentFile = result.slice(0, splitAt)
        editor.text = result.slice(splitAt + 1)
        editor.cursorPosition = 0
    }
    function openFile(path) { openResult(fileService.openPath(path)) }
    function saveCurrentFile() {
        if (!currentFile.length) { saveAs(); return }
        if (!fileService.saveTextFile(currentFile, editor.text))
            statusText.text = "Falha ao salvar: " + currentFile
        else statusText.text = "Salvo: " + currentFile
    }
    function saveAs() {
        const path = fileService.chooseSaveFile(currentFile)
        if (path.length) { currentFile = path; saveCurrentFile() }
    }
    Shortcut { sequence: StandardKey.Save; onActivated: saveCurrentFile() }
    Shortcut { sequence: StandardKey.Open; onActivated: openResult(fileService.openTextFile()) }

    header: ToolBar {
        background: Rectangle { color: "#202630" }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 8
            Label { text: "VIBE"; color: "#e7edf7"; font.pixelSize: 17; font.bold: true }
            Label { text: "STUDIO"; color: "#70b7ff"; font.pixelSize: 17; font.bold: true }
            ToolButton {
                text: "Abrir projeto"
                onClicked: {
                    const path = fileService.chooseFolder()
                    if (path.length) {
                        projectPath = path
                        workspaceModel.setRootPath(path)
                        commandService.setWorkingDirectory(path)
                        statusText.text = "Projeto: " + path
                    }
                }
            }
            ToolButton { text: "Abrir arquivo"; onClicked: openResult(fileService.openTextFile()) }
            ToolButton { text: "Salvar"; onClicked: saveCurrentFile() }
            ToolButton { text: "Salvar como"; onClicked: saveAs() }
            ToolButton {
                text: "Git status"
                enabled: projectPath.length > 0 && !commandService.running
                onClicked: commandService.runCommand("git status --short --branch")
            }
            ToolButton {
                text: ".NET SDK"
                enabled: !commandService.running
                onClicked: commandService.runCommand("dotnet --list-sdks && dotnet --list-runtimes")
            }
            ToolButton {
                text: "Build .NET"
                enabled: projectPath.length > 0 && !commandService.running
                onClicked: commandService.runCommand("dotnet build")
            }
            Item { Layout.fillWidth: true }
            ToolButton { text: terminalVisible ? "Ocultar terminal" : "Terminal"; onClicked: terminalVisible = !terminalVisible }
        }
    }

    SplitView {
        anchors.fill: parent
        orientation: Qt.Horizontal
        Rectangle {
            SplitView.preferredWidth: 270
            SplitView.minimumWidth: 190
            SplitView.maximumWidth: 420
            color: "#1d222b"
            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                Label {
                    text: "EXPLORADOR"; color: "#aab7c8"; font.bold: true; font.pixelSize: 11
                    Layout.fillWidth: true; padding: 14
                }
                Label {
                    text: projectPath.length ? projectPath.split("/").pop() : "Nenhum projeto aberto"
                    color: "#e4eaf3"; elide: Text.ElideMiddle
                    Layout.fillWidth: true; leftPadding: 14; rightPadding: 8; bottomPadding: 10
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: "#303744" }
                ListView {
                    id: fileList
                    Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                    model: workspaceModel
                    delegate: ItemDelegate {
                        width: ListView.view.width; height: 30; leftPadding: 10 + depth * 13
                        contentItem: RowLayout {
                            spacing: 7
                            Label { text: isDirectory ? "▸" : "·"; color: isDirectory ? "#e5b567" : "#8393a8" }
                            Label {
                                text: name; color: isDirectory ? "#e7c98c" : "#c8d2e0"
                                elide: Text.ElideMiddle; Layout.fillWidth: true
                            }
                        }
                        background: Rectangle { color: parent.hovered ? "#2b3442" : "transparent" }
                        onClicked: { if (isDirectory) statusText.text = path; else openFile(path) }
                    }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: "#303744" }
                Label {
                    text: "Pastas geradas e dependências são ocultadas"
                    color: "#78869a"; font.pixelSize: 10; wrapMode: Text.WordWrap
                    Layout.fillWidth: true; padding: 10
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
                    Rectangle {
                        Layout.fillWidth: true; height: 36; color: "#202630"
                        RowLayout {
                            anchors.fill: parent
                            Label {
                                text: currentFile.length ? currentFile : "Bem-vindo ao Vibe Studio"
                                color: "#cbd5e1"; elide: Text.ElideMiddle; Layout.fillWidth: true; leftPadding: 12
                            }
                            Label { text: "TEXTO"; color: "#7f91a8"; rightPadding: 12; font.pixelSize: 11 }
                        }
                    }
                    TextArea {
                        id: editor
                        Layout.fillWidth: true; Layout.fillHeight: true
                        color: "#dce5f2"; selectionColor: "#315b89"; selectedTextColor: "white"
                        font.family: "monospace"; font.pixelSize: 14
                        wrapMode: TextEdit.NoWrap; selectByMouse: true; tabStopDistance: 32
                        leftPadding: 16; topPadding: 14
                        placeholderText: "Abra uma pasta ou arquivo para começar.\n\nAtalhos: Ctrl+O abrir · Ctrl+S salvar"
                        background: Rectangle { color: "#171a21" }
                    }
                }
            }
            Rectangle {
                SplitView.preferredHeight: terminalVisible ? 220 : 0
                SplitView.minimumHeight: terminalVisible ? 120 : 0
                SplitView.maximumHeight: 420
                visible: terminalVisible
                color: "#11151c"
                ColumnLayout {
                    anchors.fill: parent; spacing: 0
                    RowLayout {
                        Layout.fillWidth: true; height: 34
                        Label { text: "TERMINAL"; color: "#aebbd0"; font.bold: true; font.pixelSize: 11; leftPadding: 12 }
                        Item { Layout.fillWidth: true }
                        ToolButton {
                            text: commandService.running ? "Parar" : "Limpar"
                            onClicked: { if (commandService.running) commandService.stop(); else terminalOutput.clear() }
                        }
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
                            placeholderText: "Digite um comando e pressione Enter…"
                            color: "#e1e8f2"
                            background: Rectangle { color: "#202630"; radius: 4 }
                            onAccepted: { commandService.runCommand(text); text = "" }
                        }
                        Button {
                            text: "Executar"
                            enabled: !commandService.running && commandInput.text.trim().length > 0
                            onClicked: { commandService.runCommand(commandInput.text); commandInput.text = "" }
                        }
                    }
                }
            }
        }
    }

    footer: Rectangle {
        height: 26; color: "#202630"
        RowLayout {
            anchors.fill: parent
            Label {
                id: statusText; text: projectPath.length ? projectPath : "Pronto"
                color: "#a9b8ca"; elide: Text.ElideMiddle; Layout.fillWidth: true
                leftPadding: 10; font.pixelSize: 11
            }
            Label {
                text: commandService.running ? "Terminal em execução" : "Linux · Qt 6 · C++20"
                color: commandService.running ? "#78c99a" : "#8090a5"
                rightPadding: 10; font.pixelSize: 11
            }
        }
    }
    Connections {
        target: commandService
        function onOutputReceived(text) {
            terminalOutput.text += text
            terminalOutput.cursorPosition = terminalOutput.length
        }
        function onErrorReceived(text) {
            terminalOutput.text += text
            terminalOutput.cursorPosition = terminalOutput.length
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    visible: true
    width: 1280
    height: 800
    minimumWidth: 900
    minimumHeight: 600
    title: currentFile.length ? "Vibe Studio — " + currentFile : "Vibe Studio"
    color: "#17191f"

    property string currentFile: ""

    header: ToolBar {
        background: Rectangle { color: "#20232b" }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            Label { text: "VIBE STUDIO"; color: "#f2f4f8"; font.bold: true }
            ToolButton { text: "Open project"; onClicked: projectPath.text = fileService.chooseFolder() }
            ToolButton { text: "Open file"; onClicked: {
                const result = fileService.openTextFile()
                const splitAt = result.indexOf("\u0000")
                if (splitAt >= 0) {
                    currentFile = result.slice(0, splitAt)
                    editor.text = result.slice(splitAt + 1)
                }
            } }
            ToolButton { text: "Save"; onClicked: {
                if (currentFile.length > 0) fileService.saveTextFile(currentFile, editor.text)
            } }
            Item { Layout.fillWidth: true }
            Label { text: "Early prototype"; color: "#aab1c2" }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8
        TextField {
            id: projectPath
            Layout.fillWidth: true
            readOnly: true
            placeholderText: "Select a project folder with Open project"
            color: "#e8eaf0"
            background: Rectangle { color: "#20232b"; radius: 5; border.color: "#343946" }
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: "#111318"
            radius: 6
            border.color: "#343946"
            ScrollView {
                anchors.fill: parent
                anchors.margins: 8
                TextArea {
                    id: editor
                    color: "#e5e7eb"
                    selectionColor: "#365b91"
                    selectedTextColor: "white"
                    font.family: "monospace"
                    font.pixelSize: 14
                    wrapMode: TextEdit.NoWrap
                    placeholderText: "Open a file to begin editing…"
                    background: null
                }
            }
        }
        Label {
            Layout.fillWidth: true
            text: currentFile.length ? currentFile : "Ready"
            color: "#9aa3b5"
            elide: Text.ElideMiddle
        }
    }
}

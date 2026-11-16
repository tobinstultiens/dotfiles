import QtQuick
import Qs
import "../common"

Item {
    id: root
    implicitHeight: col.implicitHeight

    property bool _loading: false

    DataFile {
        id: store
        name: "notes.txt"
        onLoaded: text => {
            root._loading = true
            noteEdit.text = text
            root._loading = false
        }
    }

    Timer {
        id: saveTimer
        interval: 1500
        repeat: false
        onTriggered: {
            store.write(noteEdit.text)
        }
    }

    // ── UI ──────────────────────────────────────────────────────────────────

    Column {
        id: col
        width: parent.width
        spacing: 8

        SectionHeader {
            width: parent.width
            label: "NOTES"
            accent: Colors.lavender
        }

        Rectangle {
            width: parent.width
            height: 220
            color: Colors.surface0
            radius: 8
            clip: true

            TextEdit {
                id: noteEdit
                anchors { fill: parent; margins: 10 }
                textFormat: TextEdit.MarkdownText
                wrapMode: TextEdit.WordWrap
                font.pixelSize: 12
                color: Colors.text
                selectedTextColor: Colors.base
                selectionColor: Colors.lavender

                // Placeholder
                Text {
                    anchors.fill: parent
                    visible: !noteEdit.text && !noteEdit.activeFocus
                    text: "Type a note…"
                    font.pixelSize: 12
                    color: Colors.overlay0
                    wrapMode: TextEdit.WordWrap
                }

                onTextChanged: if (!root._loading) saveTimer.restart()
            }
        }
    }
}

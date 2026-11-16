import Quickshell
import Quickshell.Io
import QtQuick

// One file in the config's data/ directory (runtime state, never tracked).
//
//   DataFile {
//       id: store
//       name: "todos.json"
//       onLoaded: text => { ... }      // once at startup; "" when the file doesn't exist yet
//   }
//   store.write(JSON.stringify(...))
//
// Reads and writes go through FileView, so no helper process is spawned.
// Writes are atomic (temp file + rename) and keep the file's permissions.
Item {
    id: root

    required property string name
    // Create the file readable by the owner only (API keys and the like)
    property bool secret: false

    readonly property string path: Quickshell.shellPath("data/" + name)

    signal loaded(string text)

    function write(text) { view.setText(text) }

    FileView {
        id: view
        path: root.path
        printErrors: false
        onLoaded: root.loaded(text())
        onLoadFailed: {
            // Make sure a secret file exists with tight permissions before
            // anything is written to it; later writes keep them.
            if (root.secret) protect.running = true
            root.loaded("")
        }
    }

    Process {
        id: protect
        command: ["bash", "-c", "[ -e \"$1\" ] || install -m 600 /dev/null \"$1\"", "_", root.path]
    }
}

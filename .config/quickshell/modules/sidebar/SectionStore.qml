import QtQuick
import "../common"

// Which sidebar sections are folded, remembered in data/sidebar.json.
Item {
    id: root

    property var collapsed: ({})        // section key → true

    function toggle(key) {
        const next = Object.assign({}, collapsed)
        if (next[key]) delete next[key]
        else next[key] = true
        collapsed = next
        file.write(JSON.stringify({ collapsed: Object.keys(next) }) + "\n")
    }

    DataFile {
        id: file
        name: "sidebar.json"
        onLoaded: text => {
            const next = {}
            try {
                for (const key of JSON.parse(text.trim() || "{}").collapsed || [])
                    next[key] = true
            } catch (e) {
                console.warn("SectionStore: failed to parse sidebar.json:", e)
            }
            root.collapsed = next
        }
    }
}

pragma Singleton
import QtQuick
import "../modules/common"

QtObject {
    id: root

    // Currently selected calendar date (set by the sidebar calendar)
    property string selectedDate: Qt.formatDate(new Date(), "yyyy-MM-dd")

    property ListModel todoModel: ListModel {}

    // Incremented on every mutation so external bindings can react
    property int _revision: 0

    // ── Public API ──────────────────────────────────────────────────────────

    function addTodo(dateStr, text) {
        var trimmed = text.trim()
        if (!trimmed) return
        var id = Date.now().toString(36) + Math.random().toString(36).slice(2, 6)
        todoModel.append({ id: id, date: dateStr, text: trimmed, done: false })
        _revision++
        _doSave()
    }

    function toggleTodo(id) {
        for (var i = 0; i < todoModel.count; i++) {
            if (todoModel.get(i).id === id) {
                todoModel.setProperty(i, "done", !todoModel.get(i).done)
                _revision++
                _doSave()
                return
            }
        }
    }

    function removeTodo(id) {
        for (var i = 0; i < todoModel.count; i++) {
            if (todoModel.get(i).id === id) {
                todoModel.remove(i)
                _revision++
                _doSave()
                return
            }
        }
    }

    function hasTodosForDate(dateStr) {
        for (var i = 0; i < todoModel.count; i++) {
            if (todoModel.get(i).date === dateStr) return true
        }
        return false
    }

    function todosForDate(dateStr) {
        var result = []
        for (var i = 0; i < todoModel.count; i++) {
            var t = todoModel.get(i)
            if (t.date === dateStr)
                result.push({ id: t.id, date: t.date, text: t.text, done: t.done })
        }
        return result
    }

    // ── Internal ─────────────────────────────────────────────────────────────

    function _doSave() {
        var arr = []
        for (var i = 0; i < todoModel.count; i++) {
            var t = todoModel.get(i)
            arr.push({ id: t.id, date: t.date, text: t.text, done: t.done })
        }
        store.write(JSON.stringify(arr))
    }

    // Inner Item hosts child objects (QtObject has no default data property)
    property var _impl: Item {
        DataFile {
            id: store
            name: "todos.json"
            onLoaded: text => {
                try {
                    var arr = JSON.parse(text.trim() || "[]")
                    root.todoModel.clear()
                    for (var i = 0; i < arr.length; i++)
                        root.todoModel.append(arr[i])
                    root._revision++
                } catch (e) {
                    console.warn("TodoService: failed to parse todos.json:", e)
                }
            }
        }
    }
}

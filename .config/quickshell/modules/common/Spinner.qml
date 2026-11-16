import QtQuick

// Small rotating arc used as a "working on it" indicator.
// Only animates while `running`, so an idle spinner costs nothing.
Item {
    id: root

    property color color:     "white"
    property real  lineWidth: 2
    property bool  running:   false

    implicitWidth: 16
    implicitHeight: 16

    opacity: running ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 150 } }

    onColorChanged:     canvas.requestPaint()
    onLineWidthChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent

        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            ctx.lineWidth   = root.lineWidth
            ctx.lineCap     = "round"
            ctx.strokeStyle = root.color
            ctx.beginPath()
            ctx.arc(width / 2, height / 2,
                    Math.min(width, height) / 2 - root.lineWidth / 2 - 0.5,
                    0, Math.PI * 1.4)
            ctx.stroke()
        }

        RotationAnimation on rotation {
            running: root.running
            loops: Animation.Infinite
            from: 0; to: 360
            duration: 800
        }
    }
}

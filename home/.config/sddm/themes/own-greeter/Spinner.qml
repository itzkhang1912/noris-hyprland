import QtQuick

// Minimal arc spinner, drawn with Canvas.
Item {
    id: spinner

    property color color: "#89b4fa"
    property bool running: true
    property real lineWidth: Math.max(1.5, width * 0.10)

    Canvas {
        id: canvas
        anchors.fill: parent

        onPaint: {
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.lineWidth = spinner.lineWidth
            ctx.lineCap = "round"
            ctx.strokeStyle = spinner.color
            var r = Math.min(width, height) / 2 - ctx.lineWidth
            ctx.beginPath()
            ctx.arc(width / 2, height / 2, r, 0, Math.PI * 1.5)
            ctx.stroke()
        }
    }

    RotationAnimator {
        target: spinner
        from: 0
        to: 360
        duration: 900
        loops: Animation.Infinite
        running: spinner.running
    }
}

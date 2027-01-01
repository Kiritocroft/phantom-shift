import QtQuick

Canvas {
    required property color ink
    property int slant: 14
    onInkChanged: requestPaint()
    onPaint: {
        const c = getContext("2d");
        c.clearRect(0, 0, width, height);
        c.fillStyle = ink;
        c.beginPath();
        c.moveTo(slant, 0);
        c.lineTo(width, 0);
        c.lineTo(width - slant, height);
        c.lineTo(0, height);
        c.closePath();
        c.fill();
    }
}

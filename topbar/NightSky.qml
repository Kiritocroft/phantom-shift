pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: sky
    anchors.top: true
    margins.top: 51
    implicitWidth: Math.min(840, screen.width * 0.49)
    implicitHeight: 205
    color: "transparent"
    mask: Region {}
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "after-hours-sky"

    // Keep the other layers and the original wallpaper static between passes.
    property int frame: 0
    property int lane: 0
    readonly property real progress: frame / 42
    onVisibleChanged: frame = 0
    Timer {
        running: sky.visible
        repeat: true
        interval: sky.frame === 42 ? 9200 : 40
        onTriggered: {
            if (sky.frame === 42) {
                sky.lane = (sky.lane + 1) % 3;
                sky.frame = 0;
            } else sky.frame++;
        }
    }
    Item {
        x: (sky.width - 246) * (1 - sky.progress) + 32
        y: 27 + sky.lane * 16 + 110 * sky.progress
        rotation: -11
        opacity: Math.min(1, sky.progress * 6, (1 - sky.progress) * 5)
        Canvas {
            x: 6; y: -9; width: 208; height: 20
            onPaint: {
                const c = getContext("2d");
                function streak(x, y, end, size, ink) {
                    c.fillStyle = ink;
                    c.beginPath();
                    c.moveTo(x,y);
                    c.lineTo(end,y-2);
                    c.lineTo(x+4,y+size);
                    c.fill();
                }
                streak(0, 6, 207, 6, "#ec0733");
                streak(12, 6, 144, 2, "#fff4db");
                streak(38, 15, 113, 2, "#ec0733");
                streak(72, 3, 179, 1, "#fff4db");
            }
        }
        Text {
            anchors.centerIn: parent
            text: "★"; color: "#fff4db"; font.pixelSize: 42
            rotation: 95 * sky.progress
            Text { anchors.centerIn: parent; text: "★"; color: "#ec0733"; font.pixelSize: 26 }
        }
    }
}

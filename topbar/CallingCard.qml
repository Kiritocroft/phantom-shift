pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: card
    required property bool blocked
    property string eventName: ""
    readonly property bool waiting: eventName === "Butuh input"
    readonly property bool complete: eventName === "Selesai"
    readonly property bool failed: eventName === "Ada kesalahan"
    readonly property color accent: waiting ? "#ffd177" : "#ec0733"
    anchors { right: true; bottom: true }
    margins { right: 22; bottom: 34 }
    implicitWidth: 423
    implicitHeight: 142
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "after-hours-alert"
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    visible: timer.running && !blocked
    onBlockedChanged: if (blocked) timer.stop()

    function flash(message: string): void {
        if (blocked) return;
        eventName = message;
        timer.interval = waiting || failed ? 9000 : complete ? 6200 : 2800;
        timer.restart();
        enter.restart();
    }
    Timer { id: timer }
    NumberAnimation {
        id: enter
        target: art; property: "x"; from: 95; to: 0
        duration: 215; easing.type: Easing.OutCubic
    }
    Item {
        id: art
        width: 423; height: 142
        rotation: -3
        Cutout { x: 21; y: 28; width: 393; height: 100; ink: card.accent; slant: 43; rotation: 4 }
        Cutout { x: 10; y: 24; width: 395; height: 94; ink: "#fff4db"; slant: 35 }
        Cutout { x: 17; y: 27; width: 381; height: 88; ink: "#100e14"; slant: 35 }
        Cutout { x: 103; y: 10; width: 212; height: 28; ink: card.accent; rotation: 2 }
        Text {
            x: 126; y: 14; rotation: 2
            text: "T3 CODE   /   " + (card.complete ? "CLEAR" : card.waiting ? "INPUT" : card.failed ? "ERROR" : "WORK")
            color: card.waiting ? "#100e14" : "#fff4db"
            font.bold: true; font.italic: true; font.pixelSize: 15; font.letterSpacing: 1
        }
        Text {
            x: 25; y: 4; rotation: -10
            text: "★"; color: card.accent; style: Text.Outline; styleColor: "#fff4db"; font.pixelSize: 87
            Text {
                anchors.centerIn: parent
                text: card.complete ? "✓" : card.failed ? "!" : card.waiting ? "?" : "✦"
                color: card.waiting ? "#100e14" : "#fff4db"; font.bold: true; font.pixelSize: 26
            }
        }
        Text {
            x: 107; y: 42; width: 260; height: 42
            text: card.complete ? "Tugas selesai!" : card.eventName
            color: "#fff4db"; font.pixelSize: 31; font.bold: true; font.italic: true
            fontSizeMode: Text.Fit; minimumPixelSize: 20
        }
        Text {
            x: 109; y: 84
            text: hit.containsMouse ? "Buka T3 Code   →" :
                card.complete ? "Hasilnya siap dilihat" : card.waiting ? "Menunggu jawaban kamu" :
                card.failed ? "Cek detail di T3 Code" : "Tugas sedang berjalan"
            color: "#ffceba"; font.pixelSize: 15
        }
    }
    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            timer.stop();
            if (mouse.button === Qt.LeftButton)
                Quickshell.execDetached([Quickshell.shellPath("phantom-open"), "t3"]);
        }
    }
}

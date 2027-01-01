pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

PanelWindow {
    id: deck
    required property date now
    required property bool motion
    property bool failed: false
    readonly property int videoPosition: cinema.item?.position ?? -1
    readonly property var players: Mpris.players.values
    readonly property MprisPlayer player: players.find(p => p.isPlaying) ??
        players.find(p => p.identity.toLowerCase().includes("spotify")) ?? players[0] ?? null
    readonly property color paper: "#fff4db"
    readonly property color red: "#ec0733"
    readonly property color ink: "#100f13"
    readonly property bool hasTrack: !!player?.trackTitle
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "after-hours-desktop"
    color: "transparent"
    Loader {
        id: cinema
        anchors.fill: parent
        active: deck.visible && deck.motion && !deck.failed
        source: "Express.qml"
        onStatusChanged: if (status === Loader.Error) deck.failed = true
    }
    Connections {
        target: cinema.item
        function onUnavailable(): void { deck.failed = true; }
    }
    mask: Region { item: stereo }

    Item {
        id: stereo
        anchors.left: parent.left
        anchors.leftMargin: 104
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 54
        width: 510
        height: 104
        Cutout { x: 22; y: 14; width: 488; height: 92; ink: deck.red; slant: 38; rotation: -2 }
        Cutout { x: 30; y: 8; width: 472; height: 88; ink: deck.paper; slant: 33 }
        Cutout { x: 36; y: 11; width: 456; height: 82; ink: deck.ink; slant: 33 }
        Rectangle {
            y: -2; width: 110; height: 110; radius: 55
            color: deck.ink; border.width: 4; border.color: deck.paper
            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    anchors.centerIn: parent
                    width: 88 - index * 10; height: width; radius: width / 2
                    color: "transparent"; border.color: "#51414a"
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 48; height: 48; radius: 24; color: deck.red
                Text { anchors.centerIn: parent; text: "★"; color: deck.paper; font.pixelSize: 27; rotation: -14 }
            }
        }
        Text {
            x: 124; y: 27; width: 207; elide: Text.ElideRight
            text: deck.hasTrack ? deck.player.trackTitle : "Open Spotify"
            color: deck.paper; font.pixelSize: 19; font.bold: true
        }
        Text {
            x: 125; y: 55; width: 201; elide: Text.ElideRight
            text: deck.hasTrack ? (deck.player.trackArtist || deck.player.identity) : "AFTER HOURS  /  RADIO"
            color: "#ff7588"; font.pixelSize: 12; font.bold: true; font.letterSpacing: 1
        }
        MouseArea {
            width: 333; height: parent.height
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (deck.hasTrack && deck.player.canRaise) deck.player.raise();
                else Quickshell.execDetached([Quickshell.shellPath("phantom-open"), "spotify"]);
            }
        }
        Row {
            x: 334; y: 30
            Repeater {
                model: 3
                Rectangle {
                    id: key
                    required property int index
                    width: 40; height: 44
                    enabled: index === 0 ? !!deck.player?.canGoPrevious :
                        index === 2 ? !!deck.player?.canGoNext : !deck.hasTrack || !!deck.player?.canTogglePlaying
                    color: hit.containsMouse ? deck.red : "transparent"
                    opacity: enabled ? 1 : 0.32
                    Text {
                        anchors.centerIn: parent
                        text: ["◀◀", deck.player?.isPlaying ? "Ⅱ" : "▶", "▶▶"][key.index]
                        color: deck.paper; font.pixelSize: key.index === 1 ? 22 : 12
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!deck.hasTrack && key.index === 1)
                                Quickshell.execDetached([Quickshell.shellPath("phantom-open"), "spotify"]);
                            else if (key.index === 0) deck.player.previous();
                            else if (key.index === 2) deck.player.next();
                            else deck.player.togglePlaying();
                        }
                    }
                }
            }
        }
    }

    Item {
        visible: deck.width > 1160
        anchors.right: parent.right; anchors.rightMargin: 74
        anchors.bottom: parent.bottom; anchors.bottomMargin: 48
        width: 409; height: 162; rotation: -6
        Cutout { x: 5; y: 11; width: 404; height: 117; slant: 49; ink: deck.red; rotation: 3 }
        Cutout { x: 16; width: 384; height: 116; slant: 40; ink: deck.paper }
        Text {
            x: 22; y: -4; width: 368; height: 120
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: Qt.formatTime(deck.now, "HH:mm")
            color: deck.ink; font.family: "DejaVu Sans"; font.weight: Font.Black
            font.italic: true; font.pixelSize: 96; font.letterSpacing: -5
        }
        Cutout { x: 83; y: 111; width: 303; height: 45; ink: deck.red; rotation: 3 }
        Text {
            x: 86; y: 111; width: 296; height: 45; rotation: 3
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: Qt.locale("id_ID").toString(deck.now, "ddd  /  dd MMM yyyy").toUpperCase()
            color: deck.paper; font.bold: true; font.pixelSize: 20; font.letterSpacing: 2
        }
        Text { x: 0; y: 76; text: "★"; rotation: -15; font.pixelSize: 71; color: deck.paper; style: Text.Outline; styleColor: deck.ink }
    }
}

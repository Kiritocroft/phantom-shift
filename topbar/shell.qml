pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower

ShellRoot {
    id: shell
    property bool compact: false
    readonly property var workspace: Hyprland.focusedWorkspace
    Component.onCompleted: Hyprland.refreshToplevels()
    readonly property bool fullscreen: (workspace?.toplevels.values.some(
        window => window.lastIpcObject.fullscreen > 1) ?? false)
        || (!!Hyprland.focusedMonitor?.lastIpcObject.specialWorkspace?.name && Hyprland.activeToplevel?.lastIpcObject.fullscreen > 1)
    Connections {
        target: Hyprland
        function onRawEvent(event: HyprlandEvent): void {
            if (["fullscreen", "workspace", "activewindowv2", "activespecial"].includes(event.name)) Hyprland.refreshToplevels();
            if (event.name === "activespecial") Hyprland.refreshMonitors();
        }
    }
    readonly property var desks: {
        const extra = Hyprland.workspaces.values.map(w => w.id).filter(n => n > 3).sort((a,b) => a-b);
        const current = workspace?.id ?? 1;
        if (current > 3 && !extra.includes(current)) extra.push(current);
        const shown = extra.slice(0, 2);
        if (current > 3 && !shown.includes(current)) shown[1] = current;
        return [1, 2, 3].concat(shown);
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    IdleMonitor {
        id: idle
        timeout: 180
        respectInhibitors: true
        property bool trimmed: false
        onIsIdleChanged: {
            if (!isIdle) {
                saver.stdinEnabled = false;
                return;
            }
            if (PowerProfiles.profile === PowerProfile.Performance || deck.player?.isPlaying) return;
            if (!trimmed) {
                trimmed = true;
                trim.running = true;
            }
            if (!UPower.onBattery && PowerProfiles.profile === PowerProfile.Balanced && !saver.running) {
                saver.stdinEnabled = true;
                saver.running = true;
            }
        }
    }
    Process {
        id: trim
        command: ["/usr/bin/bash", Quickshell.shellPath("idle-trim")]
    }
    // EOF on resume or shell exit releases the temporary hold.
    Process {
        id: saver
        command: ["/usr/bin/powerprofilesctl", "launch", "--profile", "power-saver",
                  "--appid", "phantom-topbar", "--reason", "Desktop idle", "/usr/bin/cat"]
    }
    Connections {
        target: UPower
        function onOnBatteryChanged(): void { saver.stdinEnabled = false; }
    }

    NightSky {
        id: sky
        screen: bar.screen
        visible: deck.visible && deck.motion && deck.failed
    }

    DesktopDeck {
        id: deck
        screen: bar.screen
        now: clock.date
        motion: !UPower.onBattery && !shell.fullscreen
        visible: !shell.compact && !!shell.workspace
            && shell.workspace.toplevels.values.length === 0
            && !Hyprland.focusedMonitor?.lastIpcObject.specialWorkspace?.name
    }

    property string result: ""
    Timer { id: clearResult; interval: 9000; onTriggered: shell.result = "" }
    property int active: 0
    property int waiting: 0
    property bool available: false
    readonly property string status: !available ? "Offline" :
        waiting > 0 ? "Butuh input · " + waiting :
        active > 0 ? "Sedang kerja · " + active : (result || "Idle")
    readonly property color statusColour: !available ? "#939dae" :
        waiting > 0 ? "#f9cf82" : active > 0 ? "#fff5e6" : "#d7c7cc"

    property string remaining: "5h —  /  7d —"
    Process {
        id: allowance
        command: ["/usr/bin/python3", Quickshell.shellPath("limits.py")]
        running: true
        stdout: SplitParser { onRead: line => shell.remaining = line }
    }
    Timer {
        interval: 90000
        running: true
        repeat: true
        onTriggered: allowance.running = true
    }

    CallingCard {
        id: notice
        screen: bar.screen
        blocked: shell.fullscreen
    }

    Process {
        id: monitor
        command: ["/usr/bin/python3", Quickshell.shellPath("status.py")]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const state = JSON.parse(line);
                shell.active = state.active;
                shell.waiting = state.waiting;
                shell.available = state.available;
                if (state.alert && !shell.fullscreen) {
                    notice.flash(state.alert);
                    if (state.alert !== "Sedang kerja")
                        Quickshell.execDetached(["/usr/bin/pw-play", "--volume=0.65", Quickshell.shellPath("spark.wav")]);
                }
                if (state.result) {
                    shell.result = state.result;
                    clearResult.restart();
                } else if (state.active || state.waiting || !state.available) {
                    shell.result = "";
                }
            }
        }
        onExited: (code, status) => {
            shell.available = false;
            retry.restart();
        }
    }

    Timer {
        id: retry
        interval: 5000
        onTriggered: monitor.running = true
    }

    IpcHandler {
        id: controls
        target: "phantomTopbar"
        function toggleCompact(): void {
            shell.compact = !shell.compact;
        }
        function focusDesk(number: int): void {
            if (shell.desks.includes(number))
                Quickshell.execDetached(["hyprctl", "eval",
                    "hl.dispatch(hl.dsp.focus({workspace=" + number + "}))"]);
        }
        function state(): string {
            return JSON.stringify({ available: shell.available, active: shell.active, waiting: shell.waiting, status: shell.status, remaining: shell.remaining, compact: shell.compact, fullscreen: shell.fullscreen, idle: idle.isIdle, saving: saver.running, desktop: deck.visible, sky: sky.visible, videoMs: deck.videoPosition, workspace: shell.workspace?.id, desks: shell.desks, media: deck.hasTrack });
        }
    }

    PanelWindow {
        id: bar
        visible: !shell.fullscreen
        screen: Quickshell.screens.find(s => s.name === "eDP-1") ?? Quickshell.screens[0]
        anchors.top: true

        anchors.left: true
        anchors.right: true
        mask: Region {
            item: panel
            Region { item: switcher.visible ? switcher : panel }
        }
        margins.left: 8
        margins.top: 0
        exclusiveZone: panel.implicitHeight

        implicitHeight: panel.implicitHeight
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        WlrLayershell.namespace: "phantom-topbar"
        WlrLayershell.layer: WlrLayer.Overlay

        Row {
            id: switcher
            visible: !shell.compact && bar.width > 1450 + 120 * (shell.desks.length - 3)
            anchors.right: parent.right
            anchors.rightMargin: 10
            height: 42
            spacing: -6
            Repeater {
                model: shell.desks
                Cutout {
                    id: tab
                    required property int modelData
                    readonly property bool selected: shell.workspace?.id === modelData
                    width: 66; height: 42; slant: 15
                    ink: selected ? "#ec0733" : target.containsMouse ? "#632032" : "#100f13"
                    Text {
                        anchors.centerIn: parent
                        text: String(tab.modelData).padStart(2, "0")
                        color: tab.selected ? "#fff4db" : "#c7bfc4"
                        font.pixelSize: tab.selected ? 22 : 17
                        font.bold: true; font.italic: true
                    }
                    MouseArea {
                        id: target
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: controls.focusDesk(tab.modelData)
                    }
                }
            }
            Cutout {
                width: 128; height: 42; ink: "#fff4db"
                Text {
                    anchors.centerIn: parent
                    text: Qt.formatTime(clock.date, "HH:mm")
                    color: "#100f13"; font.bold: true; font.italic: true; font.pixelSize: 22
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["caelestia", "shell", "ipc", "drawers", "toggle", "dashboard"])
                }
            }
        }

        Item {
            id: panel
            anchors.left: parent.left
            implicitWidth: row.implicitWidth + 44
            implicitHeight: 42

            Canvas {
                anchors.fill: parent
                onPaint: {
                    const c = getContext("2d");
                    function cut(colour, x1, x2, x3, x4, bottom) {
                        c.fillStyle = colour;
                        c.beginPath();
                        c.moveTo(x1, 0);
                        c.lineTo(x2, 0);
                        c.lineTo(x3, bottom);
                        c.lineTo(x4, bottom);
                        c.closePath();
                        c.fill();
                    }
                    cut("#ec0733", 10, width, width-23, 0, height);
                    cut("#100f13", 16, width-12, width-30, 3, height-2);
                    cut("#fff4db", 10, 63, 42, 0, height-2);
                    cut("#ec0733", 10, 56, 38, 0, height-2);
                }
            }
            RowLayout {
                id: row
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Text {
                    Layout.preferredWidth: 41
                    text: shell.compact ? "☆" : "★"
                    rotation: star.containsMouse ? 8 : -10
                    Behavior on rotation { NumberAnimation { duration: 120 } }
                    MouseArea {
                        id: star
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: controls.toggleCompact()
                    }
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: 27
                    color: "#fff4db"
                }
                AppButton {
                    label: "Discord"
                    iconSource: Quickshell.shellPath("icons/discord.svg")
                    onClicked: Quickshell.execDetached([Quickshell.shellPath("phantom-open"), "discord"])
                }
                AppButton {
                    label: "Spotify Desktop"
                    iconSource: Quickshell.shellPath("icons/spotify.svg")
                    onClicked: Quickshell.execDetached([Quickshell.shellPath("phantom-open"), "spotify"])
                }
                AppButton {
                    label: "WhatsApp Web"
                    iconSource: Quickshell.shellPath("icons/whatsapp.svg")
                    onClicked: Quickshell.execDetached([Quickshell.shellPath("phantom-open"), "whatsapp"])
                }
                Rectangle {
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 22
                    Layout.leftMargin: 3
                    Layout.rightMargin: 3
                    color: "#ff2749"
                }
                Button {
                    id: statusButton
                    padding: 4
                    text: shell.status
                    Accessible.name: text
                    onClicked: Quickshell.execDetached([Quickshell.shellPath("phantom-open"), "t3"])
                    background: Rectangle {
                        radius: 3
                        color: statusButton.hovered ? "#981332" : "transparent"
                    }
                    contentItem: RowLayout {
                        spacing: 6
                        Image {
                            Layout.preferredWidth: 22
                            Layout.preferredHeight: 22
                            source: Quickshell.iconPath("com.t3tools.T3Code", "applications-development")
                            sourceSize: Qt.size(48, 48)
                            fillMode: Image.PreserveAspectFit
                        }
                        Column {
                            spacing: 0
                            Text {
                                text: statusButton.text
                                color: shell.statusColour
                                font.pixelSize: 14
                                font.bold: true
                            }
                            Text {
                                text: shell.remaining
                                color: "#ffacb6"
                                font.pixelSize: 12
                                font.bold: true
                            }
                        }
                    }
                }
            }
        }
    }

    component AppButton: Button {
        id: app
        required property string label
        required property string iconSource
        implicitWidth: 38
        implicitHeight: 32
        padding: 4
        Accessible.name: label
        hoverEnabled: true
        background: Rectangle {
            radius: 3
            color: app.down ? "#ed0733" : app.hovered ? "#632032" : "transparent"
            Behavior on color { ColorAnimation { duration: 100 } }
        }
        contentItem: Image {
            source: app.iconSource
            scale: app.down ? 0.92 : app.hovered ? 1.09 : 1
            Behavior on scale { NumberAnimation { duration: 100 } }
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(48, 48)
        }
    }
}

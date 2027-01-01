import QtQuick
import QtMultimedia
import Quickshell

Item {
    id: root
    signal unavailable()
    readonly property int position: player.position
    VideoOutput {
        id: output
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        visible: player.hasVideo && player.playbackState === MediaPlayer.PlayingState
    }
    MediaPlayer {
        id: player
        source: Qt.resolvedUrl("night-express.mp4")
        videoOutput: output
        loops: MediaPlayer.Infinite
        autoPlay: true
        onErrorOccurred: (error, message) => {
            console.warn("Night Express:", message);
            root.unavailable();
        }
    }
}

// DHB-OS splash: graphite black, silver falcon, deep-red progress.
// Our own, not KDE stock, not WhiteSur/Apple (his call 2026-12-19).
import QtQuick 2.15

Rectangle {
    id: root
    color: "#0b0b0d"

    property int stage

    Image {
        id: falcon
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -40
        width: 220
        height: 220
        fillMode: Image.PreserveAspectFit
        source: "file:///usr/share/pixmaps/dhb-falcon.png"
        opacity: 0
        Behavior on opacity { NumberAnimation { duration: 600 } }
    }

    Text {
        anchors.top: falcon.bottom
        anchors.topMargin: 18
        anchors.horizontalCenter: parent.horizontalCenter
        text: "DHB-OS"
        color: "#f4f4f5"
        font.pixelSize: 28
        font.weight: Font.Light
        font.letterSpacing: 6
    }

    Rectangle {
        id: track
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 90
        anchors.horizontalCenter: parent.horizontalCenter
        width: 260
        height: 3
        radius: 2
        color: "#26272b"

        Rectangle {
            height: parent.height
            radius: 2
            color: "#a6192e"
            width: track.width * Math.min(1, root.stage / 6)
            Behavior on width { NumberAnimation { duration: 300 } }
        }
    }

    onStageChanged: {
        if (stage >= 1)
            falcon.opacity = 1
    }
}

import QtQuick 2.15
import io.calamares.core 1.0
import io.calamares.ui 1.0

// DHB-OS installer navigation (Phase B, approved mock 2026-12-18).
// Quit left; Back (graphite) + Next (deep red) right, labels and
// enabled state come from ViewManager so translations and the
// install/finish wording stay Calamares' own. Height is capped
// at 64px by Calamares.
Rectangle {
    id: root
    height: 64
    color: "#17181B"
    LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    Rectangle {
        anchors.top: parent.top
        width: parent.width
        height: 1
        color: "#26272C"
    }

    component NavButton: Rectangle {
        property string label: ""
        property bool primary: false
        property bool buttonEnabled: true
        signal clicked()
        width: Math.max(96, labelText.implicitWidth + 44)
        height: 40
        radius: 8
        opacity: buttonEnabled ? 1.0 : 0.38
        color: primary ? "#A6192E" : "#26272C"
        border.width: primary ? 0 : 1
        border.color: "#33343A"
        Text {
            id: labelText
            anchors.centerIn: parent
            text: parent.label
            color: parent.primary ? "#FFFFFF" : "#C7C9CC"
            font.pixelSize: 14
            font.bold: parent.primary
        }
        MouseArea {
            anchors.fill: parent
            enabled: parent.buttonEnabled
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    NavButton {
        anchors.left: parent.left
        anchors.leftMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        label: (ViewManager.quitLabel || "Cancel").replace(/&/g, "")
        buttonEnabled: ViewManager.quitEnabled
        visible: ViewManager.quitVisible
        onClicked: ViewManager.quit()
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 24
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        visible: ViewManager.backAndNextVisible
        NavButton {
            label: (ViewManager.backLabel || "Back").replace(/&/g, "")
            buttonEnabled: ViewManager.backEnabled
            onClicked: ViewManager.back()
        }
        NavButton {
            label: (ViewManager.nextLabel || "Next").replace(/&/g, "")
            primary: true
            buttonEnabled: ViewManager.nextEnabled
            onClicked: ViewManager.next()
        }
    }
}

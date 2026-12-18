import QtQuick 2.15
import io.calamares.core 1.0
import io.calamares.ui 1.0

// DHB-OS installer sidebar (Phase B, approved mock 2026-12-18).
// Graphite #141518 panel, silver falcon, step list with deep-red
// current marker + edge, EN/AR footer. No slogan.
// Calamares fixes the sidebar width (~190px max), so this is
// designed compact; the mock sidebar is proportionally wider.
Rectangle {
    id: root
    color: "#141518"
    // Mirror for Arabic (RTL) locales.
    LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    // Hairline separating sidebar from the page area.
    Rectangle {
        anchors.right: parent.right
        width: 1
        height: parent.height
        color: "#26272C"
    }

    Column {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 0

        Image {
            source: "logo.png"
            width: 84
            height: 65
            fillMode: Image.PreserveAspectFit
            smooth: true
        }
        Text {
            text: "DHB-OS"
            color: "#F4F4F5"
            font.pixelSize: 15
            font.bold: true
            font.letterSpacing: 5
            topPadding: 14
        }

        Item { width: 1; height: 34 }

        ListView {
            id: steps
            width: parent.width
            height: contentHeight
            interactive: false
            model: ViewManager
            delegate: Item {
                width: steps.width
                height: 40
                property bool current: index === ViewManager.currentStepIndex
                property bool done: index < ViewManager.currentStepIndex

                // Deep-red active edge (mock language-row edge).
                Rectangle {
                    anchors.left: parent.left
                    anchors.leftMargin: -24
                    width: 3
                    height: parent.height
                    color: "#A6192E"
                    visible: current
                }
                // Current: filled red dot. Done: silver dot.
                // Upcoming: numbered ring.
                Rectangle {
                    id: marker
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    radius: 11
                    color: current ? "#A6192E" : "transparent"
                    border.width: current ? 0 : 1
                    border.color: done ? "#C7C9CC" : "#33343A"
                    Rectangle {
                        anchors.centerIn: parent
                        width: 7
                        height: 7
                        radius: 3.5
                        color: current ? "#FFFFFF" : "#C7C9CC"
                        visible: current || done
                    }
                    Text {
                        anchors.centerIn: parent
                        text: index + 1
                        color: "#8A8D91"
                        font.pixelSize: 10
                        visible: !current && !done
                    }
                }
                Text {
                    anchors.left: marker.right
                    anchors.leftMargin: 12
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: model.display
                    color: current ? "#F4F4F5" : (done ? "#C7C9CC" : "#6E7176")
                    font.pixelSize: 13
                    font.bold: current
                    elide: Text.ElideRight
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: "#1E1F23"
                }
            }
        }
    }

    // Footer: languages are first-class, stated where always visible.
    Column {
        anchors.left: parent.left
        anchors.leftMargin: 24
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        spacing: 4
        Text {
            text: "English · العربية"
            color: "#8A8D91"
            font.pixelSize: 12
        }
        Text {
            text: "INSTALLER"
            color: "#55585E"
            font.pixelSize: 10
            font.letterSpacing: 2
        }
    }
}

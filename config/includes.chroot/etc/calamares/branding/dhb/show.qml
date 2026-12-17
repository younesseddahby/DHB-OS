import QtQuick 2.15
import calamares.slideshow 1.0

// DHB-OS installer slideshow. Locked identity: graphite #111214,
// silver #C7C9CC, off-white #F4F4F5, deep red #A6192E. No slogan.
Presentation {
    id: presentation

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#111214"
            Column {
                anchors.centerIn: parent
                spacing: 14
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: "logo.png"
                    width: 220
                    height: 160
                    fillMode: Image.PreserveAspectFit
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "D H B   O S"
                    color: "#F4F4F5"
                    font.pixelSize: 40
                    font.bold: true
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#111214"
            Column {
                anchors.centerIn: parent
                spacing: 12
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Only the essentials are installed."
                    color: "#F4F4F5"
                    font.pixelSize: 28
                    font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "At first boot, DHB Welcome offers optional bundles.\nPick what you need, skip the rest."
                    color: "#C7C9CC"
                    font.pixelSize: 18
                    horizontalAlignment: Text.AlignHCenter
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 120
                    height: 3
                    color: "#A6192E"
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#111214"
            Column {
                anchors.centerIn: parent
                spacing: 12
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Security updates are automatic."
                    color: "#F4F4F5"
                    font.pixelSize: 28
                    font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Everything else updates when you decide,\nfrom Discover."
                    color: "#C7C9CC"
                    font.pixelSize: 18
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }

    Timer {
        interval: 6000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }
}

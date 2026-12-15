import QtQuick 2.15
import calamares.slideshow 1.0

// DHB-OS installer slideshow placeholder. Real branding lands in v0.2.
Presentation {
    id: presentation

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#101418"

            Column {
                anchors.centerIn: parent
                spacing: 12

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "DHB-OS"
                    color: "#f5f3ec"
                    font.pixelSize: 44
                    font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Light and tight. Nothing you didn't ask for."
                    color: "#2dd4bf"
                    font.pixelSize: 18
                }
            }
        }
    }

    Timer {
        interval: 1000
        running: presentation.activatedInCalamares
        repeat: false
        onTriggered: presentation.goToNextSlide()
    }
}

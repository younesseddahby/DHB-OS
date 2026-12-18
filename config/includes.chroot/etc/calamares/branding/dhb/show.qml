import QtQuick 2.15
import calamares.slideshow 1.0

// DHB-OS installer slideshow (Phase B, approved mock 2026-12-18):
// desert-night full-bleed, falcon + wordmark top-left, one short
// line bottom-left, slide dots. No slogan. EN headline with an
// Arabic line under it (EN/AR first-class).
// The wallpaper is the shipped default already in the live image
// (/usr/share/wallpapers/dhb/), not a second copy in branding;
// the graphite rectangle behind it is the fallback if it is absent.
// Calamares draws its own progress bar + status under the
// slideshow (styled thin deep-red in stylesheet.qss); the mock's
// integrated 42% bar cannot live inside slideshow QML.
Presentation {
    id: presentation

    // Shared full-bleed backdrop for every slide.
    component Backdrop: Item {
        anchors.fill: parent
        Rectangle { anchors.fill: parent; color: "#111214" }
        Image {
            anchors.fill: parent
            source: "file:///usr/share/wallpapers/dhb/wallpaper-desert-night.jpg"
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
        // Bottom shade so text stays readable (mock gradient).
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.height * 0.45
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#000A0B0E" }
                GradientStop { position: 1.0; color: "#C70A0B0E" }
            }
        }
        Row {
            // Mirror to top-right for Arabic (RTL) installer locales.
            LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
            LayoutMirroring.childrenInherit: true
            anchors.left: parent.left
            anchors.leftMargin: 40
            anchors.top: parent.top
            anchors.topMargin: 30
            spacing: 14
            Image {
                source: "logo.png"
                width: 52
                height: 40
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "DHB-OS"
                color: "#F4F4F5"
                font.pixelSize: 15
                font.bold: true
                font.letterSpacing: 5
            }
        }
    }

    component SlideText: Column {
        property string headline: ""
        property string subline: ""
        property string arabic: ""
        property int dotIndex: 0
        // Mirror to bottom-right for Arabic (RTL) installer locales;
        // the bilingual EN/AR lines stay, alignment follows direction.
        LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
        LayoutMirroring.childrenInherit: true
        anchors.left: parent.left
        anchors.leftMargin: 40
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 44
        spacing: 10
        Text {
            text: headline
            color: "#F4F4F5"
            font.pixelSize: 30
            font.bold: true
        }
        Text {
            text: subline
            color: "#C7C9CC"
            font.pixelSize: 15
        }
        Text {
            text: arabic
            color: "#C7C9CC"
            font.pixelSize: 15
        }
        Item { width: 1; height: 8 }
        Row {
            spacing: 7
            Repeater {
                model: 3
                Rectangle {
                    width: 22
                    height: 3
                    radius: 1.5
                    color: index === dotIndex ? "#F4F4F5" : "#66F4F4F5"
                }
            }
        }
    }

    Slide {
        Backdrop {}
        SlideText {
            dotIndex: 0
            headline: "Only the essentials are installed."
            subline: "Office, media and the rest wait in Welcome — you choose, nothing is forced."
            arabic: "يُثبَّت الأساسي فقط، والباقي باختيارك."
        }
    }

    Slide {
        Backdrop {}
        SlideText {
            dotIndex: 1
            headline: "Security updates are automatic."
            subline: "Everything else updates when you decide, from Discover."
            arabic: "تحديثات الأمان تلقائية، والباقي بقرارك."
        }
    }

    Slide {
        Backdrop {}
        SlideText {
            dotIndex: 2
            headline: "English · العربية"
            subline: "Arabic keyboard layout and right-to-left interface are fully supported."
            arabic: "لوحة المفاتيح العربية والواجهة من اليمين إلى اليسار مدعومة بالكامل."
        }
    }

    Timer {
        interval: 6000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }
}

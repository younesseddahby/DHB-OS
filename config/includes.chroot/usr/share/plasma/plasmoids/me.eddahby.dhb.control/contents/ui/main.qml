/*
 * DHB-OS control center plasmoid (Phase C, mock2-control).
 *
 * Top-bar chevron opening the approved control panel: greeting +
 * battery, brightness/volume sliders, media card, RAM/CPU/network
 * stats, Network/Bluetooth tiles, Screenshot/Night/DND/Settings
 * quick buttons. Graphite #111214 surfaces, silver #C7C9CC text,
 * deep red #A6192E accent only. No slogan.
 *
 * Backends (all already in the core install, zero new packages):
 * state comes from contents/code/probe.sh, run through the
 * plasma5support executable engine only while the popup is open
 * (plus once at load for the greeting). The probe talks to UPower,
 * PowerDevil, MPRIS and KWin over D-Bus via busctl, PipeWire via
 * wpctl, NetworkManager via nmcli, bluez via bluetoothctl, and
 * reads /proc for RAM/CPU/network. Actions reuse the same tools.
 * Do Not Disturb uses org.kde.notificationmanager Settings, the
 * same object the notifications applet writes.
 *
 * Degradation: absent hardware reports absent values and its UI
 * hides or disables itself -- no battery line, no brightness
 * slider, no Bluetooth tile, Ethernet-only network tile. Nothing
 * here logs or retries in a loop when a daemon is missing.
 *
 * EN/AR: strings live in the table below (no compiled gettext
 * catalog to ship or go stale); Arabic locale mirrors the whole
 * layout RTL. Western digits in both languages, as is standard
 * in Morocco.
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.notificationmanager as NotificationManager

PlasmoidItem {
    id: root

    // ---- Identity palette (locked) ----
    readonly property color graphite: "#111214"
    readonly property color tileBg: "#1E1F23"
    readonly property color tileBorder: "#21C7C9CC" // silver, 13%
    readonly property color circleBg: "#2A2B30"
    readonly property color trackBg: "#2C2D32"
    readonly property color silver: "#C7C9CC"
    readonly property color offWhite: "#F4F4F5"
    readonly property color muted: "#8A8D91"
    readonly property color accent: "#A6192E"

    // ---- Locale / strings ----
    readonly property bool rtl: Qt.locale().name.indexOf("ar") === 0
    readonly property var strings: ({
        "en": {
            "title": "Control Center", "hi": "Hi %1", "hiThere": "Hi there",
            "charging": "Charging", "discharging": "On battery",
            "full": "Fully charged", "empty": "Battery empty",
            "nowPlaying": "Now playing", "nothingPlaying": "Nothing playing",
            "ram": "RAM Usage", "cpu": "CPU Usage", "network": "Network",
            "connected": "Connected", "disconnected": "Disconnected",
            "wired": "Wired", "wifiOff": "Wi-Fi off",
            "bluetooth": "Bluetooth", "on": "On", "off": "Off",
            "screenshot": "Screenshot", "night": "Night",
            "dnd": "DND", "settings": "Settings",
            "brightness": "Brightness", "volume": "Volume", "muted": "Muted"
        },
        "ar": {
            "title": "مركز التحكم", "hi": "مرحباً %1", "hiThere": "مرحباً",
            "charging": "جارٍ الشحن", "discharging": "على البطارية",
            "full": "اكتمل الشحن", "empty": "البطارية فارغة",
            "nowPlaying": "يُشغَّل الآن", "nothingPlaying": "لا شيء يُشغَّل",
            "ram": "استخدام الذاكرة", "cpu": "استخدام المعالج", "network": "الشبكة",
            "connected": "متصل", "disconnected": "غير متصل",
            "wired": "سلكي", "wifiOff": "Wi-Fi معطّل",
            "bluetooth": "البلوتوث", "on": "مفعّل", "off": "معطّل",
            "screenshot": "لقطة شاشة", "night": "الوضع الليلي",
            "dnd": "عدم الإزعاج", "settings": "الإعدادات",
            "brightness": "السطوع", "volume": "الصوت", "muted": "صامت"
        }
    })
    function tr(key) {
        var table = strings[rtl ? "ar" : "en"];
        return table[key] !== undefined ? table[key] : key;
    }

    // ---- State (filled by the probe; defaults = absent) ----
    property string displayName: ""
    property bool battPresent: false
    property int battPct: -1
    property string battState: "unknown"
    property int brightPct: -1
    property int brightMax: -1
    property int volPct: -1
    property bool volMuted: false
    property int memPct: -1
    property int cpuPct: -1
    property string netRate: "—"
    property bool netPresent: false
    property bool netConnected: false
    property string netType: "none"
    property string netName: ""
    property bool wifiPresent: false
    property bool wifiOn: false
    property bool btPresent: false
    property bool btOn: false
    property bool nightAvail: false
    property bool nightOn: false
    property string mediaPlayer: ""
    property string mediaStatus: ""
    property string mediaTitle: ""
    property string mediaArtist: ""

    property var prevSample: null // {cpuTotal, cpuIdle, rx, tx, time}
    property int execCounter: 0

    Plasmoid.title: tr("title")
    Plasmoid.icon: "configure"
    toolTipMainText: tr("title")

    readonly property string probePath: {
        var url = Qt.resolvedUrl("../code/probe.sh").toString();
        return url.indexOf("file://") === 0 ? url.substring(7) : url;
    }

    function exec(cmd) {
        // Unique suffix so repeating the same action is never
        // swallowed as an already-connected source.
        execCounter += 1;
        executable.connectSource(cmd + " #dhb" + execCounter);
    }
    function refresh() {
        executable.connectSource("sh '" + probePath + "'");
    }
    function refreshSoon() {
        refreshTimer.restart();
    }

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            disconnectSource(source);
            if (source.indexOf("probe.sh") >= 0 && data["stdout"]) {
                root.applyProbe(data["stdout"]);
            }
        }
    }

    Timer {
        id: refreshTimer
        interval: 450
        onTriggered: root.refresh()
    }
    Timer {
        interval: 2000
        repeat: true
        running: root.expanded
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
    Component.onCompleted: refresh()

    function applyProbe(out) {
        var kv = {};
        var lines = out.split("\n");
        for (var i = 0; i < lines.length; i++) {
            var eq = lines[i].indexOf("=");
            if (eq > 0) {
                kv[lines[i].substring(0, eq)] = lines[i].substring(eq + 1);
            }
        }
        function num(key, fallback) {
            var v = parseFloat(kv[key]);
            return isNaN(v) ? fallback : v;
        }
        // Empty display_name = generic account (live/root/...):
        // greeting falls back to "Hi there", never a fake name.
        if (kv["display_name"] !== undefined)
            displayName = kv["display_name"];
        battPresent = kv["batt_present"] === "1";
        battPct = num("batt_pct", -1);
        battState = kv["batt_state"] || "unknown";
        brightPct = num("bright_pct", -1);
        brightMax = num("bright_max", -1);
        volPct = num("vol_pct", -1);
        volMuted = kv["vol_muted"] === "1";
        memPct = num("mem_pct", -1);
        netPresent = kv["net_present"] === "1";
        netConnected = kv["net_connected"] === "1";
        netType = kv["net_type"] || "none";
        netName = kv["net_name"] || "";
        wifiPresent = kv["wifi_present"] === "1";
        wifiOn = kv["wifi_on"] === "1";
        btPresent = kv["bt_present"] === "1";
        btOn = kv["bt_on"] === "1";
        nightAvail = kv["night_avail"] === "1";
        nightOn = kv["night_on"] === "1";
        mediaPlayer = kv["media_player"] || "";
        mediaStatus = kv["media_status"] || "";
        parseMedia(kv["media_json"] || "", kv["media_identity"] || "");

        // CPU % and network rate from counter deltas.
        var now = Date.now();
        var sample = {
            cpuTotal: num("cpu_total", 0), cpuIdle: num("cpu_idle", 0),
            rx: num("net_rx", 0), tx: num("net_tx", 0), time: now
        };
        if (prevSample && sample.cpuTotal > prevSample.cpuTotal) {
            var dTotal = sample.cpuTotal - prevSample.cpuTotal;
            var dIdle = sample.cpuIdle - prevSample.cpuIdle;
            cpuPct = Math.max(0, Math.min(100,
                Math.round((1 - dIdle / dTotal) * 100)));
            var dt = (now - prevSample.time) / 1000;
            if (dt > 0) {
                var rate = (Math.max(0, sample.rx - prevSample.rx)
                    + Math.max(0, sample.tx - prevSample.tx)) / dt;
                netRate = formatRate(rate);
            }
        }
        prevSample = sample;
    }

    function formatRate(bytesPerSec) {
        if (bytesPerSec < 1024) {
            return bytesPerSec.toFixed(1) + " B/s";
        } else if (bytesPerSec < 1024 * 1024) {
            return (bytesPerSec / 1024).toFixed(1) + " KiB/s";
        }
        return (bytesPerSec / (1024 * 1024)).toFixed(1) + " MiB/s";
    }

    // busctl --json=short wraps variants as {type, data}; dict
    // entries arrive as [key, {type, data}] pairs. Walk the tree
    // defensively: any shape we do not recognise just yields "".
    function findMetadata(node, key) {
        if (Array.isArray(node)) {
            if (node.length === 2 && node[0] === key
                    && node[1] !== null && typeof node[1] === "object"
                    && node[1].data !== undefined) {
                var d = node[1].data;
                return Array.isArray(d) ? d.join(", ") : String(d);
            }
            for (var i = 0; i < node.length; i++) {
                var hit = findMetadata(node[i], key);
                if (hit !== "") {
                    return hit;
                }
            }
        } else if (node !== null && typeof node === "object") {
            for (var k in node) {
                var found = findMetadata(node[k], key);
                if (found !== "") {
                    return found;
                }
            }
        }
        return "";
    }
    function parseMedia(json, identity) {
        mediaTitle = "";
        mediaArtist = "";
        if (json) {
            try {
                var parsed = JSON.parse(json);
                mediaTitle = findMetadata(parsed, "xesam:title");
                mediaArtist = findMetadata(parsed, "xesam:artist");
            } catch (e) {
                // Unparseable metadata: fall through to identity.
            }
        }
        if (mediaTitle === "" && mediaPlayer !== "") {
            mediaTitle = identity;
        }
    }

    // ---- Actions (same core tools as the probe) ----
    function setBrightness(pct) {
        if (brightMax <= 0) {
            return;
        }
        var raw = Math.max(1, Math.round(pct / 100 * brightMax));
        var base = "busctl --user call org.kde.Solid.PowerManagement "
            + "/org/kde/Solid/PowerManagement/Actions/BrightnessControl "
            + "org.kde.Solid.PowerManagement.Actions.BrightnessControl ";
        exec(base + "setBrightnessSilent i " + raw
            + " 2>/dev/null || " + base + "setBrightness i " + raw);
        brightPct = Math.round(pct);
    }
    function setVolume(pct) {
        var frac = Math.max(0, Math.min(100, pct)) / 100;
        exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ " + frac.toFixed(2)
            + (pct > 0 ? " && wpctl set-mute @DEFAULT_AUDIO_SINK@ 0" : ""));
        volPct = Math.round(pct);
        if (pct > 0) {
            volMuted = false;
        }
    }
    function mediaAction(action) {
        // Player name comes from the bus; validate before it ever
        // reaches a shell string.
        if (!/^org\.mpris\.MediaPlayer2\.[A-Za-z0-9_.-]+$/.test(mediaPlayer)) {
            return;
        }
        exec("busctl --user call " + mediaPlayer
            + " /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player "
            + action);
        refreshSoon();
    }
    function toggleWifi() {
        exec("nmcli radio wifi " + (wifiOn ? "off" : "on"));
        wifiOn = !wifiOn;
        refreshSoon();
    }
    function toggleBluetooth() {
        exec("bluetoothctl power " + (btOn ? "off" : "on"));
        btOn = !btOn;
        refreshSoon();
    }
    function toggleNight() {
        if (!nightAvail) {
            return;
        }
        // Turning on pins Mode=Constant so it warms now instead of
        // waiting for a schedule; turning off only clears Active,
        // leaving the user's schedule settings intact.
        var cmd = nightOn
            ? "kwriteconfig6 --file kwinrc --group NightColor --key Active false"
            : "kwriteconfig6 --file kwinrc --group NightColor --key Active true"
                + " && kwriteconfig6 --file kwinrc --group NightColor --key Mode Constant";
        exec(cmd + " && busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure");
        nightOn = !nightOn;
        refreshSoon();
    }
    function openSettings() {
        root.expanded = false;
        exec("systemsettings");
    }
    function openPowerMenu() {
        root.expanded = false;
        exec("busctl --user call org.kde.LogoutPrompt /LogoutPrompt "
            + "org.kde.LogoutPrompt promptAll");
    }
    function takeScreenshot() {
        root.expanded = false;
        // Small delay so the popup is gone from the capture.
        exec("sleep 0.35 && spectacle --region");
    }

    // Do Not Disturb: the notification manager's own settings
    // object, exactly what the notifications applet toggles.
    NotificationManager.Settings {
        id: notificationSettings
    }
    readonly property bool dndOn: {
        var until = notificationSettings.notificationsInhibitedUntil;
        return until !== undefined && until !== null
            && !isNaN(until.getTime()) && Date.now() < until.getTime();
    }
    function toggleDnd() {
        try {
            if (dndOn) {
                notificationSettings.notificationsInhibitedUntil = undefined;
                notificationSettings.revokeApplicationInhibitions();
            } else {
                var until = new Date();
                until.setFullYear(until.getFullYear() + 1);
                notificationSettings.notificationsInhibitedUntil = until;
            }
            notificationSettings.save();
        } catch (e) {
            // Settings backend unavailable: button stays inert
            // rather than breaking the panel.
        }
    }

    // ---- Compact representation: the tray-end chevron ----
    compactRepresentation: MouseArea {
        implicitWidth: Kirigami.Units.iconSizes.smallMedium
            + Kirigami.Units.smallSpacing * 2
        implicitHeight: Kirigami.Units.iconSizes.smallMedium
        Layout.minimumWidth: implicitWidth
        Layout.preferredWidth: implicitWidth
        Layout.fillHeight: true
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.smallMedium
            height: width
            source: "go-down"
            color: root.silver
            opacity: parent.containsMouse ? 1.0 : 0.85
        }
    }

    // ---- Building blocks (mock2-control geometry) ----

    component CircleIcon: Rectangle {
        property string icon: ""
        property bool active: false
        property int diameter: 48
        width: diameter
        height: diameter
        radius: diameter / 2
        color: active ? root.accent : root.circleBg
        Kirigami.Icon {
            anchors.centerIn: parent
            width: parent.diameter * 0.48
            height: width
            source: parent.icon
            color: parent.active ? "#FFFFFF" : root.silver
        }
    }

    component Tile: Rectangle {
        property string icon: ""
        property string title: ""
        property string subtitle: ""
        property bool active: false
        property bool clickable: false
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: 84
        radius: 14
        color: root.tileBg
        border.width: 1
        border.color: root.tileBorder
        RowLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 16
            CircleIcon { icon: parent.parent.icon; active: parent.parent.active }
            ColumnLayout {
                spacing: 2
                PlasmaComponents3.Label {
                    text: parent.parent.parent.title
                    color: root.offWhite
                    font.pointSize: 12
                    font.weight: Font.DemiBold
                }
                PlasmaComponents3.Label {
                    text: parent.parent.parent.subtitle
                    color: root.muted
                    font.pointSize: 10
                    elide: Text.ElideRight
                    Layout.maximumWidth: 220
                }
            }
            Item { Layout.fillWidth: true }
        }
        MouseArea {
            anchors.fill: parent
            enabled: parent.clickable
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    component StatRow: RowLayout {
        property string icon: ""
        property string title: ""
        property string value: "—"
        spacing: 16
        CircleIcon { icon: parent.icon; diameter: 42 }
        ColumnLayout {
            spacing: 2
            PlasmaComponents3.Label {
                text: parent.parent.title
                color: root.offWhite
                font.pointSize: 12
                font.weight: Font.DemiBold
            }
            PlasmaComponents3.Label {
                text: parent.parent.value
                color: root.muted
                font.pointSize: 10
            }
        }
        Item { Layout.fillWidth: true }
    }

    component QuickButton: Rectangle {
        property string icon: ""
        property string label: ""
        property bool active: false
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: 86
        radius: 14
        color: root.tileBg
        border.width: 1
        border.color: active ? root.accent : root.tileBorder
        ColumnLayout {
            anchors.centerIn: parent
            spacing: 10
            Kirigami.Icon {
                Layout.alignment: Qt.AlignHCenter
                width: 23
                height: 23
                source: parent.parent.icon
                color: parent.parent.active ? root.offWhite : root.silver
            }
            PlasmaComponents3.Label {
                Layout.alignment: Qt.AlignHCenter
                text: parent.parent.label
                color: parent.parent.active ? root.offWhite : root.silver
                font.pointSize: 10.5
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }

    component ControlSlider: RowLayout {
        id: sliderRow
        property string icon: ""
        property int value: -1 // percent, -1 = absent
        signal applied(int pct)
        spacing: 16
        // Follow probe updates only while the user is not
        // dragging, so polling never fights the thumb.
        onValueChanged: {
            if (slider && !slider.pressed) {
                slider.value = Math.max(0, value);
            }
        }
        Kirigami.Icon {
            width: 21
            height: 21
            source: sliderRow.icon
            color: root.silver
        }
        QQC2.Slider {
            id: slider
            Layout.fillWidth: true
            from: 0
            to: 100
            stepSize: 1
            Component.onCompleted: value = Math.max(0, sliderRow.value)
            onMoved: throttle.restart()
            onPressedChanged: {
                if (!pressed) {
                    throttle.restart();
                }
            }
            Timer {
                id: throttle
                interval: 120
                onTriggered: sliderRow.applied(Math.round(slider.value))
            }
            background: Rectangle {
                x: slider.leftPadding
                y: slider.topPadding + slider.availableHeight / 2 - height / 2
                width: slider.availableWidth
                height: 5
                radius: 3
                color: root.trackBg
                Rectangle {
                    width: slider.visualPosition * parent.width
                    height: parent.height
                    radius: 3
                    color: root.accent
                }
            }
            handle: Rectangle {
                x: slider.leftPadding
                    + slider.visualPosition * (slider.availableWidth - width)
                y: slider.topPadding + slider.availableHeight / 2 - height / 2
                width: 19
                height: 19
                radius: 10
                color: root.offWhite
            }
        }
    }

    // ---- Full representation: the control panel ----
    fullRepresentation: Item {
        Layout.preferredWidth: 660
        Layout.minimumWidth: 560
        Layout.preferredHeight: panel.implicitHeight + 44
        LayoutMirroring.enabled: root.rtl
        LayoutMirroring.childrenInherit: true

        ColumnLayout {
            id: panel
            anchors.fill: parent
            anchors.margins: 22
            spacing: 14

            // Greeting + sliders | media card
            RowLayout {
                spacing: 20
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    RowLayout {
                        spacing: 16
                        Rectangle {
                            width: 56
                            height: 56
                            radius: 28
                            color: "#232429"
                            border.width: 1
                            border.color: "#40C7C9CC"
                            PlasmaComponents3.Label {
                                anchors.centerIn: parent
                                text: root.displayName.length > 0
                                    ? root.displayName.charAt(0).toUpperCase() : "D"
                                color: root.silver
                                font.pointSize: 16
                                font.weight: Font.DemiBold
                            }
                        }
                        ColumnLayout {
                            spacing: 3
                            RowLayout {
                                spacing: 12
                                PlasmaComponents3.Label {
                                    text: root.displayName.length > 0
                                        ? root.tr("hi").arg(root.displayName)
                                        : root.tr("hiThere")
                                    color: root.offWhite
                                    font.pointSize: 15
                                    font.weight: Font.DemiBold
                                }
                                Kirigami.Icon {
                                    width: 19
                                    height: 19
                                    source: "system-shutdown"
                                    color: root.silver
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.openPowerMenu()
                                    }
                                }
                            }
                            PlasmaComponents3.Label {
                                visible: root.battPresent && root.battPct >= 0
                                text: root.battPct + "% · " + root.tr(
                                    root.battState === "charging" ? "charging"
                                    : root.battState === "full" ? "full"
                                    : root.battState === "empty" ? "empty"
                                    : "discharging")
                                color: root.muted
                                font.pointSize: 11
                            }
                        }
                    }
                    Item { implicitHeight: 18 }
                    ControlSlider {
                        Layout.fillWidth: true
                        visible: root.brightPct >= 0
                        icon: "brightness-high"
                        value: root.brightPct
                        onApplied: function (pct) { root.setBrightness(pct); }
                    }
                    Item {
                        implicitHeight: 14
                        visible: root.brightPct >= 0
                    }
                    ControlSlider {
                        Layout.fillWidth: true
                        visible: root.volPct >= 0
                        icon: root.volMuted ? "audio-volume-muted"
                                             : "audio-volume-high"
                        value: root.volMuted ? 0 : root.volPct
                        onApplied: function (pct) { root.setVolume(pct); }
                    }
                }

                // Media card
                Rectangle {
                    Layout.preferredWidth: 262
                    Layout.fillHeight: true
                    radius: 14
                    color: root.tileBg
                    border.width: 1
                    border.color: root.tileBorder
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 5
                        PlasmaComponents3.Label {
                            text: root.tr("nowPlaying")
                            color: root.muted
                            font.pointSize: 11
                        }
                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            text: root.mediaPlayer !== "" && root.mediaTitle !== ""
                                ? root.mediaTitle : root.tr("nothingPlaying")
                            color: root.offWhite
                            font.pointSize: 12.5
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            visible: root.mediaArtist !== ""
                            text: root.mediaArtist
                            color: root.muted
                            font.pointSize: 10.5
                            elide: Text.ElideRight
                        }
                        Item { Layout.fillHeight: true }
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 34
                            Kirigami.Icon {
                                width: 26; height: 26
                                source: "media-skip-backward"
                                color: root.silver
                                opacity: root.mediaPlayer !== "" ? 1.0 : 0.35
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: root.mediaPlayer !== ""
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.mediaAction("Previous")
                                }
                            }
                            Kirigami.Icon {
                                width: 26; height: 26
                                source: root.mediaStatus === "Playing"
                                    ? "media-playback-pause"
                                    : "media-playback-start"
                                color: root.silver
                                opacity: root.mediaPlayer !== "" ? 1.0 : 0.35
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: root.mediaPlayer !== ""
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.mediaAction("PlayPause")
                                }
                            }
                            Kirigami.Icon {
                                width: 26; height: 26
                                source: "media-skip-forward"
                                color: root.silver
                                opacity: root.mediaPlayer !== "" ? 1.0 : 0.35
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: root.mediaPlayer !== ""
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.mediaAction("Next")
                                }
                            }
                        }
                    }
                }
            }

            // Stats card | Network + Bluetooth tiles
            RowLayout {
                spacing: 14
                Rectangle {
                    Layout.fillWidth: true
                    radius: 14
                    color: root.tileBg
                    border.width: 1
                    border.color: root.tileBorder
                    implicitHeight: stats.implicitHeight + 16
                    ColumnLayout {
                        id: stats
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        anchors.topMargin: 8
                        anchors.bottomMargin: 8
                        spacing: 0
                        StatRow {
                            Layout.fillWidth: true
                            Layout.topMargin: 11
                            Layout.bottomMargin: 11
                            icon: "memory"
                            title: root.tr("ram")
                            value: root.memPct >= 0 ? root.memPct + "%" : "—"
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: "#12C7C9CC"
                        }
                        StatRow {
                            Layout.fillWidth: true
                            Layout.topMargin: 11
                            Layout.bottomMargin: 11
                            icon: "cpu"
                            title: root.tr("cpu")
                            value: root.cpuPct >= 0 ? root.cpuPct + "%" : "—"
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: "#12C7C9CC"
                        }
                        StatRow {
                            Layout.fillWidth: true
                            Layout.topMargin: 11
                            Layout.bottomMargin: 11
                            icon: "globe"
                            title: root.tr("network")
                            value: root.netRate
                        }
                    }
                }
                ColumnLayout {
                    Layout.preferredWidth: 262
                    spacing: 14
                    visible: root.netPresent || root.btPresent
                    Tile {
                        visible: root.netPresent
                        icon: root.netType === "ethernet"
                            ? "network-wired" : "network-wireless"
                        title: root.tr("network")
                        active: root.netConnected
                        clickable: true
                        subtitle: !root.netConnected
                            ? (root.wifiPresent && !root.wifiOn
                                ? root.tr("wifiOff") : root.tr("disconnected"))
                            : root.netName !== "" ? root.netName
                            : root.netType === "ethernet" ? root.tr("wired")
                            : root.tr("connected")
                        onClicked: {
                            if (root.wifiPresent) {
                                root.toggleWifi();
                            } else {
                                root.expanded = false;
                                root.exec("systemsettings kcm_networkmanagement");
                            }
                        }
                    }
                    Tile {
                        visible: root.btPresent
                        icon: "network-bluetooth"
                        title: root.tr("bluetooth")
                        subtitle: root.tr(root.btOn ? "on" : "off")
                        active: root.btOn
                        clickable: true
                        onClicked: root.toggleBluetooth()
                    }
                    Item { Layout.fillHeight: true }
                }
            }

            // Quick buttons. The mock's "Light" is Settings here:
            // a light/dark toggle would rewrite kdeglobals and
            // destroy the graphite identity layering.
            RowLayout {
                spacing: 14
                QuickButton {
                    icon: "camera-photo"
                    label: root.tr("screenshot")
                    onClicked: root.takeScreenshot()
                }
                QuickButton {
                    icon: "weather-clear-night"
                    label: root.tr("night")
                    active: root.nightOn
                    opacity: root.nightAvail ? 1.0 : 0.4
                    onClicked: root.toggleNight()
                }
                QuickButton {
                    icon: "notifications-disabled"
                    label: root.tr("dnd")
                    active: root.dndOn
                    onClicked: root.toggleDnd()
                }
                QuickButton {
                    icon: "preferences-system"
                    label: root.tr("settings")
                    onClicked: root.openSettings()
                }
            }
        }
    }
}

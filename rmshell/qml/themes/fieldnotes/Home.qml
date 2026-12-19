import QtQuick
Item {
    id: page
    anchors.fill: parent
    readonly property color paper: "#fbf6e6"
    readonly property color ink: "#26357a"
    readonly property color red: "#d0453b"
    readonly property color rule: "#b6d2ea"
    readonly property bool online: sys.network.indexOf("Wi-Fi 1") === 0
    FontLoader { id: hand; source: "fonts/PatrickHand-Regular.ttf" }

    Rectangle { anchors.fill: parent; color: page.paper }
    Repeater { model: 30; Rectangle { x: 0; y: 58 + index * 56; width: 954; height: 2; color: page.rule } }
    Rectangle { x: 108; y: 0; width: 3; height: 1696; color: page.red; opacity: 0.8 }
    Rectangle { x: 114; y: 0; width: 2; height: 1696; color: page.red; opacity: 0.35 }
    Repeater { model: [260, 848, 1436]
        Rectangle { x: 28; y: modelData; width: 40; height: 40; radius: 20; color: "#d9d2bd"; border.width: 2; border.color: "#c2b99c" } }

    // ── date + time ──
    Text { x: 140; y: 44; text: root.fmtDate(root.now, "dddd") + ", " + root.fullDate(root.now)
           font.family: hand.name; font.pixelSize: root.fs(40); color: page.ink }
    Image { x: 140; y: 94; width: 360; height: 16; sourceSize: Qt.size(360, 16); source: "underline.svg" }
    Text { x: 130; y: 96; text: root.clock(root.now); font.family: hand.name; font.pixelSize: root.fs(190); color: page.ink }
    Image { x: 140; y: 330; width: 190; height: 22; sourceSize: Qt.size(190, 22); source: "doodle-squiggle.svg" }
    Image { x: 360; y: 292; width: 56; height: 56; sourceSize: Qt.size(56, 56); source: "star.svg"; rotation: 12 }

    // ── weather polaroid, taped ──
    Item {
        x: 600; y: 70; width: 290; height: 330; rotation: 3
        Rectangle { x: 6; y: 8; width: parent.width; height: parent.height; color: "#e3dcc6" }
        Rectangle { width: parent.width; height: parent.height; color: "#fffefa"; border.width: 2; border.color: "#d8d0b8"
            Rectangle { x: 18; y: 26; width: 254; height: 214; color: "#dbeaf5"
                Image { x: 8; y: 6; width: 110; height: 110; sourceSize: Qt.size(110, 110); source: "sun.svg" }
                Text { visible: live.weather.temp !== undefined; anchors.right: parent.right; anchors.rightMargin: 14; y: 14
                       text: live.weather.temp === undefined ? "" : root.temp(live.weather.temp)
                       font.family: hand.name; font.pixelSize: root.fs(84); color: page.ink }
                Text { visible: live.weather.temp === undefined; anchors.right: parent.right; anchors.rightMargin: 14; y: 28; horizontalAlignment: Text.AlignRight
                       text: root.t("weather\nloading"); font.family: hand.name; font.pixelSize: root.fs(30); color: page.ink }
                Text { x: 14; y: 130; width: parent.width - 28; height: 40; elide: Text.ElideRight; text: root.t(live.weather.text || "")
                       font.family: hand.name; font.pixelSize: root.fs(32); color: page.ink }
                Text { x: 14; y: 168; visible: live.weather.temp !== undefined
                       text: root.t("H %1  L %2", root.temp(live.weather.high), root.temp(live.weather.low))
                       font.family: hand.name; font.pixelSize: root.fs(30); color: page.red }
            }
            Text { x: 18; y: 252; width: 254; horizontalAlignment: Text.AlignHCenter; font.family: hand.name; font.pixelSize: root.fs(30); color: "#555"
                   text: live.weather.sunrise ? root.t("up %1  down %2", root.hm(live.weather.sunrise), root.hm(live.weather.sunset)) : root.t("outside, today") }
        }
        Rectangle { x: 90; y: -22; width: 120; height: 44; color: "#f0b94a"; opacity: 0.9; rotation: -7 }
        MouseArea { anchors.fill: parent; onClicked: root.go("weather") }
    }

    // ── status line ──
    Row {
        x: 140; y: 392; spacing: 22
        Item { width: 64; height: 36; anchors.verticalCenter: parent.verticalCenter
            Rectangle { width: 52; height: 30; y: 3; radius: 5; color: "transparent"; border.width: 3; border.color: page.ink
                Rectangle { x: 5; y: 5; height: 14; width: Math.max(2, 34 * Math.min(100, Math.max(0, sys.battery)) / 100); color: sys.battery <= 20 ? page.red : sys.charging ? "#2f8f6b" : page.ink } }
            Rectangle { x: 54; y: 11; width: 6; height: 14; color: page.ink } }
        Text { text: sys.charging ? root.t("%1% charging", sys.battery) : sys.battery + "%"; font.family: hand.name; font.pixelSize: root.fs(30); color: page.ink; anchors.verticalCenter: parent.verticalCenter }
        Text { visible: sys.marker >= 0; text: root.t("pen %1%", sys.marker); font.family: hand.name; font.pixelSize: root.fs(30); color: sys.marker <= 15 ? page.red : page.ink; anchors.verticalCenter: parent.verticalCenter }
        Text { visible: !browser.portal; text: page.online ? root.t("online") : root.t("offline"); font.family: hand.name; font.pixelSize: root.fs(30); anchors.verticalCenter: parent.verticalCenter
               color: page.online ? "#2f8f6b" : page.red }
    }

    // ── front light, or the login sticky note ──
    Row {
        x: 140; y: 452; spacing: 8; visible: sys.light >= 0 && !browser.portal
        Text { text: root.t("light"); font.family: hand.name; font.pixelSize: root.fs(30); color: page.ink; width: 90; anchors.verticalCenter: parent.verticalCenter }
        Repeater { model: 10
            Rectangle { width: 46; height: 52; radius: 4; color: sys.light >= (index + 1) * 10 - 5 ? "#f0b94a" : "#fffdf5"; border.width: 2; border.color: page.ink
                MouseArea { anchors.fill: parent; anchors.margins: -2; onClicked: { root.touch(); sys.light = (index + 1) * 10 } } } }
        Rectangle { width: 64; height: 52; radius: 4; color: sys.light === 0 ? page.ink : "#fffdf5"; border.width: 2; border.color: page.ink
            Text { anchors.centerIn: parent; text: root.t("off"); font.family: hand.name; font.pixelSize: root.fs(26); color: sys.light === 0 ? "white" : page.ink }
            MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = 0 } } }
    }
    Rectangle {
        visible: browser.portal; x: 140; y: 448; width: 700; height: 64; color: "#fde68a"; border.width: 3; border.color: page.red; rotation: -1
        Text { anchors.centerIn: parent; text: root.t("! Wi-Fi needs login: tap here"); font.family: hand.name; font.pixelSize: root.fs(34); color: page.red }
        MouseArea { anchors.fill: parent; onClicked: root.openBrowser("portal") }
    }

    // ── to do: favourites ──
    Text { x: 140; y: 548; text: root.t("to do:"); font.family: hand.name; font.pixelSize: root.fs(54); color: page.red }
    Image { x: 140; y: 608; width: 170; height: 14; sourceSize: Qt.size(170, 14); source: "underline.svg" }
    Grid {
        x: 140; y: 636; columns: 2; columnSpacing: 20; rowSpacing: 0
        Repeater {
            model: root.homeApps
            Item { width: 380; height: 80
                Image { x: 0; y: 18; width: 44; height: 44; sourceSize: Qt.size(44, 44); source: "box.svg" }
                Text { x: 66; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 70; elide: Text.ElideRight
                       text: root.t(modelData.label); font.family: hand.name; font.pixelSize: root.fs(44); color: modelData.page === "apps" ? page.red : page.ink }
                Image { visible: modelData.page === "apps"; x: 52; y: 6; width: 290; height: 68; sourceSize: Qt.size(290, 68); source: "circle.svg" }
                Text { visible: modelData.page === "apps"; x: 212; anchors.verticalCenter: parent.verticalCenter; text: "→"; font.family: hand.name; font.pixelSize: root.fs(44); color: page.red }
                MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
            }
        }
    }

    // ── today I read ──
    Text { x: 140; y: 1070; text: root.t("today I read:"); font.family: hand.name; font.pixelSize: root.fs(54); color: page.red }
    Image { x: 140; y: 1130; width: 280; height: 14; sourceSize: Qt.size(280, 14); source: "underline.svg" }
    Image { x: 770; y: 1070; width: 70; height: 70; sourceSize: Qt.size(70, 70); source: "sun.svg"; visible: false }
    Text { visible: root.newsData.length === 0; x: 140; y: 1170; text: root.t("(nothing yet, waiting for news)"); font.family: hand.name; font.pixelSize: root.fs(36); color: "#777" }
    Column {
        x: 140; y: 1160; spacing: 0
        Repeater {
            model: root.newsData.slice(0, 4)
            Item { width: 760; height: tt.height + 44
                Text { x: 0; y: 6; text: "★"; font.pixelSize: root.fs(30); color: "#e0a526" }
                Text { id: tt; x: 46; y: 0; width: 714; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.95
                       text: modelData.title; font.family: hand.name; font.pixelSize: root.fs(38); color: page.ink }
                Text { x: 46; y: tt.height + 4; text: "~ " + (modelData.feed || "") + (modelData.when ? ", " + root.t(root.ago(modelData.when)) : "")
                       font.family: root.sans; font.pixelSize: root.fs(20); color: "#7a7560" }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
            }
        }
    }
    Text { x: 140; y: 1630; text: "Field Notes"; font.family: hand.name; font.pixelSize: root.fs(26); color: "#a49c80" }
}

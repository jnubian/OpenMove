import QtQuick
Item {
    id: page
    anchors.fill: parent
    clip: true
    readonly property color paper: "#f3eee1"
    readonly property color red: "#d8261f"
    readonly property color yellow: "#f5c400"
    readonly property color blue: "#1f4fa8"
    readonly property color ink: "#111111"
    readonly property var cols: [red, yellow, blue, ink]
    readonly property var colText: ["white", ink, "white", "white"]
    readonly property var favIdx: [0, 1, 2, 3, 0, 1, 2, 3, 0]
    property string hf: head.name
    FontLoader { id: head; source: "fonts/ArchivoBlack-Regular.ttf" }
    Rectangle { anchors.fill: parent; color: page.paper }

    // ── status bar (turns red when the Wi-Fi needs a login) ──
    Rectangle {
        id: bar; width: parent.width; height: 80; color: browser.portal ? page.red : page.ink
        Text {
            x: 40; anchors.verticalCenter: parent.verticalCenter
            visible: !browser.portal
            text: (sys.battery >= 0 ? (sys.charging ? root.t("BATTERY %1% CHG", sys.battery) : root.t("BATTERY %1%", sys.battery)) : root.t("BATTERY --")) + (sys.marker >= 0 ? "   " + root.t("MARKER %1%", sys.marker) : "")
            font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold; font.letterSpacing: 3
            color: sys.battery >= 0 && sys.battery <= 20 ? "#ff6b5e" : "white"
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter
            visible: !browser.portal
            text: sys.network.indexOf("Wi-Fi 1") === 0 ? root.t("ONLINE") : root.t("OFFLINE")
            font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold; font.letterSpacing: 3
            color: sys.network.indexOf("Wi-Fi 1") === 0 ? page.yellow : "#aaa"
        }
        Text {
            anchors.centerIn: parent; visible: browser.portal
            text: root.t("WI-FI NEEDS LOGIN  >  TAP TO OPEN")
            font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Black; font.letterSpacing: 3; color: "white"
        }
        MouseArea { anchors.fill: parent; enabled: browser.portal; onClicked: root.openBrowser("portal") }
    }

    // ── hero: circle, clock, weather ──
    Rectangle { x: 430; y: 100; width: 560; height: 560; radius: 280; color: page.red }
    Rectangle { x: 0; y: 470; width: 440; height: 190; color: page.yellow }
    Text {
        id: clk
        x: 34; y: 78; width: 886; height: 300
        text: root.clock(root.now)
        font.family: page.hf; font.pixelSize: root.fs(290); color: page.ink
        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 120
        verticalAlignment: Text.AlignVCenter
    }
    Column {
        x: 40; y: 484; spacing: 4
        Text { text: root.caps(root.fmtDate(root.now, "dddd")); font.family: page.hf; font.pixelSize: root.fs(62); color: page.ink }
        Text { text: root.caps(root.fullDate(root.now)); font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.Black; font.letterSpacing: 2; color: page.ink }
    }
    Rectangle { x: 470; y: 380; width: 12; height: 280; color: page.ink; visible: false }
    Rectangle {                                    // weather in a circle
        x: 632; y: 392; width: 290; height: 290; radius: 145; color: page.blue
        Column {
            anchors.centerIn: parent; spacing: 0
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: live.weather.temp !== undefined ? root.temp(live.weather.temp) : "--"
                   font.family: page.hf; font.pixelSize: root.fs(96); color: "white" }
            Text { anchors.horizontalCenter: parent.horizontalCenter; width: 220; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                   text: live.weather.temp !== undefined ? root.caps(root.t(live.weather.text || "")) : root.t("NO WEATHER")
                   font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Black; font.letterSpacing: 2; color: page.yellow }
            Text { anchors.horizontalCenter: parent.horizontalCenter; visible: live.weather.temp !== undefined
                   text: root.t("H %1  L %2", root.temp(live.weather.high), root.temp(live.weather.low))
                   font.family: root.sans; font.pixelSize: root.fs(21); font.weight: Font.Bold; font.letterSpacing: 1; color: "white" }
        }
    }
    Rectangle { x: 0; y: 660; width: parent.width; height: 12; color: page.ink }

    // ── nine favourites: numbered blocks ──
    Grid {
        id: favs
        y: 672; columns: 3; spacing: 0
        Repeater {
            model: root.homeApps
            Rectangle {
                width: 318; height: 148
                color: page.cols[page.favIdx[index]]
                border.width: 0
                Text { x: 24; y: 10; text: "0" + (index + 1); font.family: page.hf; font.pixelSize: root.fs(62)
                       color: page.colText[page.favIdx[index]] }
                Text { x: 24; anchors.bottom: parent.bottom; anchors.bottomMargin: 14; width: parent.width - 40; elide: Text.ElideRight
                       text: root.t(modelData.label).toUpperCase(); font.family: page.hf; font.pixelSize: root.fs(29)
                       color: page.colText[page.favIdx[index]] }
                MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
            }
        }
    }
    Rectangle { x: 0; y: 672 + 444; width: parent.width; height: 12; color: page.ink }

    // ── front light ──
    Item {
        id: lightRow; x: 40; y: 1140; width: 874; height: 84
        visible: sys.light >= 0
        Text { id: ll; anchors.verticalCenter: parent.verticalCenter; text: root.t("LIGHT"); font.family: page.hf; font.pixelSize: root.fs(28); color: page.ink }
        Row {
            x: 130; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Repeater {
                model: 10
                Rectangle {
                    width: 58; height: 64
                    color: sys.light >= (index + 1) * 10 - 5 ? page.ink : page.paper
                    border.width: 4; border.color: page.ink
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = (index + 1) * 10 } }
                }
            }
        }
        Rectangle {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 84; height: 64
            color: sys.light === 0 ? page.red : page.paper; border.width: 4; border.color: page.ink
            Text { anchors.centerIn: parent; text: root.t("OFF"); font.family: page.hf; font.pixelSize: root.fs(24); color: sys.light === 0 ? "white" : page.ink }
            MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = 0 } }
        }
    }

    // ── headlines ──
    Rectangle { x: 0; y: 1224; width: parent.width; height: 8; color: page.ink }
    Text { x: 40; y: 1244; text: root.t("NEWS"); font.family: page.hf; font.pixelSize: root.fs(30); color: page.ink }
    Text { anchors.right: parent.right; anchors.rightMargin: 40; y: 1252; text: sys.newsUpdated ? root.t("UPDATED %1", sys.newsUpdated) : ""
           font.family: root.sans; font.pixelSize: root.fs(19); font.weight: Font.Bold; font.letterSpacing: 2; color: "#555" }
    Column {
        x: 40; y: 1296; spacing: 0
        Repeater {
            model: root.newsData.slice(0, 4)
            Item {
                width: 874; height: 66
                Rectangle { y: 0; width: 66; height: 66; color: page.cols[index % 4]
                    Text { anchors.centerIn: parent; text: index + 1; font.family: page.hf; font.pixelSize: root.fs(40); color: page.colText[index % 4] } }
                Text { x: 84; width: parent.width - 84; height: parent.height; verticalAlignment: Text.AlignVCenter
                       wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.95
                       text: modelData.title; font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Black; color: page.ink }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
            }
        }
    }
    Text { x: 40; y: 1300; visible: root.newsData.length === 0; text: root.t("NO HEADLINES YET"); font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Bold; color: "#555" }

    // ── bottom: all apps ──
    Rectangle { x: 0; y: 1584; width: parent.width; height: 112; color: page.ink }
    Shape { kind: "tri"; fill: page.yellow; x: 794; y: 1584; width: 160; height: 112 }
    Shape { kind: "half"; fill: page.red; x: 640; y: 1640; width: 112; height: 56 }
    Text { x: 40; anchors.verticalCenter: parent.bottom; anchors.verticalCenterOffset: -56
           text: root.t("ALL APPS"); font.family: page.hf; font.pixelSize: root.fs(54); color: page.yellow }
    Text { x: 380; anchors.verticalCenter: parent.bottom; anchors.verticalCenterOffset: -56; text: ">"; font.family: page.hf; font.pixelSize: root.fs(54); color: "white" }
    MouseArea { x: 0; y: 1584; width: parent.width; height: 112; onClicked: root.go("apps") }
}

import QtQuick
Item {
    id: page
    anchors.fill: parent
    readonly property color cream: "#fbf1dc"
    readonly property color orange: "#e8892b"
    readonly property color amber: "#f6c27a"
    readonly property color ink: "#4a3322"
    readonly property color pink: "#d8606a"
    readonly property bool online: sys.network.indexOf("Wi-Fi 1") === 0
    FontLoader { id: fred; source: "fonts/Fredoka.ttf" }
    readonly property string fam: fred.name

    Rectangle { anchors.fill: parent; color: page.cream }

    // ── date + greeting
    Text { x: 40; y: 50; text: root.fmtDate(root.now, "dddd"); font.family: page.fam; font.pixelSize: root.fs(64); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.ink }
    Text { x: 40; y: 130; text: root.fullDate(root.now); font.family: page.fam; font.pixelSize: root.fs(28); color: page.orange; font.weight: Font.Medium; font.variableAxes: ({"wght": 500}) }

    // ── sleepy cat sitting on the clock card
    Image { x: 520; y: 104; width: 394; source: "cat.svg"; fillMode: Image.PreserveAspectFit; sourceSize.width: 788 }
    Text { x: 506; y: 80; text: "z"; font.family: page.fam; font.pixelSize: root.fs(30); font.weight: Font.Bold; font.variableAxes: ({"wght": 700}); color: page.ink }
    Text { x: 480; y: 50; text: "z"; font.family: page.fam; font.pixelSize: root.fs(40); font.weight: Font.Bold; font.variableAxes: ({"wght": 700}); color: page.orange }

    // ── clock + weather card
    Rectangle {
        id: card
        x: 40; y: 290; width: 874; height: 330; radius: 36; color: page.orange; border.width: 6; border.color: page.ink
        Text { x: 34; y: -10; text: root.clock(root.now); font.family: page.fam; font.pixelSize: root.fs(200); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.cream }
        Row {
            x: 40; y: 240; spacing: 14
            Image { source: "paw.svg"; width: 40; height: 40; sourceSize.width: 80; anchors.verticalCenter: parent.verticalCenter }
            Text { text: root.t("Purrfect day"); font.family: page.fam; font.pixelSize: root.fs(30); font.weight: Font.Medium; font.variableAxes: ({"wght": 500}); color: page.ink; anchors.verticalCenter: parent.verticalCenter }
        }
        Column {
            anchors.right: parent.right; anchors.rightMargin: 40; y: 34; spacing: 0
            visible: live.weather.temp !== undefined
            Text { anchors.right: parent.right; text: root.temp(live.weather.temp); font.family: page.fam; font.pixelSize: root.fs(110); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.cream; height: 120 }
            Text { anchors.right: parent.right; text: root.t(live.weather.text || ""); font.family: page.fam; font.pixelSize: root.fs(30); font.variableAxes: ({"wght": 500}); color: page.ink; elide: Text.ElideRight; width: Math.min(implicitWidth, 300); horizontalAlignment: Text.AlignRight }
            Text { anchors.right: parent.right; text: root.t("H %1   L %2", root.temp(live.weather.high), root.temp(live.weather.low)); font.family: page.fam; font.pixelSize: root.fs(26); font.variableAxes: ({"wght": 500}); color: page.ink }
        }
        Text { visible: live.weather.temp === undefined; anchors.right: parent.right; anchors.rightMargin: 36; y: 100; text: root.t("Weather napping..."); font.family: page.fam; font.pixelSize: root.fs(26); color: page.ink }
    }

    // ── status: battery with tail, wifi
    Item {
        id: stat
        x: 40; y: 650; width: 874; height: 90
        Canvas {
            id: tail
            width: 300; height: 90
            property int lvl: sys.battery
            onLvlChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset()
                c.lineCap = "round"; c.lineJoin = "round"
                // battery body
                c.fillStyle = "#fff8ea"; c.strokeStyle = "#4a3322"; c.lineWidth = 5
                c.beginPath(); c.roundedRect ? c.roundedRect(4, 20, 150, 52, 14, 14) : c.rect(4, 20, 150, 52); c.fill(); c.stroke()
                var w = Math.max(6, 134 * Math.max(0, lvl) / 100)
                c.fillStyle = lvl <= 20 ? "#d8606a" : "#e8892b"
                c.beginPath(); c.roundedRect ? c.roundedRect(13, 29, w, 34, 8, 8) : c.rect(13, 29, w, 34); c.fill()
                // tail curling out of the battery
                function tl() { c.beginPath(); c.moveTo(156, 46); c.bezierCurveTo(210, 46, 215, 86, 250, 80); c.bezierCurveTo(290, 72, 290, 22, 262, 24) }
                c.strokeStyle = "#4a3322"; c.lineWidth = 24; tl(); c.stroke()
                c.strokeStyle = "#e8892b"; c.lineWidth = 14; tl(); c.stroke()
                c.strokeStyle = "#4a3322"; c.lineWidth = 4
                c.beginPath(); c.moveTo(196, 38); c.lineTo(196, 54); c.moveTo(236, 62); c.lineTo(236, 78); c.stroke()
            }
        }
        Text { x: 310; y: 8; text: sys.battery + "%"; font.family: page.fam; font.pixelSize: root.fs(44); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.ink }
        Text { x: 312; y: 56; text: sys.charging ? root.t("charging, purr") : (sys.marker >= 0 ? root.t("Marker %1%", sys.marker) : root.t("battery")); font.family: page.fam; font.pixelSize: root.fs(22); color: page.orange; font.weight: Font.Medium; font.variableAxes: ({"wght": 500}) }
        Rectangle {
            id: wifi
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            width: browser.portal ? 400 : 210; height: 72; radius: 36
            color: browser.portal ? page.pink : (page.online ? page.amber : "#fff8ea"); border.width: 4; border.color: page.ink
            Text { anchors.centerIn: parent; width: parent.width - 30; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                   text: browser.portal ? root.t("Wi-Fi needs login: tap") : (page.online ? root.t("Online") : root.t("Offline"))
                   font.family: page.fam; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: browser.portal ? "#fff8ea" : page.ink }
            MouseArea { enabled: browser.portal; anchors.fill: parent; anchors.margins: -6; onClicked: root.openBrowser("portal") }
        }
    }

    // ── front light, paw steps
    Item {
        x: 40; y: 738; width: 874; height: 66
        visible: sys.light >= 0
        Text { id: lt; anchors.verticalCenter: parent.verticalCenter; text: root.t("Light"); font.family: page.fam; font.pixelSize: root.fs(28); font.weight: Font.Medium; font.variableAxes: ({"wght": 500}); color: page.ink }
        Row {
            anchors.left: lt.right; anchors.leftMargin: 20; anchors.verticalCenter: parent.verticalCenter; spacing: 4
            Repeater {
                model: 10
                Item {
                    width: 74; height: 66
                    Image { anchors.centerIn: parent; width: 46; height: 46; source: sys.light >= (index + 1) * 10 - 5 ? "paw.svg" : "pawo.svg"; sourceSize.width: 92; opacity: sys.light >= (index + 1) * 10 - 5 ? 1 : 0.45 }
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = (index + 1) * 10 } }
                }
            }
        }
    }

    // ── favourites: cat-ear tiles
    Grid {
        x: 40; y: 826; columns: 3; columnSpacing: 20; rowSpacing: 0
        Repeater {
            model: root.homeApps
            Item {
                width: 278; height: 160
                readonly property color tc: [page.amber, "#fff8ea", page.orange][(index + Math.floor(index / 3)) % 3]
                Image { x: 24; y: 0; width: 64; height: 64; source: tc == page.amber ? "ear_a.svg" : tc == page.orange ? "ear_o.svg" : "ear_c.svg"; sourceSize.width: 128 }
                Image { x: 190; y: 0; width: 64; height: 64; mirror: true; source: tc == page.amber ? "ear_a.svg" : tc == page.orange ? "ear_o.svg" : "ear_c.svg"; sourceSize.width: 128 }
                Rectangle { x: 0; y: 46; width: 278; height: 100; radius: 26; color: tc; border.width: 5; border.color: page.ink }
                Repeater { model: 2
                    Column { x: 14; y: 62; spacing: 7; Repeater { model: 2; Rectangle { width: 24; height: 3; color: page.ink; opacity: 0.6; rotation: index ? 8 : -8 } } }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 62; width: 238; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                       text: root.t(modelData.label); font.family: page.fam; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.ink; topPadding: 12 }
                MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
            }
        }
    }

    // ── mews
    Item {
        x: 40; y: 1320; width: 874; height: 250
        Row {
            spacing: 12
            Image { source: "face.svg"; width: 44; height: 44; sourceSize.width: 88 }
            Text { text: root.t("Mews"); font.family: page.fam; font.pixelSize: root.fs(38); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.ink; anchors.verticalCenter: parent.verticalCenter }
        }
        Rectangle { y: 54; width: parent.width; height: 4; radius: 2; color: page.amber }
        Column {
            y: 64
            Repeater {
                model: root.newsData.slice(0, 3)
                Item {
                    width: 874; height: 62
                    Image { x: 2; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; source: "pawo.svg"; sourceSize.width: 56 }
                    Text { x: 46; width: parent.width - 46; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                           text: modelData.title; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.ink }
                    MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
                }
            }
            Text { visible: root.newsData.length === 0; text: root.t("No mews yet. Check back after a nap."); font.family: page.fam; font.pixelSize: root.fs(28); color: page.orange }
        }
    }

    // ── to apps
    Rectangle {
        x: 40; y: 1582; width: 874; height: 80; radius: 40; color: page.ink
        Row {
            anchors.centerIn: parent; spacing: 16
            Image { source: "face.svg"; width: 48; height: 48; sourceSize.width: 96; anchors.verticalCenter: parent.verticalCenter }
            Text { text: root.t("All apps"); font.family: page.fam; font.pixelSize: root.fs(38); font.weight: Font.DemiBold; font.variableAxes: ({"wght": 600}); color: page.cream; anchors.verticalCenter: parent.verticalCenter }
            Image { source: "pawo.svg"; width: 40; height: 40; sourceSize.width: 80; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { anchors.fill: parent; onClicked: root.go("apps") }
    }
}

import QtQuick
Item {
    id: home
    anchors.fill: parent
    readonly property color ink: "#111111"
    readonly property color pink: "#f2a7c3"
    readonly property color deep: "#d6336c"
    readonly property color seal: "#d4202c"
    readonly property string jp: "Noto Sans JP"
    FontLoader { id: bang; source: "fonts/Bangers-Regular.ttf" }
    readonly property var kanjiDay: ["日", "月", "火", "水", "木", "金", "土"]
    readonly property bool wxOk: live.weather.temp !== undefined
    readonly property bool online: sys.network.indexOf("Wi-Fi 1") === 0
    readonly property var hl: root.newsData || []

    // ── A: the big clock panel ──
    Panel {
        id: clockPanel
        x: 36; y: 36; width: 882; height: 500
        Item {
            id: clockClip
            anchors.fill: parent; anchors.margins: 6; clip: true
            Canvas {                                    // speed lines radiating from behind the clock
                anchors.fill: parent
                renderStrategy: Canvas.Immediate
                onPaint: {
                    var c = getContext("2d"); c.reset()
                    var cx = width / 2, cy = 252, seed = 7
                    function rnd() { seed = (seed * 9301 + 49297) % 233280; return seed / 233280 }
                    c.fillStyle = "#111"
                    var n = 96
                    for (var i = 0; i < n; i++) {
                        var a = i / n * 2 * Math.PI + rnd() * 0.03
                        var w = 0.012 + rnd() * 0.03
                        var r0 = 195 + rnd() * 120, r1 = 900
                        c.beginPath()
                        c.moveTo(cx + r0 * Math.cos(a), cy + r0 * 0.62 * Math.sin(a))
                        c.lineTo(cx + r1 * Math.cos(a - w), cy + r1 * Math.sin(a - w))
                        c.lineTo(cx + r1 * Math.cos(a + w), cy + r1 * Math.sin(a + w))
                        c.closePath(); c.fill()
                    }
                }
            }
            Rectangle { x: 441 - 6 - 300; y: 252 - 6 - 150; width: 600; height: 300; radius: 150; color: "white"; border.width: 0 }   // clear the middle
            Tone { x: 0; y: 0; width: 330; height: 200; fx: 0; fy: 0; reach: 330; maxR: 6; step: 14; dot: home.pink }
            Rectangle { x: 0; y: parent.height - 70; width: parent.width; height: 70; color: home.ink }
        }
        // the date in the black bar
        Text {
            x: 30; y: parent.height - 64; height: 58; verticalAlignment: Text.AlignVCenter
            text: "今日"; font.family: home.jp; font.weight: Font.Black; font.pixelSize: root.fs(30); color: home.pink
        }
        Text {
            x: 108; y: parent.height - 64; height: 58; verticalAlignment: Text.AlignVCenter
            text: root.caps(root.longDate(root.now)); font.family: bang.name; font.pixelSize: root.fs(36); font.letterSpacing: 2; color: "white"
        }
        // time, with a pink "ink offset" shadow
        Text {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: 9; y: 98 + 9
            text: root.clock(root.now); font.family: bang.name; font.pixelSize: root.fs(250); color: home.pink
        }
        Text {
            id: bigTime
            anchors.horizontalCenter: parent.horizontalCenter; y: 98
            text: root.clock(root.now); font.family: bang.name; font.pixelSize: root.fs(250); color: home.ink
            style: Text.Outline; styleColor: "white"
        }
        // hanko seal with the date
        Item {
            x: parent.width - 168; y: 24; width: 132; height: 164; rotation: 5
            Rectangle {
                anchors.fill: parent; color: home.seal; radius: 12
                Rectangle { anchors.fill: parent; anchors.margins: 7; radius: 8; color: "transparent"; border.width: 3; border.color: "white" }
                Column {
                    anchors.centerIn: parent; spacing: -2
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.now.getMonth() + 1 + "月"; font.family: home.jp; font.weight: Font.Black; font.pixelSize: root.fs(26); color: "white" }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.now.getDate(); font.family: bang.name; font.pixelSize: root.fs(76); color: "white" }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: home.kanjiDay[root.now.getDay()] + "曜"; font.family: home.jp; font.weight: Font.Black; font.pixelSize: root.fs(26); color: "white" }
                }
            }
        }
    }
    Image { x: 0; y: 0; width: 440; height: 314; source: "branch.svg"; sourceSize: Qt.size(880, 628); smooth: true }
    Repeater {                                           // a few falling petals
        model: [[470, 110, 20, 30], [840, 240, 150, 24], [760, 420, 60, 28], [250, 400, 200, 26], [600, 60, 100, 22], [110, 450, 310, 24]]
        Image { x: modelData[0]; y: modelData[1]; rotation: modelData[2]; width: modelData[3]; height: modelData[3] * 1.1; source: "petal.svg"; sourceSize: Qt.size(120, 132) }
    }
    // wi-fi login ribbon
    Rectangle {
        visible: browser.portal
        x: 36; y: 450; width: 882; height: 86; color: home.pink; border.width: 6; border.color: home.ink
        Text { anchors.centerIn: parent; text: root.t("! Wi-Fi needs login: tap to open ▶"); font.family: bang.name; font.pixelSize: root.fs(40); font.letterSpacing: 1; color: home.ink }
        MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.openBrowser("portal") } }
    }

    // ── B1: weather ──
    Panel {
        x: 36; y: 550; width: 520; height: 214
        Tone { x: 6; y: 6; width: 508; height: 202; fx: 508; fy: 202; reach: 340; maxR: 6; step: 14; dot: home.pink }
        Text {
            x: 28; y: 38; visible: home.wxOk
            text: root.temp(live.weather.temp); font.family: bang.name; font.pixelSize: root.fs(150); color: home.ink
            style: Text.Outline; styleColor: "white"
        }
        Text { x: 30; y: 38; visible: !home.wxOk; text: "--"; font.family: bang.name; font.pixelSize: root.fs(150); color: "#999" }
        Column {
            anchors.right: parent.right; anchors.rightMargin: 28; y: 78; spacing: 6; visible: home.wxOk
            Text { anchors.right: parent.right; text: root.t(live.weather.text || ""); font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(28); color: home.ink; style: Text.Outline; styleColor: "white" }
            Text { anchors.right: parent.right; text: root.t("H %1  L %2", root.temp(live.weather.high), root.temp(live.weather.low)); font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(24); color: home.ink; style: Text.Outline; styleColor: "white" }
            Text { anchors.right: parent.right; text: "↑ " + root.hm(live.weather.sunrise) + "  ↓ " + root.hm(live.weather.sunset); font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(22); color: home.ink; style: Text.Outline; styleColor: "white" }
        }
        Text { visible: !home.wxOk; anchors.right: parent.right; anchors.rightMargin: 28; y: 90; text: root.t("waiting for the sky…"); font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(24); color: "#777" }
        Tag { jp: "天気"; en: root.t("WEATHER") }
        MouseArea { anchors.fill: parent; onClicked: root.go("weather") }
    }

    // ── B2: status ──
    Panel {
        x: 570; y: 550; width: 348; height: 214
        Tag { jp: "状態"; en: root.t("STATUS") }
        Column {
            x: 26; y: 78; spacing: 16
            Row {
                spacing: 14
                Item {
                    width: 78; height: 40; anchors.verticalCenter: parent.verticalCenter
                    Rectangle { width: 70; height: 40; color: "white"; border.width: 4; border.color: home.ink; radius: 4
                        Rectangle { x: 5; y: 5; height: 30; width: Math.max(4, 56 * Math.max(0, sys.battery) / 100); color: sys.charging ? "#3aa655" : sys.battery <= 20 ? home.seal : home.pink } }
                    Rectangle { x: 70; y: 12; width: 8; height: 16; color: home.ink }
                }
                Text { text: (sys.battery >= 0 ? sys.battery + "%" : "--") + (sys.charging ? " ⚡" : ""); font.family: bang.name; font.pixelSize: root.fs(50); color: home.ink; anchors.verticalCenter: parent.verticalCenter }
            }
            Text { visible: sys.marker >= 0; text: root.t("MARKER %1%", sys.marker); font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(22); font.letterSpacing: 1; color: home.ink }
            Rectangle {
                width: onTxt.width + 30; height: 40; radius: 20
                color: home.online ? home.ink : home.seal
                Text { id: onTxt; anchors.centerIn: parent; text: home.online ? "● " + root.t("ONLINE") : "○ " + root.t("OFFLINE"); font.family: bang.name; font.pixelSize: root.fs(28); font.letterSpacing: 2; color: "white" }
            }
        }
    }

    // ── C: news in a speech bubble ──
    Panel {
        x: 36; y: 778; width: 882; height: 300
        Tone { x: 6; y: 6; width: 870; height: 288; fx: 870; fy: 0; reach: 300; maxR: 5; step: 14; dot: home.pink }
        Canvas {                                        // the bubble with its tail
            id: bubble
            x: 22; y: 62; width: 680; height: 150
            renderStrategy: Canvas.Immediate
            onPaint: {
                var c = getContext("2d"); c.reset()
                var w = 650, h = 150, r = 34, sw = 5
                c.lineWidth = sw; c.strokeStyle = "#111"; c.fillStyle = "white"; c.lineJoin = "round"
                c.beginPath()
                c.moveTo(sw + r, sw); c.lineTo(w - r, sw); c.quadraticCurveTo(w, sw, w, sw + r)
                c.lineTo(w, 60); c.lineTo(w + 26, 100); c.lineTo(w, 112)
                c.lineTo(w, h - sw - r); c.quadraticCurveTo(w, h - sw, w - r, h - sw)
                c.lineTo(sw + r, h - sw); c.quadraticCurveTo(sw, h - sw, sw, h - sw - r)
                c.lineTo(sw, sw + r); c.quadraticCurveTo(sw, sw, sw + r, sw)
                c.closePath(); c.fill(); c.stroke()
            }
        }
        Text {
            x: 50; y: 74; width: 590; height: 126; verticalAlignment: Text.AlignVCenter
            text: home.hl.length ? home.hl[0].title : root.t("No headlines yet. Check back after the next refresh.")
            wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight; lineHeight: 0.95
            font.family: "Noto Sans JP"; font.weight: Font.Black; font.pixelSize: 33; color: home.ink
        }
        MouseArea {
            x: 22; y: 62; width: 680; height: 150; enabled: home.hl.length > 0
            onClicked: { var m = home.hl[0]; root.openReader(m.title, m.feed, m.summary || "", m.link || "") }
        }
        Image { x: 690; y: 74; width: 180; height: 198; source: "mascot.svg"; sourceSize: Qt.size(400, 440) }
        Column {
            x: 28; y: 218; spacing: 0
            Repeater {
                model: home.hl.slice(1, 3)
                Item {
                    width: 640; height: 38
                    Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width; elide: Text.ElideRight; text: "▶ " + modelData.title
                           font.family: "Noto Sans JP"; font.weight: Font.Bold; font.pixelSize: 22; color: home.ink }
                    MouseArea { anchors.fill: parent; anchors.topMargin: -4; anchors.bottomMargin: -4; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
                }
            }
        }
        Tag { jp: "ニュース"; en: root.t("NEWS") }
    }

    // ── D: the nine favourites ──
    Grid {
        x: 36; y: 1092; columns: 3; columnSpacing: 12; rowSpacing: 12
        Repeater {
            model: root.homeApps
            Rectangle {
                width: 286; height: 130
                color: (index + Math.floor(index / 3)) % 2 === 0 ? "white" : "#fde9f1"
                border.width: 6; border.color: home.ink
                Rectangle { x: 6; y: 6; width: 60; height: 60; color: home.ink
                    Text { anchors.centerIn: parent; text: index + 1; font.family: bang.name; font.pixelSize: root.fs(40); color: home.pink } }
                Text { anchors.right: parent.right; anchors.rightMargin: 14; y: 10; text: "▶"; font.pixelSize: root.fs(24); color: home.deep }
                Text { x: 18; y: 70; width: parent.width - 30; height: 52; verticalAlignment: Text.AlignVCenter
                       text: root.t(modelData.label); font.family: bang.name; font.pixelSize: root.fs(42); font.letterSpacing: 1; color: home.ink
                       fontSizeMode: Text.HorizontalFit; minimumPixelSize: 24 }
                MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
            }
        }
    }

    // ── E: apps button and front light ──
    Rectangle {
        x: 36; y: 1536; width: 520; height: 124; color: home.ink; border.width: 6; border.color: home.ink
        Text { x: 28; anchors.verticalCenter: parent.verticalCenter; text: "アプリ"; font.family: home.jp; font.weight: Font.Black; font.pixelSize: root.fs(40); color: home.pink }
        Text { x: 168; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 4; text: root.t("ALL APPS"); font.family: bang.name; font.pixelSize: root.fs(68); font.letterSpacing: 2; color: "white" }
        Text { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; text: "▶"; font.pixelSize: root.fs(44); color: home.pink }
        MouseArea { anchors.fill: parent; onClicked: root.go("apps") }
    }
    Panel {
        x: 570; y: 1536; width: 348; height: 124
        visible: sys.light >= 0
        Text { x: 14; y: 8; text: "ひかり"; font.family: home.jp; font.weight: Font.Black; font.pixelSize: root.fs(22); color: home.deep }
        Text { x: 90; y: 6; text: root.t("LIGHT"); font.family: bang.name; font.pixelSize: root.fs(28); font.letterSpacing: 2; color: home.ink }
        Rectangle { x: 14; y: 40; width: 76; height: 70; color: home.ink
            Text { anchors.centerIn: parent; text: "−"; font.family: root.sans; font.weight: Font.Black; font.pixelSize: root.fs(64); color: "white" }
            MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = Math.max(0, Math.round(sys.light / 10) * 10 - 10) } } }
        Text { x: 100; y: 40; width: 148; height: 70; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
               text: sys.light; font.family: bang.name; font.pixelSize: root.fs(56); color: home.ink }
        Rectangle { x: 258; y: 40; width: 76; height: 70; color: home.pink; border.width: 4; border.color: home.ink
            Text { anchors.centerIn: parent; text: "+"; font.family: bang.name; font.pixelSize: root.fs(56); color: home.ink }
            MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = Math.min(100, Math.round(sys.light / 10) * 10 + 10) } } }
    }
}

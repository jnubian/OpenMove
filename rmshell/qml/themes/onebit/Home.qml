import QtQuick
Item {
    anchors.fill: parent
    FontLoader { id: ft; source: "fonts/Silkscreen-Regular.ttf" }
    FontLoader { id: px; source: "fonts/PixelifySans.ttf" }
    readonly property bool online: sys.network.indexOf("Wi-Fi 1") === 0
    readonly property var kinds: ["app", "smile", "star", "disk"]
    function kindFor(label) {
        var l = label.toLowerCase()
        if (/note|news|doc|read|book|mail/.test(l)) return "doc"
        if (/calendar|timer|clock|alarm|time/.test(l)) return "clock"
        if (/sudoku|puzzle|calc|grid|2048/.test(l)) return "grid"
        if (/game|chess|snake|tetris|pong/.test(l)) return "pad"
        if (/weather|sun|light/.test(l)) return "sun"
        if (/all apps|apps/.test(l)) return "folder"
        var s = 0; for (var i = 0; i < label.length; i++) s += label.charCodeAt(i); return kinds[s % kinds.length] }
    function hasAppsFav() { for (var i = 0; i < root.homeApps.length; i++) if (root.homeApps[i].page === "apps") return true; return false }

    Image { anchors.fill: parent; source: "dither.png"; fillMode: Image.Tile; smooth: false }

    // ── menu bar ──
    Rectangle { x: 0; y: 0; width: 954; height: 58; color: "white"
        Rectangle { y: 56; width: parent.width; height: 2; color: "black" }
        PixIcon { kind: "logo"; px: 3; x: 28; y: 5 }
        Row { x: 96; height: 56; spacing: 8
            Repeater { model: [root.t("Desk"), root.t("Files"), root.t("View"), root.t("Extras")]
                Item { width: lbl.width + 22; height: 56
                    Text { id: lbl; anchors.centerIn: parent; text: modelData; font.family: ft.name; font.pixelSize: root.fs(21) }
                    MouseArea { enabled: index === 1; anchors.fill: parent; onClicked: root.go("apps") } } } }
        Text { anchors.right: parent.right; anchors.rightMargin: 30; anchors.verticalCenter: parent.verticalCenter
               text: root.clock(root.now); font.family: ft.name; font.pixelSize: root.fs(26) }
    }

    // ── today window ──
    Win { id: today; x: 40; y: 90; width: 874; height: 500; title: root.t("TODAY"); showClose: false
        Text { x: 34; y: 8; text: root.longDate(root.now); font.family: px.name; font.pixelSize: root.fs(30); font.weight: Font.Bold }
        Text { x: 24; y: 36; text: root.clock(root.now); font.family: px.name; font.pixelSize: root.fs(190); font.weight: Font.Bold }
        Rectangle { x: 548; y: 14; width: 2; height: 262; color: "black" }
        Column { x: 574; y: 14; spacing: 0; width: 270
            Text { text: root.t("WEATHER"); font.family: ft.name; font.pixelSize: root.fs(20) }
            Text { text: live.weather.temp !== undefined ? root.temp(live.weather.temp) : "--"
                   font.family: px.name; font.pixelSize: root.fs(112); font.weight: Font.Bold }
            Text { width: parent.width; elide: Text.ElideRight; text: live.weather.text ? root.t(live.weather.text) : root.t("No data yet"); font.family: px.name; font.pixelSize: root.fs(30) }
            Text { visible: live.weather.temp !== undefined; text: root.t("H %1  L %2", root.temp(live.weather.high), root.temp(live.weather.low))
                   font.family: px.name; font.pixelSize: root.fs(26) }
        }
        Rectangle { x: 0; y: 292; width: parent.width; height: 2; color: "black" }
        Column { x: 34; y: 318; spacing: 22
            Row { spacing: 16
                Item { width: 64; height: 30; anchors.verticalCenter: parent.verticalCenter
                    Rectangle { width: 56; height: 30; color: "white"; border.width: 3 }
                    Rectangle { x: 56; y: 9; width: 6; height: 12; color: "black" }
                    Rectangle { x: 6; y: 6; height: 18; width: Math.max(2, 44 * Math.max(0, sys.battery) / 100); color: "black" } }
                Text { text: root.t("BATTERY %1", sys.battery >= 0 ? sys.battery + "%" : "--") + (sys.charging ? " +" : "")
                       font.family: ft.name; font.pixelSize: root.fs(26); anchors.verticalCenter: parent.verticalCenter }
            }
            Text { visible: sys.marker >= 0; text: root.t("MARKER  %1%", sys.marker) + (sys.markerCharging ? " +" : ""); font.family: ft.name; font.pixelSize: root.fs(26) }
            Text { text: online ? root.t("NETWORK ONLINE") : root.t("NETWORK OFFLINE"); font.family: ft.name; font.pixelSize: root.fs(26) }
        }
        Column { x: 574; y: 318; spacing: 14; width: 290
            Text { visible: live.weather.temp !== undefined; text: root.t("SUN %1", root.hm(live.weather.sunrise) + "-" + root.hm(live.weather.sunset)); font.family: ft.name; font.pixelSize: root.fs(20) }
            Text { text: root.caps(root.fmtDate(root.now, "dddd")); font.family: ft.name; font.pixelSize: root.fs(20) }
            Text { property var h: root.nextHoliday(root.now); visible: !!h; width: parent.width; elide: Text.ElideRight
                   text: h ? h[1] + " " + root.t(h[2]) : ""; font.family: px.name; font.pixelSize: root.fs(22) }
        }
        Rectangle { visible: browser.portal; x: 24; y: 404; width: parent.width - 48; height: 72; color: "black"
            Text { anchors.centerIn: parent; text: root.t("! WI-FI NEEDS LOGIN - TAP TO OPEN"); color: "white"; font.family: ft.name; font.pixelSize: root.fs(22) }
            MouseArea { anchors.fill: parent; onClicked: root.openBrowser("portal") } }
    }

    // ── news window ──
    Win { id: news; x: 40; y: 626; width: 874; height: 384; title: root.t("HEADLINES"); showClose: false
        Column { x: 0; y: 4; width: parent.width
            Repeater { model: (root.newsData || []).slice(0, 4)
                Item { width: news.width - 4; height: 82
                    Rectangle { visible: index > 0; width: parent.width; height: 2; color: "black" }
                    Rectangle { x: 26; y: 33; width: 14; height: 14; color: "black" }
                    Text { x: 62; y: 8; width: parent.width - 90; height: 68; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                           verticalAlignment: Text.AlignVCenter; text: modelData.title; font.family: px.name; font.pixelSize: root.fs(27); lineHeight: 0.9 }
                    MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.source || modelData.feed, modelData.summary || "", modelData.link || "") }
                }
            }
        }
    }

    // ── desktop icons ──
    Grid { x: 40; y: 1042; columns: 5; columnSpacing: 0; rowSpacing: 0
        Repeater { model: root.homeApps
            Item { width: 175; height: 196
                readonly property bool isSleep: modelData.page === "sleep"
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 4; width: 96; height: 96; color: "white" }
                PixIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 12; kind: isSleep ? "trash" : kindFor(modelData.label); px: 5 }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 114; width: Math.min(lb.implicitWidth + 16, 168); height: 40; color: "white"; border.width: 2
                    Text { id: lb; anchors.centerIn: parent; width: Math.min(implicitWidth, 150); elide: Text.ElideRight; text: root.t(modelData.label); font.family: px.name; font.pixelSize: root.fs(24) } }
                MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
            }
        }
        Item { width: 175; height: 196; visible: !hasAppsFav()
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 4; width: 96; height: 96; color: "white" }
            PixIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 12; kind: "folder"; px: 5 }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 114; width: 140; height: 40; color: "black"
                Text { anchors.centerIn: parent; text: root.t("ALL APPS"); color: "white"; font.family: ft.name; font.pixelSize: root.fs(20) } }
            MouseArea { anchors.fill: parent; onClicked: root.go("apps") } }
    }

    // ── lamp window ──
    Win { x: 40; y: 1490; width: 874; height: 150; title: root.t("LAMP"); showClose: false
        Row { x: 30; y: 20; spacing: 0
            PixIcon { kind: "sun"; px: 4; anchors.verticalCenter: parent.verticalCenter }
            Item { width: 18; height: 1 }
            Repeater { model: 10
                Item { width: 68; height: 68
                    Rectangle { anchors.centerIn: parent; width: 58; height: 58; border.width: 3; color: sys.light >= (index + 1) * 10 - 5 ? "black" : "white" }
                    MouseArea { anchors.fill: parent; onClicked: sys.light = (index + 1) * 10 }
                }
            }
        }
    }
}

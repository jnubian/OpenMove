import QtQuick
Item {
    id: pg
    anchors.fill: parent
    readonly property string ff: root.sans
    readonly property color bar1: "#3d95f5"
    readonly property color bar2: "#0a56c8"
    readonly property var icoCols: ["#e0452f", "#2f8de0", "#37a526", "#f0a21b", "#8a4fc4", "#17a2a8", "#d9459a", "#5a6b7a", "#c46a1a"]
    readonly property bool online: sys.network.indexOf("Wi-Fi 1") === 0

    Image { anchors.fill: parent; source: "wallpaper.svg" }

    // ── window component: rounded blue title bar ──
    component Win: Item {
        property string title: ""
        property alias content: body.data
        Rectangle { anchors.fill: parent; radius: 18; color: "#0a4fc0" }
        Rectangle { id: tb; x: 0; y: 0; width: parent.width; height: 56; radius: 18
            gradient: Gradient { GradientStop { position: 0; color: "#4aa0fa" } GradientStop { position: 0.5; color: "#1f6fe0" } GradientStop { position: 1; color: "#0a56c8" } }
            Rectangle { x: 0; y: 30; width: parent.width; height: 26; color: "#0a56c8" } }
        Text { x: 22; height: 56; verticalAlignment: Text.AlignVCenter; text: parent.title; color: "white"; font.family: pg.ff; font.weight: Font.Bold; font.pixelSize: root.fs(28); style: Text.Raised; styleColor: "#073a90" }
        Row { anchors.right: parent.right; anchors.rightMargin: 14; y: 11; spacing: 8
            Repeater { model: ["_", "□", "×"]
                Rectangle { width: 34; height: 34; radius: 7; color: index === 2 ? "#d8412b" : "#2f7fe8"; border.width: 2; border.color: "white"
                    Text { anchors.centerIn: parent; text: modelData; color: "white"; font.pixelSize: root.fs(22); font.bold: true; font.family: pg.ff } } } }
        Rectangle { x: 5; y: 56; width: parent.width - 10; height: parent.height - 61; color: "#f4f8fe" }
        Item { id: body; x: 5; y: 56; width: parent.width - 10; height: parent.height - 61 }
    }

    // ── Today window ──
    Win { x: 40; y: 48; width: 874; height: 356; title: root.t("Today")
        content: [
            Text { x: 28; y: 6; text: root.clock(root.now); color: "#0a3f9e"; font.family: pg.ff; font.weight: Font.Bold; font.pixelSize: root.fs(132) },
            Text { x: 32; y: 156; text: root.fmtDate(root.now, "dddd"); color: "#1b2b44"; font.family: pg.ff; font.pixelSize: root.fs(34); font.weight: Font.DemiBold },
            Text { x: 32; y: 200; text: root.fullDate(root.now); color: "#4a5b73"; font.family: pg.ff; font.pixelSize: root.fs(26) },
            Rectangle { x: 520; y: 14; width: 2; height: 228; color: "#c8d8ee" },
            Column { x: 548; y: 12; width: 300; spacing: 2
                Text { visible: live.weather.temp === undefined; text: root.t("Weather\nloading..."); color: "#4a5b73"; font.family: pg.ff; font.pixelSize: root.fs(30) }
                Text { visible: live.weather.temp !== undefined; text: live.weather.temp !== undefined ? root.temp(live.weather.temp) : ""; color: "#0a3f9e"; font.family: pg.ff; font.weight: Font.Bold; font.pixelSize: root.fs(88) }
                Text { visible: live.weather.temp !== undefined; width: 290; elide: Text.ElideRight; text: root.t(live.weather.text || ""); color: "#1b2b44"; font.family: pg.ff; font.pixelSize: root.fs(30) }
                Text { visible: live.weather.temp !== undefined; text: live.weather.temp !== undefined ? root.t("H %1   L %2", root.temp(live.weather.high), root.temp(live.weather.low)) : ""; color: "#4a5b73"; font.family: pg.ff; font.pixelSize: root.fs(26) }
            },
            Rectangle { x: 0; y: 244; width: parent ? parent.width : 864; height: 2; color: "#c8d8ee" },
            Rectangle {
                id: strip; x: 14; y: 254; width: 840; height: 36; radius: 8
                color: browser.portal ? "#ffd84a" : "#e4eefb"
                Text { anchors.verticalCenter: parent.verticalCenter; x: 14; width: parent.width - 28; elide: Text.ElideRight
                    text: browser.portal ? root.t("!  Wi-Fi needs login - tap to sign in") :
                          (pg.online ? root.t("Online") : root.t("Offline")) + "     " + (sys.charging ? root.t("Battery %1% (charging)", sys.battery) : root.t("Battery %1%", sys.battery)) + (sys.marker >= 0 ? "     " + root.t("Marker %1%", sys.marker) : "")
                    color: browser.portal ? "#5a3c00" : "#1b2b44"; font.family: pg.ff; font.pixelSize: root.fs(22); font.weight: Font.DemiBold }
                MouseArea { enabled: browser.portal; anchors.fill: parent; anchors.margins: -14; onClicked: root.openBrowser("portal") }
            }
        ]
    }

    // ── Headlines window ──
    Win { x: 40; y: 428; width: 874; height: 470; title: root.t("Headlines")
        content: [
            Column { width: parent ? parent.width : 864
                Repeater { model: Math.min(4, root.newsData.length)
                    Rectangle { width: 864; height: 101; color: index % 2 ? "#e9f1fc" : "#f4f8fe"
                        readonly property var m: root.newsData[index]
                        Rectangle { x: 18; y: 28; width: 44; height: 44; radius: 10; color: pg.icoCols[(index * 2 + 1) % 9]
                            Text { anchors.centerIn: parent; text: (parent.parent.m.feed || "N").charAt(0).toUpperCase(); color: "white"; font.bold: true; font.pixelSize: root.fs(26); font.family: pg.ff } }
                        Text { x: 82; y: 10; width: 764; height: 56; maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideRight; text: parent.m.title; color: "#12233d"; font.family: pg.ff; font.pixelSize: root.fs(25); font.weight: Font.DemiBold; lineHeight: 0.95 }
                        Text { x: 82; y: 70; width: 764; elide: Text.ElideRight; text: parent.m.feed; color: "#4a6a99"; font.family: pg.ff; font.pixelSize: root.fs(20) }
                        MouseArea { anchors.fill: parent; onClicked: root.openReader(parent.m.title, parent.m.feed, parent.m.summary || "", parent.m.link || "") }
                    } } }
        ]
    }

    // ── start-menu panel ──
    Item { x: 40; y: 924; width: 874; height: 666
        Rectangle { anchors.fill: parent; radius: 18; color: "#0a4fc0" }
        Rectangle { x: 0; y: 0; width: parent.width; height: 84; radius: 18
            gradient: Gradient { GradientStop { position: 0; color: "#4aa0fa" } GradientStop { position: 1; color: "#0a56c8" } }
            Rectangle { x: 0; y: 50; width: parent.width; height: 34; color: "#0a56c8" } }
        Rectangle { x: 18; y: 12; width: 60; height: 60; radius: 30; color: "#ffffff"; border.width: 3; border.color: "#ffd84a"
            Rectangle { x: 14; y: 10; width: 32; height: 32; radius: 16; color: "#37a526" }
            Rectangle { x: 8; y: 36; width: 44; height: 24; radius: 12; color: "#2f8de0" } }
        Text { x: 94; height: 84; verticalAlignment: Text.AlignVCenter; text: root.t("Favourites"); color: "white"; font.family: pg.ff; font.weight: Font.Bold; font.pixelSize: root.fs(36); style: Text.Raised; styleColor: "#073a90" }
        Rectangle { x: 5; y: 84; width: 560; height: 577; color: "white" }
        Rectangle { x: 565; y: 84; width: 304; height: 577; color: "#d4e4f9" }
        Column { x: 5; y: 84; width: 560
            Repeater { model: root.homeApps
                Rectangle { width: 560; height: 64; color: "white"
                    Rectangle { x: 16; y: 10; width: 44; height: 44; radius: 10; color: pg.icoCols[index % 9]
                        Text { anchors.centerIn: parent; text: root.t(modelData.label).charAt(0); color: "white"; font.bold: true; font.pixelSize: root.fs(26); font.family: pg.ff } }
                    Text { x: 78; width: 470; height: 64; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: root.t(modelData.label); color: "#12233d"; font.family: pg.ff; font.pixelSize: root.fs(28); font.weight: Font.DemiBold }
                    Rectangle { x: 16; y: 63; width: 528; height: 1; color: "#e1e9f5" }
                    MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
                } } }
        // right column
        Rectangle { x: 581; y: 100; width: 272; height: 96; radius: 14
            gradient: Gradient { GradientStop { position: 0; color: "#5fc23c" } GradientStop { position: 1; color: "#2a8a14" } }
            border.width: 2; border.color: "#1f6d0e"
            Text { anchors.centerIn: parent; text: root.t("All Programs") + "  >"; color: "white"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(30); style: Text.Raised; styleColor: "#1f6d0e" }
            MouseArea { anchors.fill: parent; onClicked: root.go("apps") } }
        Text { x: 585; y: 220; text: root.t("Front light"); color: "#0a3f9e"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(24); visible: sys.light >= 0 }
        Grid { x: 581; y: 258; columns: 2; spacing: 8; visible: sys.light >= 0
            Repeater { model: [0, 25, 50, 75, 100]
                Rectangle { width: 132; height: 70; radius: 12; color: Math.abs(sys.light - modelData) <= 12 ? "#0a56c8" : "white"; border.width: 2; border.color: "#0a56c8"
                    Text { anchors.centerIn: parent; text: modelData === 0 ? root.t("Off") : modelData + "%"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(26); color: Math.abs(sys.light - modelData) <= 12 ? "white" : "#0a3f9e" }
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = modelData } } } } }
        Rectangle { x: 581; y: 560; width: 272; height: 84; radius: 12; color: "#f4f8fe"; border.width: 2; border.color: "#9ec0ee"
            Text { anchors.centerIn: parent; horizontalAlignment: Text.AlignHCenter; color: "#0a3f9e"; font.family: pg.ff; font.pixelSize: root.fs(22); font.weight: Font.DemiBold
                text: { var h = root.nextHoliday(root.now); return h ? h[1] + "\n" + root.t(h[2]) : root.fmtDate(root.now, "MMMM yyyy") } } }
    }

    // ── taskbar ──
    Rectangle { x: 0; y: 1608; width: 954; height: 88
        gradient: Gradient { GradientStop { position: 0; color: "#4aa0fa" } GradientStop { position: 0.12; color: "#2a78e8" } GradientStop { position: 1; color: "#0a4fc0" } }
        Rectangle { x: 0; y: 0; width: parent.width; height: 2; color: "#8cc4ff" }
        Rectangle { x: 0; y: 0; width: 226; height: 88; radius: 24
            gradient: Gradient { GradientStop { position: 0; color: "#6bd04a" } GradientStop { position: 0.5; color: "#35a01f" } GradientStop { position: 1; color: "#26800f" } }
            Rectangle { x: 0; y: 0; width: 30; height: 30; color: "#6bd04a" }
            Rectangle { x: 20; y: 22; width: 44; height: 44; radius: 22; color: "white"
                Rectangle { x: 12; y: 12; width: 20; height: 20; radius: 10; color: "#35a01f" } }
            Text { x: 80; height: 88; verticalAlignment: Text.AlignVCenter; text: root.t("start"); color: "white"; font.family: pg.ff; font.italic: true; font.bold: true; font.pixelSize: root.fs(44); style: Text.Raised; styleColor: "#1f6d0e" }
            MouseArea { anchors.fill: parent; onClicked: root.go("apps") } }
        Rectangle { x: 560; y: 0; width: 394; height: 88; color: "#1c8fe6"; border.width: 2; border.color: "#0a56c8"
            Column { anchors.centerIn: parent; spacing: 2
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.clock(root.now); color: "white"; font.family: pg.ff; font.bold: true; font.pixelSize: root.fs(34) }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: sys.battery + "%" + (sys.charging ? "+" : "") + "  -  " + (browser.portal ? root.t("login") : pg.online ? root.t("Wi-Fi") : root.t("offline")); color: "#e6f2ff"; font.family: pg.ff; font.pixelSize: root.fs(22) } } }
        Text { x: 250; width: 290; height: 88; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: root.t("Home"); color: "white"; font.family: pg.ff; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; opacity: 0.9 }
    }
}

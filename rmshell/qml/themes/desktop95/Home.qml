import QtQuick
Item {
    id: pg
    anchors.fill: parent
    readonly property string pix: pixf.name
    readonly property var kinds: ["folder", "doc", "monitor", "floppy", "window", "mail"]
    FontLoader { id: pixf; source: "fonts/PixelifySans.ttf" }

    Rectangle { anchors.fill: parent; color: "#008080" }

    // ── desktop icons ──
    Grid {
        x: 40; y: 44; columns: 3; columnSpacing: 0; rowSpacing: 0
        Repeater {
            model: root.homeApps
            Item {
                width: 291; height: 168
                Image { id: ic; anchors.horizontalCenter: parent.horizontalCenter; y: 6; width: 80; height: 80
                        source: "icons_" + pg.kinds[index % 6] + ".svg"; sourceSize: Qt.size(16, 16); smooth: false }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: 98; height: 36; width: Math.min(lbl.implicitWidth + 16, 270)
                            color: "#000080"; border.color: "#ffff00"; border.width: 0 }
                Text { id: lbl; anchors.horizontalCenter: parent.horizontalCenter; y: 100; width: Math.min(implicitWidth, 254); elide: Text.ElideRight
                       text: root.t(modelData.label); font.family: pg.pix; font.pixelSize: root.fs(26); font.weight: Font.DemiBold; color: "white"; horizontalAlignment: Text.AlignHCenter }
                MouseArea { anchors.fill: parent; onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page) }
            }
        }
    }

    // ── main window ──
    Bevel {
        id: win
        x: 40; y: 584; width: 874; height: 986
        Rectangle {                                  // title bar
            id: tb; x: 4; y: 4; width: parent.width - 8; height: 60
            gradient: Gradient { orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#000080" } GradientStop { position: 1; color: "#1084d0" } }
            Image { x: 10; y: 14; width: 32; height: 32; source: "icons_monitor.svg"; sourceSize: Qt.size(16, 16); smooth: false }
            Text { x: 54; anchors.verticalCenter: parent.verticalCenter; text: "Today.exe"; font.family: pg.pix; font.pixelSize: root.fs(30); font.weight: Font.Bold; color: "white" }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Repeater { model: ["_", "□", "×"]
                    Bevel { width: 48; height: 48; Text { anchors.centerIn: parent; anchors.verticalCenterOffset: index === 0 ? -6 : 0; text: modelData; font.family: pg.pix; font.pixelSize: root.fs(30); font.weight: Font.Bold; color: "black" } } }
            }
        }
        Item {
            x: 4; y: 68; width: parent.width - 8; height: parent.height - 72
            // menu bar
            Row {
                id: menu; x: 8; spacing: 26; height: 40
                Repeater { model: [root.t("File"), root.t("View"), root.t("Help")]
                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData; font.family: pg.pix; font.pixelSize: root.fs(24); font.weight: Font.Medium } }
            }
            Rectangle { id: mrule; y: 42; width: parent.width; height: 2; color: "#808080" }
            Rectangle { y: 44; width: parent.width; height: 2; color: "#ffffff" }

            Column {
                id: col
                x: 12; y: 58; width: parent.width - 24; spacing: 12
                // clock + weather panel
                Bevel {
                    sunken: true; face: "#000000"; width: parent.width; height: 214
                    Text { x: 22; y: 4; text: root.clock(root.now); font.family: pg.pix; font.pixelSize: root.fs(144); font.weight: Font.Bold; color: "#ffff00" }
                    Text { x: 28; y: 158; text: root.longDate(root.now); font.family: pg.pix; font.pixelSize: root.fs(26); font.weight: Font.Medium; color: "#00e0e0"
                           width: 440; elide: Text.ElideRight }
                    Column {
                        anchors.right: parent.right; anchors.rightMargin: 24; y: 18; spacing: 0
                        visible: live.weather.temp !== undefined
                        Text { anchors.right: parent.right; text: live.weather.temp !== undefined ? root.temp(live.weather.temp) : ""; font.family: pg.pix; font.pixelSize: root.fs(78); font.weight: Font.Bold; color: "white"; height: 86 }
                        Text { anchors.right: parent.right; text: root.t(live.weather.text || ""); font.family: pg.pix; font.pixelSize: root.fs(26); color: "#00e0e0"; width: 300; elide: Text.ElideLeft; horizontalAlignment: Text.AlignRight }
                        Text { anchors.right: parent.right; text: live.weather.high !== undefined ? root.t("H %1  L %2", root.temp(live.weather.high), root.temp(live.weather.low)) : ""; font.family: pg.pix; font.pixelSize: root.fs(24); color: "#c0c0c0" }
                    }
                    Text { visible: live.weather.temp === undefined; anchors.right: parent.right; anchors.rightMargin: 24; y: 70; text: root.t("weather..."); font.family: pg.pix; font.pixelSize: root.fs(26); color: "#808080" }
                }
                // portal notice
                Bevel {
                    visible: browser.portal; width: parent.width; height: 72; face: "#ffff00"
                    Text { anchors.centerIn: parent; text: root.t("! Wi-Fi needs login - tap here"); font.family: pg.pix; font.pixelSize: root.fs(28); font.weight: Font.Bold; color: "black" }
                    MouseArea { anchors.fill: parent; onClicked: root.openBrowser("portal") }
                }
                // front light
                Item {
                    width: parent.width; height: 68; visible: sys.light >= 0
                    Text { id: ll; anchors.verticalCenter: parent.verticalCenter; text: root.t("Light"); font.family: pg.pix; font.pixelSize: root.fs(26); font.weight: Font.Bold }
                    Row {
                        anchors.left: ll.right; anchors.leftMargin: 18; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                        Repeater { model: 10
                            Rectangle { width: 56; height: 48; color: sys.light >= (index + 1) * 10 - 5 ? "#000080" : "#ffffff"; border.color: "#808080"; border.width: 2
                                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: { root.touch(); sys.light = (index + 1) * 10 } } } }
                    }
                    Bevel { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 78; height: 52
                        Text { anchors.centerIn: parent; text: root.t("Off"); font.family: pg.pix; font.pixelSize: root.fs(26); font.weight: Font.Bold }
                        MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = 0 } } }
                }
                // headlines
                Item {
                    width: parent.width; height: win.height - 72 - 58 - 12 - 214 - 12 - (browser.portal ? 84 : 0) - (sys.light >= 0 ? 80 : 0) - 12 - 12
                    Text { id: hh; text: root.t("Headlines"); font.family: pg.pix; font.pixelSize: root.fs(26); font.weight: Font.Bold; height: 36 }
                    Bevel {
                        id: hlBox; sunken: true; face: "#ffffff"; y: 38; width: parent.width; height: parent.height - 38
                        Column {
                            Repeater {
                                model: root.newsData.slice(0, 5)
                                Item {
                                    width: hlBox.width - 4; height: (hlBox.height - 4) / 5
                                    Rectangle { visible: index < 4; anchors.bottom: parent.bottom; x: 12; width: parent.width - 24; height: 2; color: "#c0c0c0" }
                                    Rectangle { x: 14; anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; color: index === 0 ? "#c00000" : "#000080" }
                                    Text { x: 44; width: parent.width - 60; anchors.verticalCenter: parent.verticalCenter; text: modelData.title; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                                           font.family: pg.pix; font.pixelSize: root.fs(27); font.weight: Font.Medium; lineHeight: 0.95; color: "black" }
                                    MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── taskbar ──
    Bevel {
        x: 0; y: 1604; width: 954; height: 92
        Bevel {
            x: 8; y: 8; width: 210; height: 76
            Row { anchors.centerIn: parent; spacing: 14
                Rectangle { width: 46; height: 46; color: "#000080"; anchors.verticalCenter: parent.verticalCenter
                    Rectangle { x: 3; y: 3; width: 40; height: 40; color: "#00a0a0" }
                    Text { anchors.centerIn: parent; text: "OM"; font.family: pg.pix; font.pixelSize: root.fs(26); font.weight: Font.Bold; color: "white" } }
                Text { anchors.verticalCenter: parent.verticalCenter; text: root.t("Start"); font.family: pg.pix; font.pixelSize: root.fs(38); font.weight: Font.Bold } }
            MouseArea { anchors.fill: parent; onClicked: root.go("apps") }
        }
        Bevel {
            x: 226; y: 8; width: 130; height: 76; sunken: true; face: "#dfdfdf"
            Row { anchors.centerIn: parent; spacing: 8
                Image { width: 32; height: 32; anchors.verticalCenter: parent.verticalCenter; source: "icons_monitor.svg"; sourceSize: Qt.size(16, 16); smooth: false }
                Text { anchors.verticalCenter: parent.verticalCenter; text: root.t("Today"); font.family: pg.pix; font.pixelSize: root.fs(22); font.weight: Font.Bold } }
        }
        Bevel {                                      // system tray
            x: 366; y: 8; width: 580; height: 76; sunken: true
            Row {
                anchors.verticalCenter: parent.verticalCenter; x: 14; spacing: 12
                Rectangle { width: 22; height: 22; radius: 11; anchors.verticalCenter: parent.verticalCenter
                            color: browser.portal ? "#ffff00" : sys.network.indexOf("Wi-Fi 1") === 0 ? "#00a000" : "#c00000"; border.color: "black"; border.width: 2 }
                Text { anchors.verticalCenter: parent.verticalCenter; text: browser.portal ? root.t("Login!") : sys.network.indexOf("Wi-Fi 1") === 0 ? root.t("Online") : root.t("Offline")
                       font.family: pg.pix; font.pixelSize: root.fs(24); font.weight: Font.Bold; color: browser.portal ? "#c00000" : "black" }
                Item { width: 6; height: 1 }
                Item { width: 38; height: 22; anchors.verticalCenter: parent.verticalCenter; visible: sys.battery >= 0
                    Rectangle { width: 34; height: 22; color: "white"; border.color: "black"; border.width: 2 }
                    Rectangle { x: 34; y: 6; width: 4; height: 10; color: "black" }
                    Rectangle { x: 4; y: 4; height: 14; width: Math.max(2, 26 * sys.battery / 100); color: sys.charging ? "#00a000" : sys.battery <= 20 ? "#c00000" : "#000080" } }
                Text { anchors.verticalCenter: parent.verticalCenter; text: sys.battery + "%" + (sys.charging ? "+" : ""); font.family: pg.pix; font.pixelSize: root.fs(24); font.weight: Font.Bold }
                Text { anchors.verticalCenter: parent.verticalCenter; visible: sys.marker >= 0; text: root.t("Pen %1%", sys.marker); font.family: pg.pix; font.pixelSize: root.fs(22); color: "#404040" }
            }
            Text { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                   text: root.clock(root.now); font.family: pg.pix; font.pixelSize: root.fs(28); font.weight: Font.Bold }
            MouseArea { enabled: browser.portal; anchors.fill: parent; onClicked: root.openBrowser("portal") }
        }
    }
}

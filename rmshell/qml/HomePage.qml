import QtQuick
import "QuotesData.js" as QD
Item {
    // ── black masthead: time, date, weather, status ──
    Rectangle {
        id: slab
        x: -48; y: -48; width: 954
        // 540 as shipped; the clock/weather block is 348 tall (big) or 215 (compact), the daylight bar adds 70, the status line 44
        height: 78 + (root.compactMast ? 215 : 348) + (root.showDaylight ? 70 : 0) + (statusRow.hasAny ? 44 : 0)
        color: "white"
        Item {
            x: 48; y: 44; width: 858; height: parent.height - 44 - 34
            Text {
                id: dateLine
                text: root.caps(Qt.formatDate(root.now, "dddd")) + "   " + root.caps(root.fullDate(root.now))
                font.family: root.sans; font.pixelSize: 21; font.weight: Font.Bold; font.letterSpacing: 5; color: "#555"
            }
            Text {
                id: bigTime
                anchors.top: dateLine.bottom; anchors.topMargin: -26; x: -10
                text: root.clock(root.now)
                font.family: root.serif; font.pixelSize: root.compactMast ? 150 : 268; font.weight: Font.DemiBold; color: "black"
            }
            Column {                                   // first run: no location yet
                anchors.right: parent.right; anchors.top: dateLine.bottom; anchors.topMargin: root.compactMast ? 20 : 60; spacing: 6
                visible: root.showWeather && (!sys.config.location || (sys.config.location.lat === 0 && sys.config.location.lon === 0))
                Text { anchors.right: parent.right; text: "Set your"; font.family: root.serif; font.pixelSize: 40; color: "black" }
                Text { anchors.right: parent.right; text: "location →"; font.family: root.serif; font.pixelSize: 40; color: "black" }
                Text { anchors.right: parent.right; text: "FOR WEATHER"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: "#777" }
            }
            MouseArea {
                visible: root.showWeather && (!sys.config.location || (sys.config.location.lat === 0 && sys.config.location.lon === 0))
                anchors.right: parent.right; y: dateLine.height + 40; width: 260; height: 200; onClicked: root.go("app:Settings")
            }
            Column {                                   // weather
                anchors.right: parent.right; anchors.top: dateLine.bottom; anchors.topMargin: root.compactMast ? 14 : 34
                spacing: root.compactMast ? 2 : 4
                visible: root.showWeather && live.weather.temp !== undefined
                Text { anchors.right: parent.right; text: root.temp(live.weather.temp); font.family: root.serif; font.pixelSize: root.compactMast ? 72 : 112; font.weight: Font.DemiBold; color: "black"; height: root.compactMast ? 72 : 112 }
                Text { anchors.right: parent.right; text: live.weather.text || ""; font.family: root.serif; font.pixelSize: root.compactMast ? 28 : 34; color: "black" }
                Text { anchors.right: parent.right; text: "H " + root.temp(live.weather.high) + "   L " + root.temp(live.weather.low)
                       font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; font.letterSpacing: 2; color: "#555" }
                Text { anchors.right: parent.right; text: "↑ " + root.hm(live.weather.sunrise) + "   ↓ " + root.hm(live.weather.sunset)
                       visible: root.showSun
                       font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; font.letterSpacing: 2; color: "#555" }
            }
            Item {                                     // the day in 48 half hours: tall = daylight, white = past
                id: dayStrip
                anchors.bottom: statusRow.hasAny ? slabRule.top : parent.bottom; anchors.bottomMargin: statusRow.hasAny ? 18 : 0
                visible: root.showDaylight
                width: parent.width; height: 52
                readonly property int nowM: root.now.getHours() * 60 + root.now.getMinutes()
                readonly property int rise: root.minutesOf(live.weather.sunrise)
                readonly property int set: root.minutesOf(live.weather.sunset)
                Row {
                    spacing: 6
                    Repeater {
                        model: 48
                        Item {
                            width: (858 - 47 * 6) / 48; height: 34
                            readonly property int m: index * 30 + 15
                            readonly property bool day: dayStrip.rise >= 0 ? (m >= dayStrip.rise && m <= dayStrip.set) : (index >= 16 && index < 34)
                            Rectangle {
                                anchors.bottom: parent.bottom; width: parent.width
                                height: parent.day ? 34 : 12
                                color: index * 30 <= dayStrip.nowM ? (Math.floor(dayStrip.nowM / 30) === index ? root.accent : "black") : (day ? "#8a6a14" : "#ccc")
                            }
                        }
                    }
                }
                Repeater {
                    model: ["00", "06", "12", "18", "24"]
                    Text { x: index === 4 ? parent.width - width : index * parent.width / 4 - (index ? width / 2 : 0); y: 38
                           text: modelData; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 1; color: "#888" }
                }
            }
            Rectangle { id: slabRule; visible: statusRow.hasAny; anchors.bottom: statusRow.top; anchors.bottomMargin: 18; width: parent.width; height: 2; color: "#777" }
            Row {
                visible: root.showMoon
                anchors.right: parent.right; anchors.verticalCenter: statusRow.verticalCenter; spacing: 12
                Canvas {                               // tonight's moon
                    id: moon
                    width: 26; height: 26; anchors.verticalCenter: parent.verticalCenter
                    property real age: root.moonAge(root.now)
                    onAgeChanged: requestPaint()
                    onPaint: {
                        var c = getContext("2d"), r = 12, cx = 13, cy = 13
                        c.reset()
                        c.fillStyle = "#ddd"; c.beginPath(); c.arc(cx, cy, r, 0, 2 * Math.PI); c.fill()
                        var f = age / 29.530588853, k = Math.cos(f * 2 * Math.PI)      // 1 new … -1 full
                        c.fillStyle = "black"; c.beginPath()
                        var waxing = f < 0.5
                        c.arc(cx, cy, r, -Math.PI / 2, Math.PI / 2, !waxing)
                        c.ellipse(cx - Math.abs(k) * r, cy - r, 2 * Math.abs(k) * r, 2 * r)
                        c.fill()
                        if (k > 0) { c.fillStyle = "#ddd"; c.beginPath(); c.ellipse(cx - k * r, cy - r, 2 * k * r, 2 * r); c.fill() }
                        c.strokeStyle = "#888"; c.lineWidth = 1; c.beginPath(); c.arc(cx, cy, r, 0, 2 * Math.PI); c.stroke()
                    }
                }
                Text { text: root.moonName(moon.age); anchors.verticalCenter: parent.verticalCenter
                       font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#555" }
            }
            Row {
                id: statusRow
                readonly property bool hasAny: root.showBattery || root.showNetwork || root.showDayOfYear || root.showMoon
                anchors.bottom: parent.bottom; spacing: 14
                height: Math.max(childrenRect.height, 26)
                Row {                                  // battery
                    visible: root.showBattery; spacing: 14
                    Item {                             // battery glyph
                        width: 46; height: 22; anchors.verticalCenter: parent.verticalCenter
                        visible: sys.battery >= 0
                        Rectangle { width: 42; height: 22; radius: 4; color: "transparent"; border.color: "black"; border.width: 2 }
                        Rectangle { x: 42; y: 7; width: 4; height: 8; color: "black" }
                        Rectangle { x: 4; y: 4; height: 14; radius: 1; color: "black"; width: Math.max(2, 34 * sys.battery / 100) }
                    }
                    Text { text: sys.battery + "%" + (sys.charging ? "  CHARGING" : ""); font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 2.5
                           color: sys.charging ? root.lightGreen : sys.battery <= 20 ? root.accent : "black" }
                    Text { visible: sys.marker >= 0; text: "·"; font.pixelSize: 19; color: "#888" }
                    Text { visible: sys.marker >= 0                    // the Marker's battery (from the pen holder)
                           text: "MARKER " + sys.marker + "%" + (sys.markerCharging ? "  CHARGING" : "")
                           font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 2.5
                           color: sys.markerCharging ? root.lightGreen : sys.marker <= 15 ? root.accent : "black" }
                }
                Row {                                  // network (or: this Wi-Fi needs a login in the Browser)
                    visible: root.showNetwork || browser.portal; spacing: 14
                    Text { visible: root.showBattery; text: "·"; font.pixelSize: 19; color: "#888" }
                    Text { text: browser.portal ? "WI-FI NEEDS LOGIN · OPEN ›" : sys.network.indexOf("Wi-Fi 1") === 0 ? "ONLINE" : "OFFLINE"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 2.5
                           color: browser.portal ? "#b88600" : sys.network.indexOf("Wi-Fi 1") === 0 ? root.lightGreen : root.accent
                           MouseArea { enabled: browser.portal; anchors.fill: parent; anchors.margins: -26; onClicked: root.openBrowser("portal") } }
                }
                Row {                                  // day of the year
                    visible: root.showDayOfYear; spacing: 14
                    Text { visible: root.showBattery || root.showNetwork; text: "·"; font.pixelSize: 19; color: "#888" }
                    Text { text: "DAY " + root.dayOfYear(root.now) + "  " + Math.round(100 * root.dayOfYear(root.now) / 365) + "%"
                           font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 2.5; color: "black" }
                }
            }
        }
    }

    // ── front light: tap a segment ──
    Item {
        id: lightRow
        anchors.top: slab.bottom; anchors.topMargin: root.showLightRow ? 26 : 0
        width: 858; height: root.showLightRow ? 64 : 0
        visible: root.showLightRow && sys.light >= 0
        Text { id: lightLabel; anchors.verticalCenter: parent.verticalCenter; text: "LIGHT"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 4 }
        Row {
            anchors.left: lightLabel.right; anchors.leftMargin: 26; anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Repeater {
                model: 10
                Rectangle {
                    width: 56; height: 54; radius: 6
                    color: sys.light >= (index + 1) * 10 - 5 ? "black" : "white"
                    border.color: "black"; border.width: 2
                    MouseArea { anchors.fill: parent; anchors.margins: -3; onClicked: { root.touch(); sys.light = (index + 1) * 10 } }
                }
            }
        }
        Rectangle {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            width: 86; height: 54; radius: 6; color: sys.light === 0 ? "black" : "white"; border.color: "black"; border.width: 2
            Text { anchors.centerIn: parent; text: "OFF"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 2; color: sys.light === 0 ? "white" : "black" }
            MouseArea { anchors.fill: parent; onClicked: { root.touch(); sys.light = 0 } }
        }
    }

    // ── apps: a numbered index ──
    Grid {
        id: appGrid
        anchors.top: lightRow.bottom; anchors.topMargin: 22
        columns: 3; columnSpacing: 18; rowSpacing: 0
        Repeater {
            model: root.homeApps
            Item {
                width: (858 - 36) / 3; height: 100
                Rectangle { width: parent.width; height: 3; color: "black" }
                Text { y: 14; visible: root.tileNumbers; text: "0" + (index + 1); font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2; color: "#777" }
                Text { y: 12; anchors.right: parent.right; visible: root.tileNumbers; text: "→"; font.family: root.sans; font.pixelSize: 24; color: "#777" }
                Text { y: root.tileNumbers ? 36 : 22; width: parent.width; elide: Text.ElideRight; text: modelData.label; font.family: root.serif; font.pixelSize: 44; font.weight: Font.DemiBold }
                MouseArea {
                    anchors.fill: parent
                    onClicked: modelData.page === "sleep" ? root.goSleep() : root.go(modelData.page)
                }
            }
        }
    }

    Component {
        id: modelsPanel
        Item {
            width: 858; height: models.y + models.height
            Item {
                id: modelsHead
                                width: 858; height: 44
                Rectangle { width: parent.width; height: 3; color: "black" }
                Rectangle { y: 18; width: 12; height: 12; radius: 6; color: root.accent }
                Text { x: 22; y: 14; text: "NEW MODELS"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 4 }
                Text { y: 14; anchors.right: parent.right
                       text: !live.aiUpdated ? "CHECKING" : root.ago(live.aiUpdated) === "now" ? "LIVE" : "CHECKED " + root.caps(root.ago(live.aiUpdated)) + " AGO"
                       font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: "#777" }
            }
            Item {                                   // the latest drop, big
                id: hero
                anchors.top: modelsHead.bottom; anchors.topMargin: 10
                width: 858; height: root.aiData.length ? 132 : 0
                visible: root.aiData.length > 0
                property var m: root.aiData.length ? root.aiData[0] : ({})
                Text { text: "LATEST DROP  ·  " + root.caps(hero.m.source || "") + "  ·  " + root.caps(root.ago(hero.m.when || ""))
                       font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.accent }
                Text { y: 22; width: parent.width; elide: Text.ElideRight; text: hero.m.title || ""
                       font.family: root.serif; font.pixelSize: 84; font.weight: Font.DemiBold }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc" }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(hero.m.title, hero.m.source, hero.m.summary || "", hero.m.link || "") }
            }
            Column {
                id: models
                anchors.top: hero.bottom; anchors.topMargin: 0
                Repeater {
                    model: root.aiData.slice(1, 4)
                    Item {
                        width: 858; height: 60
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc"; visible: index < 2 }
                        Text { id: idx; anchors.verticalCenter: parent.verticalCenter; width: 62
                               text: "0" + (index + 2); font.family: root.serif; font.pixelSize: 30; color: "#999" }
                        Text { anchors.left: idx.right; anchors.right: meta.left; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                               elide: Text.ElideRight; text: modelData.title; font.family: root.serif; font.pixelSize: 36; font.weight: Font.DemiBold }
                        Column {
                            id: meta; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                            Text { anchors.right: parent.right; text: root.caps(modelData.source); font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2 }
                            Text { anchors.right: parent.right; text: root.caps(root.ago(modelData.when)); font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2; color: "#888" }
                        }
                        MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.source, modelData.summary || "", modelData.link || "") }
                    }
                }
            }
        }
    }
    Component {                              // top headlines from rmnews (feeds.conf)
        id: headlinesPanel
        Item {
            width: 858; height: hlRows.y + hlRows.height
            readonly property var hl: root.newsData
            Item {
                id: hlHead; width: 858; height: 44
                Rectangle { width: parent.width; height: 3; color: "black" }
                Rectangle { y: 18; width: 12; height: 12; radius: 6; color: root.accent }
                Text { x: 22; y: 14; text: "HEADLINES"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 4 }
                Text { y: 14; anchors.right: parent.right; text: sys.newsUpdated ? "UPDATED " + sys.newsUpdated : "WAITING FOR NEWS"
                       font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: "#777" }
            }
            Item {
                id: hlHero; anchors.top: hlHead.bottom; anchors.topMargin: 10; width: 858; height: parent.hl.length ? 150 : 0
                visible: parent.hl.length > 0
                property var m: parent.hl.length ? parent.hl[0] : ({})
                Text { text: root.caps(hlHero.m.feed || "") + (hlHero.m.when ? "  ·  " + root.caps(root.ago(hlHero.m.when)) : "")
                       font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.accent }
                Text { y: 26; width: parent.width; height: 116; wrapMode: Text.WordWrap; maximumLineCount: 3
                       text: hlHero.m.title || ""; font.family: root.serif; font.pixelSize: 50; font.weight: Font.DemiBold; lineHeight: 0.95; fontSizeMode: Text.Fit; minimumPixelSize: 24 }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc" }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(hlHero.m.title, hlHero.m.feed, hlHero.m.summary || "", hlHero.m.link || "") }
            }
            Column {
                id: hlRows; anchors.top: hlHero.bottom
                Repeater {
                    model: parent.parent.hl.slice(1, root.headlineCount)
                    Item {
                        width: 858; height: 60
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc"; visible: index < root.headlineCount - 2 }
                        Text { anchors.left: parent.left; anchors.right: hm.left; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                               elide: Text.ElideRight; text: modelData.title; font.family: root.serif; font.pixelSize: 34; font.weight: Font.DemiBold }
                        Text { id: hm; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: root.caps(modelData.feed || "")
                               font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2; color: "#888" }
                        MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
                    }
                }
                Serif { visible: parent.parent.hl.length === 0; width: 858; font.pixelSize: 30; color: "#777"; topPadding: 20
                        text: "No headlines yet. They arrive with the next news refresh (hourly, or right after Wi-Fi connects)." ; wrapMode: Text.WordWrap }
            }
        }
    }
    Component {                              // 7-day forecast strip
        id: forecastPanel
        Item {
            width: 858; height: 340
            readonly property var days: (root.wxData.daily || []).slice(0, 7)
            Rectangle { width: parent.width; height: 3; color: "black" }
            Rectangle { y: 18; width: 12; height: 12; radius: 6; color: root.blue }
            Text { x: 22; y: 14; text: "THIS WEEK"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 4 }
            Text { y: 14; anchors.right: parent.right; text: root.caps(sys.config.location.name || "set location in settings")
                   font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: "#777" }
            Row {
                y: 60
                Repeater {
                    model: parent.parent.days
                    Item {
                        width: 858 / 7; height: 270
                        readonly property date d: new Date(modelData.date + "T12:00:00")
                        Rectangle { visible: index > 0; width: 1; height: parent.height; color: "#ddd" }
                        Text { y: 6; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: index === 0 ? "TODAY" : root.caps(Qt.formatDate(d, "ddd"))
                               font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2; color: index === 0 ? root.accent : "black" }
                        Text { y: 40; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.high)
                               font.family: root.serif; font.pixelSize: 56; font.weight: Font.DemiBold; color: root.tempColor(modelData.high) }
                        Text { y: 110; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.temp(modelData.low)
                               font.family: root.serif; font.pixelSize: 34; color: "#777" }
                        Text { y: 160; width: parent.width - 8; x: 4; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2
                               text: modelData.text; font.family: root.serif; font.pixelSize: 22; color: "#444" }
                        Text { y: 230; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: modelData.rain + "%"
                               font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; color: modelData.rain >= 50 ? root.blue : "#999" }
                    }
                }
            }
            MouseArea { anchors.fill: parent; onClicked: root.go("weather") }
        }
    }
    Component {                              // most recent reMarkable notebooks (top panel: light, bottom panel: black)
        id: notebooksPanel
        Item {
            id: nbp
            property bool dark: false
            width: 858; height: dark ? (parent ? parent.height : 600) : nbHead.height + 10 + 330
            readonly property var docs: sys.recentDocuments(4)
            Item {
                id: nbHead; width: 858; height: 44
                Rectangle { width: parent.width; height: 3; color: nbp.dark ? "white" : "black" }
                Rectangle { y: 18; width: 12; height: 12; radius: 6; color: root.accent }
                Text { x: 22; y: 14; text: "NOTEBOOKS"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 4; color: nbp.dark ? "white" : "black" }
                Text { y: 14; anchors.right: parent.right; text: "OPEN ALL ›"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: nbp.dark ? "#999" : "#777" }
                MouseArea { anchors.fill: parent; onClicked: sys.openNotebooks() }
            }
            Row {
                anchors.top: nbHead.bottom; anchors.topMargin: 10; spacing: 14
                Repeater {
                    model: nbp.docs
                    Item {
                        width: 204; height: 330
                        Rectangle { width: 204; height: 250; color: nbp.dark ? "#222" : "#f1f1ee"; border.width: 1; border.color: nbp.dark ? "#666" : "#bbb"
                            Image { anchors.fill: parent; anchors.margins: 2; fillMode: Image.PreserveAspectFit; asynchronous: false
                                    source: modelData.thumb ? "file://" + modelData.thumb : "" }
                            Text { visible: !modelData.thumb; anchors.centerIn: parent; text: root.caps(modelData.type || "notes"); font.family: root.sans
                                   font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: "#888" }
                        }
                        Text { y: 256; width: 204; height: 48; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.9
                               text: modelData.name; font.family: root.serif; font.pixelSize: 24; font.weight: Font.DemiBold; color: nbp.dark ? "white" : "black" }
                        Text { y: 306; text: modelData.pages + (modelData.pages === 1 ? " PAGE" : " PAGES"); font.family: root.sans; font.pixelSize: 18
                               font.weight: Font.Bold; font.letterSpacing: 2; color: "#888" }
                        MouseArea { anchors.fill: parent; onClicked: sys.openDocument(modelData.id) }
                    }
                }
            }
            Serif { visible: nbp.docs.length === 0; y: 70; width: 858; font.pixelSize: 30; color: "#777"; wrapMode: Text.WordWrap
                    text: "No notebooks yet. Tap the heading to open the reMarkable app." }
        }
    }
    Loader {
        id: topPanel
        anchors.top: appGrid.bottom; anchors.topMargin: 24
        width: 858
        sourceComponent: root.homeTop === "none" ? null : ({ models: modelsPanel, forecast: forecastPanel, notebooks: notebooksPanel })[root.homeTop] || headlinesPanel
    }

    // ── 112 nearby: halftone fade, then a black panel to the bottom edge ──
    Canvas {
        id: halftone
        anchors.top: topPanel.bottom; anchors.topMargin: 6
        visible: root.homeBottom !== "none"
        x: -48; width: 954; height: 66
        onPaint: {
            var c = getContext("2d"), step = 10
            c.reset(); c.fillStyle = "black"
            for (var y = step / 2; y < height; y += step) {
                var t = y / height, r = Math.max(0.8, t * t * step * 0.78)
                for (var x = ((y / step) % 2 ? step / 2 : 0); x < width + step; x += step) {
                    c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI); c.fill()
                }
            }
        }
    }
    Rectangle {
        visible: root.homeBottom !== "none"
        anchors.top: halftone.bottom
        anchors.bottom: parent.bottom; anchors.bottomMargin: -48
        x: -48; width: 954
        color: "black"
        Component { id: nearbyPanel
            Item {
                width: 858; height: parent ? parent.height : 600
                Text { id: p112; text: "112"; font.family: root.serif; font.pixelSize: 64; font.weight: Font.DemiBold; color: root.accent }
                Text { anchors.left: p112.right; anchors.leftMargin: 18; anchors.baseline: p112.baseline
                       text: "NEARBY"; font.family: root.sans; font.pixelSize: 19; font.weight: Font.Bold; font.letterSpacing: 5; color: "white" }
                Text { anchors.right: parent.right; anchors.baseline: p112.baseline
                       text: root.caps(live.p2000Status); font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#999" }
                Item {
                    anchors.top: p112.bottom; anchors.topMargin: 14; anchors.bottom: parent.bottom
                    width: parent.width; clip: true
                    Column {
                        visible: live.p2000.length === 0
                        spacing: 6
                        Text { text: "All quiet."; font.family: root.serif; font.pixelSize: 54; color: "white" }
                        Text { width: 858; wrapMode: Text.WordWrap; color: "#aaa"; font.family: root.sans; font.pixelSize: 22
                               text: "No emergency calls with a street address near home in the last 7 days." }
                    }
                    Item {                       // only whole entries: one that would run off the bottom is left out
                        id: nbRows; anchors.fill: parent
                        Repeater {
                            model: live.p2000.slice(0, 8)
                            P2000Row { alert: modelData; lines: 1; inverted: true; y: index * (height + 14); visible: y + height <= nbRows.height }
                        }
                    }
                }
            }
        }
        Component {                          // "Today": next holiday, shopping list, habits, quote of the day
            id: todayPanel
            Item {
                width: 858; height: parent ? parent.height : 600
                readonly property var tick: root.now
                readonly property var nextHol: root.nextHoliday(root.now)
                readonly property var shop: { var t = tick; try { return Object.keys(JSON.parse(sys.readData("shopping") || "{}")) } catch (e) { return [] } }
                readonly property int habitsDone: { var t = tick, n = 0, k = Qt.formatDate(root.now, "yyyy-MM-dd"); try { var o = JSON.parse(sys.readData("habits") || "{}"); for (var x in o) if (x.indexOf(k) === 0) n++ } catch (e) {} return n }
                readonly property var q: {
                    var h = quoteFeed.data, today = Qt.formatDate(root.now, "yyyy-MM-dd"), found = null, i
                    if (!h) { try { h = JSON.parse(sys.readData("yrb-quote-history") || "null") } catch (e) {} }
                    if (h) for (i = 0; i < h.length; i++) if (h[i].date === today) found = h[i]
                    if (found) { var t = found.text || ""; if (t.charAt(0) === "“") t = t.substring(1); if (t.length && t.charAt(t.length - 1) === "”") t = t.substring(0, t.length - 1); return [t, found.author || ""] }
                    var s = null
                    s = readStoic()
                    if (s && s.length) {
                        var day = Math.floor(new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()).getTime() / 86400000)
                        var it = s[stoicIndex(s.length, day)], t2 = it.text || ""
                        if (t2.charAt(0) === "“") t2 = t2.substring(1)
                        if (t2.length && t2.charAt(t2.length - 1) === "”") t2 = t2.substring(0, t2.length - 1)
                        return [t2, it.author || ""]
                    }
                    return QD.QUOTES[QD.qotd(root.now)]
                }
                readonly property int qIndex: {
                    var sl = null
                    sl = readStoic()
                    if (!sl || !sl.length) return -1
                    var want = q[0] || ""
                    for (var i = 0; i < sl.length; i++) {
                        var t = sl[i].text || ""
                        if (t.charAt(0) === "“") t = t.substring(1)
                        if (t.length && t.charAt(t.length - 1) === "”") t = t.substring(0, t.length - 1)
                        if (t === want) return i
                    }
                    return -1
                }
                function readStoic() {
                    var out = [], tags = ["a", "b", "c", "d"], k
                    for (k = 0; k < tags.length; k++) {
                        try { var part = JSON.parse(sys.readData("stoic-quotes-" + tags[k]) || "[]"); if (Array.isArray(part)) out = out.concat(part) } catch (e) {}
                    }
                    return out.length ? out : null
                }
                function stoicIndex(n, day) {
                    // fixed-seed shuffle: a different quote every day, no repeats for n days (100 quotes)
                    var a = [], i, x = 123456789
                    for (i = 0; i < n; i++) a.push(i)
                    for (i = n - 1; i > 0; i--) {
                        x = (x * 1103515245 + 12345) % 2147483648
                        var j = x % (i + 1), tmp = a[i]; a[i] = a[j]; a[j] = tmp
                    }
                    return a[((day % n) + n) % n]
                }
                Net { id: quoteFeed; cacheName: "yrb-quote-history"
                      url: "https://raw.githubusercontent.com/jnubian/yrb-newspaper/master/quote-history.json" }
                Component.onCompleted: quoteFeed.load()
                Timer { interval: 3600000; repeat: true; running: true; onTriggered: quoteFeed.load() }
                readonly property var gcal: { var t = tick; try { return JSON.parse(sys.readData("gcal-events") || "[]") } catch (e) { return [] } }
                readonly property var nextCal: {
                    var t = tick, k = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()).getTime()
                    var best = null
                    for (var i = 0; i < gcal.length; i++) {
                        var ev = gcal[i]
                        if (ev.t < k) continue
                        if (ev.t === k && ev.time !== "") {
                            var p = ev.time.split(":")
                            if (ev.t + (parseInt(p[0]) * 3600 + parseInt(p[1]) * 60) * 1000 < root.now.getTime()) continue
                        }
                        if (!best || ev.t < best.t || (ev.t === best.t && ev.time < best.time)) best = ev
                    }
                    return best
                }
                function fmt12(t) { var p = t.split(":"); var h = parseInt(p[0]); var ap = h < 12 ? "AM" : "PM"; var h12 = h % 12 === 0 ? 12 : h % 12; return h12 + ":" + p[1] + " " + ap }
                function calText() {
                    var ev = nextCal
                    if (!ev) return "No upcoming events"
                    var todayK = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()).getTime()
                    var when = ev.t === todayK ? "Today" : Qt.formatDate(new Date(ev.t), "ddd d")
                    return when + (ev.time !== "" ? " · " + fmt12(ev.time) : " · All day") + "  ·  " + ev.title
                }
                function todayText() {
                    var k = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()).getTime(), evs = [], i
                    for (i = 0; i < gcal.length; i++) if (gcal[i].t === k) evs.push(gcal[i])
                    evs.sort(function (x, y) { return (x.time || "99:99") < (y.time || "99:99") ? -1 : 1 })
                    if (!evs.length) return calText()
                    var lines = []
                    for (i = 0; i < Math.min(evs.length, 2); i++) lines.push((evs[i].time ? fmt12(evs[i].time) + " \u00b7 " : "All day \u00b7 ") + evs[i].title)
                    return lines.join("\n") + (evs.length > 2 ? "\n+ " + (evs.length - 2) + " more" : "")
                }
                Text { id: tdh; text: "Today"; font.family: root.serif; font.pixelSize: 46; font.weight: Font.DemiBold; color: "white" }
                Text { anchors.right: parent.right; anchors.baseline: tdh.baseline; text: root.caps(root.longDate(root.now))
                       font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#999" }
                Column {
                    id: todayCol
                    anchors.top: tdh.bottom; anchors.topMargin: 8; width: 858; spacing: 10
                    Row { spacing: 18; visible: root.setting("home.todayHoliday", true) && !!parent.parent.nextHol
                        Text { width: 150; text: "HOLIDAY"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.accent; topPadding: 8 }
                        Text { width: 690; elide: Text.ElideRight; color: "white"; font.family: root.serif; font.pixelSize: 34
                               text: parent.parent.parent.nextHol ? parent.parent.parent.nextHol[1] + "  ·  " + parent.parent.parent.nextHol[2] : "" } }
                    Row { spacing: 18; visible: root.setting("home.todayShopping", true)
                        Text { width: 150; text: "SHOPPING"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.lightGreen; topPadding: 8 }
                        Text { width: 690; elide: Text.ElideRight; color: "white"; font.family: root.serif; font.pixelSize: 34
                               text: parent.parent.parent.shop.length ? parent.parent.parent.shop.length + " to buy: " + parent.parent.parent.shop.join(", ") : "Nothing on the list" } }
                    Row { spacing: 18; visible: root.setting("home.todayHabits", true)
                        Text { width: 150; text: "HABITS"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.amber; topPadding: 8 }
                        Text { width: 690; elide: Text.ElideRight; color: "white"; font.family: root.serif; font.pixelSize: 34
                               text: parent.parent.parent.habitsDone + " done today" } }
                    Row { spacing: 18; visible: root.setting("home.todayCalendar", true)
                        Text { width: 150; text: "CALENDAR"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.blue; topPadding: 8 }
                        Text { width: 690; wrapMode: Text.WordWrap; maximumLineCount: 2; color: "white"; font.family: root.serif; font.pixelSize: 28; fontSizeMode: Text.Fit; minimumPixelSize: 18; lineHeight: 1.05
                               text: parent.parent.parent.todayText() } }
                    Rectangle { width: 858; height: 1; color: "#444"; visible: root.setting("home.todayQuote", true) }
                }
                Text {
                    id: todayQuote
                    visible: root.setting("home.todayQuote", true)
                    anchors.top: todayCol.bottom; anchors.topMargin: 14; anchors.bottom: todayAuthor.top; anchors.bottomMargin: 8
                    anchors.left: parent.left; anchors.right: parent.right
                    wrapMode: Text.WordWrap; color: "white"
                    font.family: root.serif; font.pixelSize: 44; font.italic: true
                    fontSizeMode: Text.Fit; minimumPixelSize: 30
                    text: "“" + parent.q[0] + "”"
                    MouseArea { anchors.fill: parent; onClicked: root.go(parent.parent.qIndex >= 0 ? "app:StoicQuote#q=" + parent.parent.qIndex : "app:StoicQuote") }
                }
                Text {
                    id: todayAuthor
                    visible: root.setting("home.todayQuote", true)
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 4
                    text: root.caps(parent.q[1])
                    font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; font.letterSpacing: 2.5; color: "#999"
                }
            }
        }
        Loader {
            x: 48; y: 30; width: 858; height: parent.height - 60
            sourceComponent: root.homeBottom === "nearby112" ? nearbyPanel : root.homeBottom === "notebooks" ? notebooksPanel : todayPanel
            onLoaded: if (root.homeBottom === "notebooks") item.dark = true
        }
        MouseArea { z: -1; anchors.fill: parent; enabled: root.homeBottom !== "notebooks"; onClicked: root.go(root.homeBottom === "nearby112" ? "p2000" : "app:Quotes") }
    }
}

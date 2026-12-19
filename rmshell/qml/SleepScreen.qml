import QtQuick
// Sleep screen (stays on the glass while suspended).
// home.sleepScreen: "headlines" (default) | "clock" | "quote" | "minimal" | "today" | "picture" | "pictures"
//   home.sleepCount: headlines shown; home.sleepPicture: the picture for "picture" (a file in <RMSHELL_HOME>/pictures);
//   "pictures" shows the next picture each time (the last one shown is kept in data/sleep_picture.json)
// Preview without sleeping: RMSHELL_PAGE=sleep#today (any mode name after the #)
// Everything here is frozen at the moment of sleeping (root.sleptAt): a redraw would keep the tablet from suspending.
import "QuotesData.js" as QD
import "Pictures.js" as Pic
Item {
    id: slr
    readonly property string mode: startPage.indexOf("sleep#") === 0 ? startPage.split("#")[1] : root.setting("home.sleepScreen", "headlines")
    readonly property bool picMode: mode === "picture" || mode === "pictures"
    property string pic: ""                        // set once below, not bound: a new file arriving must not redraw the glass
    // ── live info below "Don't Panic": trains, YRB Radio, calendar, temperature ──
    property var calEvents: []
    readonly property var subArr: subFeed.data && subFeed.data.data && subFeed.data.data.arrivals ? subFeed.data.data.arrivals : null
    readonly property var upTrains: subArr && subArr.uptown ? subArr.uptown.slice(0, 2) : []
    readonly property var downTrains: subArr && subArr.downtown ? subArr.downtown.slice(0, 2) : []
    readonly property var nowSong: azFeed.data && azFeed.data.now_playing ? azFeed.data.now_playing.song : null
    readonly property string songLine: nowSong ? ((nowSong.artist || "") + (nowSong.artist && nowSong.title ? " \u2014 " : "") + (nowSong.title || "")) : "YRB Radio"
    readonly property string artUrl: nowSong && nowSong.art ? nowSong.art : ""
    readonly property var threeHeadlines: {
        var src = sys.headlines || [], out = [], seen = {}, i
        for (i = 0; i < src.length && out.length < 3; i++) { var f = src[i].feed || ""; if (!seen[f]) { seen[f] = 1; out.push(src[i]) } }
        if (out.length < 3) for (i = 0; i < src.length && out.length < 3; i++) if (out.indexOf(src[i]) < 0) out.push(src[i])
        return out
    }
    readonly property string tempLine: live.weather && live.weather.temp !== undefined ? root.temp(live.weather.temp) : "--"
    function fmt12(t) { var p = String(t).split(":"); var h = parseInt(p[0]); var ap = h < 12 ? "AM" : "PM"; var h12 = h % 12 === 0 ? 12 : h % 12; return h12 + ":" + p[1] + " " + ap }
    function dayKeyOf(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime() }
    function refreshCal() {
        try { var c = JSON.parse(sys.readData("gcal-events") || "[]"); calEvents = Array.isArray(c) ? c : [] } catch (e) { calEvents = [] }
    }
    readonly property string calLine: {
        var base = root.sleptAt, k = dayKeyOf(base), ev = null, i, e
        for (i = 0; i < calEvents.length; i++) {
            e = calEvents[i]
            if (!e || e.t < k) continue
            if (e.t === k && e.time !== "") {
                var p = String(e.time).split(":")
                if (e.t + (parseInt(p[0]) * 3600 + parseInt(p[1]) * 60) * 1000 < base.getTime()) continue
            }
            ev = e; break
        }
        if (!ev) return "No upcoming events"
        var when = ev.t === k ? "Today" : Qt.formatDate(new Date(ev.t), "ddd d")
        return when + (ev.time ? " \u00b7 " + fmt12(ev.time) : " \u00b7 All day") + " \u00b7 " + (ev.title || "(no title)")
    }
    function trainMins(m) { var v = Math.max(0, Math.round(m || 0)); return v === 0 ? "NOW" : String(v) + " min" }
    function lineColor(route) { return route === "R" ? "#F6BC26" : "#EB6800" }
    Net { id: subFeed; url: "https://nyc-subway-status.com/api/stops/roosevelt-island" }
    Net { id: azFeed; cacheName: "yrb-radio-nowplaying"
          url: "https://a4.asurahosting.com/api/nowplaying/yrb_radio" }
    Component.onCompleted: {
        slr.refreshCal(); subFeed.load(); azFeed.load()
        if (!picMode) return
        var last = ""
        try { last = JSON.parse(sys.readData("sleep_picture") || "{}").last || "" } catch (e) {}
        pic = Pic.choose(mode, web.pictures, root.setting("home.sleepPicture", ""), last)
        if (mode === "pictures" && pic !== "") sys.writeData("sleep_picture", JSON.stringify({ last: pic }))
    }

    Column {
        id: sl
        visible: !slr.picMode || slr.pic === ""       // no pictures yet: the plain screen
        spacing: 30
        readonly property string mode: slr.mode
        readonly property bool today: mode === "today"
        readonly property bool hasWx: live.weather.temp !== undefined && !!(sys.config.location && sys.config.location.name || live.weather.daily)
        readonly property var days: (live.weather.daily || []).slice(1, 4)
        readonly property var nextHol: root.nextHoliday(root.sleptAt)
        readonly property var news: slr.threeHeadlines
        readonly property var q: QD.QUOTES[QD.qotd(root.sleptAt)]
        Item { visible: !sl.today; width: 1; height: mode === "clock" ? 60 : 120 }
        Text { visible: !sl.today; text: "Don't Panic"; font.family: root.serif; font.pixelSize: mode === "clock" ? 64 : 120; font.weight: Font.DemiBold }
        Text { visible: mode !== "clock" && !sl.today; text: root.longDate(root.sleptAt) + " · " + root.clock(root.sleptAt); font.family: root.serif; font.pixelSize: 44 }   // frozen: a redraw would restart the PMIC timer
        Rectangle { visible: mode !== "minimal" && mode !== "clock" && !sl.today; width: 858; height: 3; color: "black" }
        Column {
            visible: sl.mode === "headlines"; width: 858; spacing: 12
            Row {
                width: 858; spacing: 24
                Column {
                    width: 260; spacing: 2
                    Caps { text: "TEMP"; color: "#777" }
                    Text { text: slr.tempLine; font.family: root.serif; font.pixelSize: 72; font.weight: Font.DemiBold }
                }
                Column {
                    width: 574; spacing: 4
                    Caps { text: "CALENDAR"; color: "#777" }
                    Text { width: parent.width; height: 54; wrapMode: Text.WordWrap; maximumLineCount: 2
                           font.family: "Noto Sans"; font.pixelSize: 25; color: "black"
                           fontSizeMode: Text.Fit; minimumPixelSize: 18; lineHeight: 1.08
                           text: slr.calLine }
                }
            }
            Rectangle { width: 858; height: 1; color: "#bbb" }
            Column {
                width: 858; spacing: 10
                Image { width: 292; height: slr.artUrl !== "" ? 292 : 0; fillMode: Image.PreserveAspectCrop; asynchronous: true
                        source: slr.artUrl; visible: slr.artUrl !== "" }
                Caps { text: "NOW PLAYING \u00b7 YRB RADIO"; color: "#777" }
                Text { width: 858; height: 64; wrapMode: Text.WordWrap; maximumLineCount: 2
                       font.family: "Noto Sans"; font.pixelSize: 29; font.weight: Font.DemiBold
                       fontSizeMode: Text.Fit; minimumPixelSize: 19; lineHeight: 1.08
                       text: slr.songLine }
            }
            Rectangle { width: 858; height: 1; color: "#bbb" }
            Row {
                width: 858; spacing: 24
                Column {
                    width: 417; spacing: 6
                    Caps { text: "UPTOWN"; color: "#777"; font.pixelSize: 22 }
                    Repeater {
                        model: slr.upTrains
                        Row {
                            spacing: 12; height: 64
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; radius: 12; color: slr.lineColor(modelData.route_id)
                                Text { anchors.centerIn: parent; text: modelData.route_id || "?"; color: "white"
                                       font.family: "Noto Sans"; font.pixelSize: 30; font.weight: Font.Bold } }
                            Column { width: 349; spacing: 0; anchors.verticalCenter: parent.verticalCenter
                                Text { text: slr.trainMins(modelData.minutes_away)
                                       font.family: "Noto Sans"; font.pixelSize: 30; font.weight: Font.DemiBold; color: "black" }
                                Text { width: parent.width; elide: Text.ElideRight; text: modelData.headsign || ""
                                       font.family: "Noto Sans"; font.pixelSize: 20; color: "#555" }
                            }
                        }
                    }
                    Caps { visible: slr.upTrains.length === 0; text: "No trains announced"; color: "#999"; font.pixelSize: 20 }
                }
                Column {
                    width: 417; spacing: 6
                    Caps { text: "DOWNTOWN"; color: "#777"; font.pixelSize: 22 }
                    Repeater {
                        model: slr.downTrains
                        Row {
                            spacing: 12; height: 64
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; radius: 12; color: slr.lineColor(modelData.route_id)
                                Text { anchors.centerIn: parent; text: modelData.route_id || "?"; color: "white"
                                       font.family: "Noto Sans"; font.pixelSize: 30; font.weight: Font.Bold } }
                            Column { width: 349; spacing: 0; anchors.verticalCenter: parent.verticalCenter
                                Text { text: slr.trainMins(modelData.minutes_away)
                                       font.family: "Noto Sans"; font.pixelSize: 30; font.weight: Font.DemiBold; color: "black" }
                                Text { width: parent.width; elide: Text.ElideRight; text: modelData.headsign || ""
                                       font.family: "Noto Sans"; font.pixelSize: 20; color: "#555" }
                            }
                        }
                    }
                    Caps { visible: slr.downTrains.length === 0; text: "No trains announced"; color: "#999"; font.pixelSize: 20 }
                }
            }
            Rectangle { width: 858; height: 1; color: "#bbb" }
        }
        Repeater {
            model: sl.mode === "headlines" ? slr.threeHeadlines : []
            Column {
                width: 858; spacing: 2
                Text { text: modelData.feed.toUpperCase(); font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; color: "#555"; font.letterSpacing: 2 }
                Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                       text: modelData.title; font.family: root.serif; font.pixelSize: 38 }
            }
        }
        Column {                                       // "Today": a Kindle-style cover (no big clock: it would be wrong while asleep)
            visible: sl.today; width: 858; spacing: 20
            Item { width: 1; height: 50 }
            Text { width: 858; text: Qt.formatDate(root.sleptAt, "dddd"); font.family: root.serif; font.pixelSize: 130; font.weight: Font.DemiBold }
            Text { width: 858; text: root.fullDate(root.sleptAt); font.family: root.serif; font.pixelSize: 56 }
            Text { text: "Don't Panic since " + root.clock(root.sleptAt); font.family: root.sans; font.pixelSize: 26; color: "#555" }
            Rectangle { width: 858; height: 3; color: "black" }
            Column {
                width: 858; spacing: 8
                Row {
                    spacing: 18
                    Text { width: 170; text: "CALENDAR"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; color: root.blue; topPadding: 6 }
                    Text { width: 670; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: 28
                           fontSizeMode: Text.Fit; minimumPixelSize: 18; text: slr.calLine }
                }
                Column {
                    width: 858; spacing: 8
                    Image { width: 236; height: slr.artUrl !== "" ? 236 : 0; fillMode: Image.PreserveAspectCrop; asynchronous: true
                            source: slr.artUrl; visible: slr.artUrl !== "" }
                    Caps { text: "NOW PLAYING \u00b7 YRB RADIO"; color: "#777" }
                    Text { width: 858; height: 44; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: 28; font.weight: Font.DemiBold
                           fontSizeMode: Text.Fit; minimumPixelSize: 18; text: slr.songLine }
                }
            Row {
                width: 858; spacing: 24
                Column {
                    width: 417; spacing: 6
                    Caps { text: "UPTOWN"; color: "#777"; font.pixelSize: 22 }
                    Repeater {
                        model: slr.upTrains
                        Row {
                            spacing: 12; height: 64
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; radius: 12; color: slr.lineColor(modelData.route_id)
                                Text { anchors.centerIn: parent; text: modelData.route_id || "?"; color: "white"
                                       font.family: "Noto Sans"; font.pixelSize: 30; font.weight: Font.Bold } }
                            Column { width: 349; spacing: 0; anchors.verticalCenter: parent.verticalCenter
                                Text { text: slr.trainMins(modelData.minutes_away)
                                       font.family: "Noto Sans"; font.pixelSize: 30; font.weight: Font.DemiBold; color: "black" }
                                Text { width: parent.width; elide: Text.ElideRight; text: modelData.headsign || ""
                                       font.family: "Noto Sans"; font.pixelSize: 20; color: "#555" }
                            }
                        }
                    }
                    Caps { visible: slr.upTrains.length === 0; text: "No trains announced"; color: "#999"; font.pixelSize: 20 }
                }
                Column {
                    width: 417; spacing: 6
                    Caps { text: "DOWNTOWN"; color: "#777"; font.pixelSize: 22 }
                    Repeater {
                        model: slr.downTrains
                        Row {
                            spacing: 12; height: 64
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 56; height: 56; radius: 12; color: slr.lineColor(modelData.route_id)
                                Text { anchors.centerIn: parent; text: modelData.route_id || "?"; color: "white"
                                       font.family: "Noto Sans"; font.pixelSize: 30; font.weight: Font.Bold } }
                            Column { width: 349; spacing: 0; anchors.verticalCenter: parent.verticalCenter
                                Text { text: slr.trainMins(modelData.minutes_away)
                                       font.family: "Noto Sans"; font.pixelSize: 30; font.weight: Font.DemiBold; color: "black" }
                                Text { width: parent.width; elide: Text.ElideRight; text: modelData.headsign || ""
                                       font.family: "Noto Sans"; font.pixelSize: 20; color: "#555" }
                            }
                        }
                    }
                    Caps { visible: slr.downTrains.length === 0; text: "No trains announced"; color: "#999"; font.pixelSize: 20 }
                }
            }
            }
            Column {                                   // weather: today, then the next three days
                visible: sl.hasWx; width: 858; spacing: 14
                Row {
                    spacing: 30
                    Text { text: root.temp(live.weather.temp); font.family: root.serif; font.pixelSize: 110; font.weight: Font.DemiBold }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text { text: live.weather.text || ""; font.family: root.serif; font.pixelSize: 40 }
                        Text { text: "High " + root.temp(live.weather.high) + "   Low " + root.temp(live.weather.low); font.family: root.sans; font.pixelSize: 28; color: "#555" }
                    }
                }
                Row {
                    Repeater {
                        model: sl.days
                        Column {
                            width: 858 / 3; spacing: 2
                            Text { text: root.caps(Qt.formatDate(new Date(modelData.date + "T12:00:00"), "ddd")); font.family: root.sans; font.pixelSize: 20; font.weight: Font.Bold; font.letterSpacing: 2; color: "#555" }
                            Text { text: root.temp(modelData.high) + "  " + root.temp(modelData.low); font.family: root.serif; font.pixelSize: 38 }
                            Text { width: parent.width - 16; elide: Text.ElideRight; text: modelData.text || ""; font.family: root.serif; font.pixelSize: 22; color: "#555" }
                        }
                    }
                }
                Rectangle { width: 858; height: 1; color: "#999" }
            }
            Row {
                visible: !!sl.nextHol && root.setting("home.todayHoliday", true); spacing: 18
                Text { width: 150; text: "HOLIDAY"; font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; topPadding: 8 }
                Text { width: 690; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: 34
                       text: sl.nextHol ? sl.nextHol[1] + "  ·  " + sl.nextHol[2] : "" }
            }
            Column {
                visible: sl.news.length > 0; width: 858; spacing: 14
                Repeater {
                    model: sl.news
                    Column {
                        width: 858; spacing: 2
                        Text { text: modelData.feed.toUpperCase(); font.family: root.sans; font.pixelSize: 18; font.weight: Font.Bold; color: "#555"; font.letterSpacing: 2 }
                        Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; text: modelData.title; font.family: root.serif; font.pixelSize: 34 }
                    }
                }
            }
            Text { visible: sys.battery >= 0; text: "Battery " + sys.battery + "%" + (sys.charging ? " · charging" : "") + (sys.marker >= 0 ? "  ·  Marker " + sys.marker + "%" : ""); font.family: root.sans; font.pixelSize: 24; color: "#555" }
        }
        Column {                                       // big clock
            visible: sl.mode === "clock"; width: 858; spacing: 10
            Item { width: 1; height: 120 }
            Text { width: 858; horizontalAlignment: Text.AlignHCenter; text: root.clock(root.sleptAt)
                   font.family: root.serif; font.pixelSize: root.clock24 ? 300 : 230; font.weight: Font.DemiBold }
            Text { width: 858; horizontalAlignment: Text.AlignHCenter; text: root.longDate(root.sleptAt); font.family: root.serif; font.pixelSize: 56 }
            Item { width: 1; height: 40 }
            Rectangle { width: 858; height: 3; color: "black" }
        }
        Column {                                       // quote of the day
            visible: sl.mode === "quote"; width: 858; spacing: 20
            Item { width: 1; height: 60 }
            Text { width: 858; wrapMode: Text.WordWrap; text: "“" + sl.q[0] + "”"; font.family: root.serif; font.pixelSize: 58; font.italic: true }
            Text { text: root.caps(sl.q[1]); font.family: root.sans; font.pixelSize: 22; font.weight: Font.Bold; font.letterSpacing: 3; color: "#555" }
        }
        Item { width: 1; height: sl.today ? 10 : 40 }
        Text { visible: slr.picMode; width: 858; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: 34
               text: "No pictures yet. Send some from your phone (Settings › Phone page) or over Bluetooth." }
        Text { text: "Press the power button to wake"; font.family: root.sans; font.pixelSize: 28; color: "#555" }
    }

    // A picture filling the whole glass (the page sits 48 px inside the screen edge), in colour, with a small
    // white label at the bottom for the time it went to sleep and the battery.
    Item {
        visible: slr.pic !== ""
        x: -48; y: -48; width: root.width; height: root.height
        Rectangle { anchors.fill: parent; color: "white" }
        Image {
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop; horizontalAlignment: Image.AlignHCenter; verticalAlignment: Image.AlignVCenter
            asynchronous: false; cache: false; autoTransform: true; smooth: true
            sourceSize: Qt.size(954, 1696)
            source: slr.pic !== "" ? web.pictureUrl(slr.pic) : ""
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 32
            width: stat.implicitWidth + 44; height: stat.implicitHeight + 18; radius: height / 2
            color: "white"; border.color: "#222"; border.width: 1
            Text {
                id: stat; anchors.centerIn: parent
                text: root.clock(root.sleptAt) + "  ·  " + root.longDate(root.sleptAt)
                      + (sys.battery >= 0 ? "  ·  Battery " + sys.battery + "%" + (sys.charging ? " charging" : "") : "")
                font.family: root.sans; font.pixelSize: 24; color: "#111"
            }
        }
    }
}

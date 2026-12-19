import QtQuick 2.0
import "EarthLive.js" as EL

// YRB Radio — same layout as The Daily's radio pages:
//   page 1: stats line, LIVE NOW, listener map, LAST 24 HOURS · CITIES & COUNTRIES
//   page 2: NOW PLAYING, LAST 5 SONGS
// Data: AzuraCast now-playing (songs, current listeners) + YRB listeners
// service (last-24-hours listeners, live cities, map dots).
Item {
    id: yr
    width: 858
    property int pageNo: 0    // 0 = listeners (like The Daily), 1 = on air

    readonly property var az: azFeed.data
    readonly property var nowSong: az && az.now_playing ? az.now_playing.song : null
    readonly property var hist: az && az.song_history ? az.song_history : []
    readonly property var cur: az && az.listeners ? az.listeners.current : null
    readonly property var ls: lsFeed.data
    readonly property var act: ls && ls.active ? ls.active : []
    readonly property var last24: ls && ls.listeners24h !== undefined ? ls.listeners24h : (ls && ls.active ? ls.active.length : null)
    readonly property var listeningNow: ls && ls.listening !== undefined ? ls.listening : cur
    readonly property var countriesAll: ls && ls.stats ? ls.stats.countries : null

    function shown(v) { return v === undefined || v === null ? "—" : String(v) }
    function clockOf(ts) {
        var d = new Date((ts || 0) * 1000)
        return isNaN(d.getTime()) ? "" : root.clock(d)
    }
    function liveNow() {
        var out = [], seen = {}
        for (var i = 0; i < act.length; i++) {
            if (!act[i][5]) continue
            var k = act[i][2] + " · " + act[i][3]
            if (seen[k]) continue
            seen[k] = true; out.push(k)
        }
        return out
    }
    function cities() {
        var seen = {}, out = []
        var sorted = act.slice().sort(function(a, b) { return a[3] < b[3] ? -1 : a[3] > b[3] ? 1 : (a[2] < b[2] ? -1 : a[2] > b[2] ? 1 : 0) })
        for (var i = 0; i < sorted.length; i++) {
            var k = sorted[i][2] + " · " + sorted[i][3]
            if (seen[k]) continue
            seen[k] = true; out.push(k)
        }
        return out
    }
    function drawMap() {
        var c = mapCanvas.getContext("2d"); c.reset()
        var W = mapCanvas.width, H = mapCanvas.height
        c.fillStyle = "white"; c.fillRect(0, 0, W, H)
        c.fillStyle = "#ffffff"; c.strokeStyle = "black"; c.lineWidth = 1.3
        EL.land().forEach(function(p) {
            c.beginPath()
            p.forEach(function(pt, k) { var x = EL.px(pt[0], W), y = EL.py(pt[1], W); if (k === 0) c.moveTo(x, y); else c.lineTo(x, y) })
            c.closePath(); c.fill(); c.stroke()
        })
        for (var pass = 0; pass < 2; pass++) {
            for (var i = 0; i < act.length; i++) {
                var a = act[i], live = a[5] === 1
                if ((pass === 0) === live) continue
                var x = EL.px(a[1], W), y = EL.py(a[0], W)
                if (y < 0 || y > H) continue
                c.fillStyle = "black"
                c.beginPath(); c.arc(x, y, live ? 6 : 4.5, 0, 2 * Math.PI); c.fill()
            }
        }
        c.strokeStyle = "black"; c.lineWidth = 2; c.strokeRect(1, 1, W - 2, H - 2)
    }
    function refresh() { azFeed.data = null; lsFeed.data = null; azFeed.load(); lsFeed.load() }

    Net { id: azFeed; cacheName: "yrb-radio-nowplaying"
          url: "https://a4.asurahosting.com/api/nowplaying/yrb_radio" }
    Net { id: lsFeed; cacheName: "yrb-radio-listeners"
          url: "https://yrbmag.com/radio/listeners.php?format=live" }
    Component.onCompleted: { azFeed.load(); lsFeed.load() }
    Timer { interval: 60000; repeat: true; running: true; onTriggered: { azFeed.load(); lsFeed.load() } }
    onPageNoChanged: if (pageNo === 0) mapCanvas.requestPaint()

    AppHeader {
        id: hd
        title: "ON YRB RADIO"
        note: azFeed.status === "ok" ? "LIVE"
            : azFeed.status === "cached" ? "SAVED"
            : azFeed.status === "error" ? "NO SIGNAL" : "LOADING"
    }

    // ── page 1 (of 2): listeners — like The Daily's YRB RADIO · LISTENERS page ──
    Item {
        id: page0
        visible: yr.pageNo === 0
        anchors.top: hd.bottom; anchors.bottom: navRow.top; anchors.bottomMargin: 16
        anchors.left: parent.left; anchors.right: parent.right
        Column {
            anchors.top: parent.top; anchors.topMargin: 14; width: 858; spacing: 10
            Text {
                width: 858
                text: "NOW " + yr.shown(yr.listeningNow) + " · LAST 24 HOURS " + yr.shown(yr.last24) + " · COUNTRIES " + yr.shown(yr.countriesAll)
                font.family: "Noto Sans"; font.pixelSize: 29; font.weight: Font.DemiBold; color: "black"
            }
            Item {
                width: 858; height: 38
                Text { width: 858; text: "▶ MP3 STREAM · https://a4.asurahosting.com:7130/radio.mp3"; font.family: "Noto Sans"; font.pixelSize: 22; color: "#444" }
                MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.openBrowser("https://a4.asurahosting.com:7130/radio.mp3") } }
            }
            Caps { text: "LIVE NOW"; color: "#777"; font.pixelSize: 23; font.letterSpacing: 3 }
            Text {
                visible: yr.liveNow().length > 0
                width: 858; height: 160
                wrapMode: Text.WordWrap
                fontSizeMode: Text.Fit; minimumPixelSize: 20
                text: yr.liveNow().join("\n")
                font.family: "Noto Sans"; font.pixelSize: 31; lineHeight: 1.3; color: "black"
            }
            Caps { visible: yr.liveNow().length === 0; text: "No one listening right now"; color: "#777"; font.pixelSize: 25 }
            Canvas {
                id: mapCanvas
                width: 858; height: EL.mapH(858) + 2
                property var a: yr.act
                onAChanged: requestPaint()
                onPaint: yr.drawMap()
            }
            Caps { text: "LAST 24 HOURS · CITIES & COUNTRIES"; color: "#777"; font.pixelSize: 23; font.letterSpacing: 3 }
            Row {
                spacing: 16
                Column {
                    width: 421
                    Repeater {
                        model: yr.cities().slice(0, 15)
                        Text { width: 421; elide: Text.ElideRight; text: modelData; font.family: "Noto Sans"; font.pixelSize: 25; color: "#222" }
                    }
                }
                Column {
                    width: 421
                    Repeater {
                        model: yr.cities().slice(15, 30)
                        Text { width: 421; elide: Text.ElideRight; text: modelData; font.family: "Noto Sans"; font.pixelSize: 25; color: "#222" }
                    }
                }
            }
            Caps { visible: yr.cities().length > 30; text: "+" + (yr.cities().length - 30) + " MORE"; color: "#999"; font.pixelSize: 21 }
        }
    }

    // ── page 2 (of 2): on air — like The Daily's YRB RADIO · ON AIR page ──
    Item {
        id: page1
        visible: yr.pageNo === 1
        anchors.top: hd.bottom; anchors.bottom: navRow.top; anchors.bottomMargin: 16
        anchors.left: parent.left; anchors.right: parent.right
        Column {
            anchors.top: parent.top; anchors.topMargin: 14; width: 858; spacing: 24
            Column {
                visible: yr.nowSong !== null
                width: 858
                Caps { text: "NOW PLAYING"; color: "#777"; font.pixelSize: 36; font.letterSpacing: 3 }
                Text { width: 858; height: 96; verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.Fit; minimumPixelSize: 36; text: yr.nowSong ? (yr.nowSong.artist || "") : ""
                       font.family: "Noto Sans"; font.pixelSize: 72; font.weight: Font.DemiBold }
                Text { width: 858; height: 150; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; maximumLineCount: 3; fontSizeMode: Text.Fit; minimumPixelSize: 28; text: yr.nowSong ? (yr.nowSong.title || "") : ""
                       font.family: "Noto Sans"; font.pixelSize: 56; color: "#444" }
            }
            Column {
                width: 858
                Caps { text: "LAST 5 SONGS"; color: "#777"; font.pixelSize: 36; font.letterSpacing: 3 }
                Repeater {
                    model: yr.hist.slice(0, 5)
                    Item {
                        width: 858; height: 140
                        Text { width: 660; height: parent.height; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; maximumLineCount: 3; fontSizeMode: Text.Fit; minimumPixelSize: 22
                               text: ((modelData.song && modelData.song.artist) || "") + " — " + ((modelData.song && modelData.song.title) || "")
                               font.family: "Noto Sans"; font.pixelSize: 50 }
                        Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                               text: yr.clockOf(modelData.played_at)
                               font.family: "Noto Sans"; font.pixelSize: 36; color: "#777" }
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ddd" }
                    }
                }
                Caps { visible: yr.hist.length === 0; height: 56; text: "No songs yet"
                       color: "#777"; font.pixelSize: 32 }
            }
            Text {
                width: 858; horizontalAlignment: Text.AlignHCenter; topPadding: 24
                text: "HAVE A GREAT DAY!"
                font.family: "Noto Sans"; font.pixelSize: 52; font.weight: Font.DemiBold; font.letterSpacing: 2; color: "black"
            }
            Caps { visible: !yr.az; text: "No radio data yet. Connect to Wi-Fi and tap Refresh."
                   color: "#777"; font.pixelSize: 32 }
        }
    }

    Row {
        id: navRow
        anchors.bottom: parent.bottom; anchors.bottomMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; spacing: 16
        Btn { width: 170; size: 33; label: "Refresh"; onClicked: yr.refresh() }
        Btn { width: 170; size: 33; label: "‹ Prev"; dim: yr.pageNo === 0; onClicked: yr.pageNo = 0 }
        Text { width: 110; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignHCenter
               text: (yr.pageNo + 1) + " / 2"; font.family: "Noto Sans"; font.pixelSize: 27; color: "#777" }
        Btn { width: 170; size: 33; label: "Next ›"; dim: yr.pageNo >= 1; onClicked: yr.pageNo = 1 }
    }
}

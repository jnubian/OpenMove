import QtQuick
// Radio: internet radio stations from the free, open Radio Browser directory (radio-browser.info), played on
// Bluetooth headphones or a speaker by the C++ `player`. MP3 streams only (the player decodes MP3).
// Data: data/radio.json {favs: [station]}, data/radio_cache.json {<tab key>: {label, items}} (last results, shown at once).
Item {
    id: ra
    readonly property var pl: typeof player !== "undefined" ? player : null
    readonly property bool ok: pl !== null && pl.available
    readonly property bool btOn: bt.state === "on"
    readonly property bool onRadio: ok && pl.source === "radio" && (pl.state === "playing" || pl.state === "paused" || pl.state === "loading" || pl.state === "error")
    readonly property string country: String(root.setting("region.country", "") || "").toUpperCase()
    readonly property var servers: ["https://de1.api.radio-browser.info", "https://de2.api.radio-browser.info"]

    property string tab: "popular"        // popular | near | search | favs
    property bool typing: false
    property string query: ""
    property var results: []              // stations shown for the current tab (not favs)
    property string rstatus: ""           // "" | loading | empty | error
    property string rerror: ""
    property bool fromCache: false
    property int ticket: 0
    property var favs: []
    property string curUrl: ""
    property int pageNo: 0
    readonly property var list: tab === "favs" ? favs : results
    readonly property int perPage: 7
    readonly property int pages: Math.max(1, Math.ceil(list.length / perPage))
    readonly property var rows: list.slice(pageNo * perPage, pageNo * perPage + perPage)
    onPagesChanged: if (pageNo >= pages) pageNo = pages - 1
    Connections { target: root; function onPageTurn(d) { if (!ra.typing) ra.pageNo = Math.max(0, Math.min(ra.pages - 1, ra.pageNo + d)) } }

    Component.onCompleted: {
        try { var d = JSON.parse(sys.readData("radio") || "{}"); favs = Array.isArray(d.favs) ? d.favs : [] } catch (e) { favs = [] }
        var c = cache()
        if (c.last && c.last.q) query = c.last.q
        show(c.last && c.last.tab && (c.last.tab !== "near" || country) ? c.last.tab : "popular")
    }

    function cache() { try { var c = JSON.parse(sys.readData("radio_cache") || "{}"); return c && typeof c === "object" ? c : {} } catch (e) { return {} } }
    function slim(s) {
        var tags = String(s.tags || "").split(",").map(function (t) { return t.trim() }).filter(function (t) { return t }).slice(0, 3)
        return { id: s.stationuuid || "", name: String(s.name || "").trim() || "Unnamed station", url: s.url_resolved || "",
                 country: s.country || "", cc: s.countrycode || "", tags: tags.join(", "), bitrate: s.bitrate || 0 }
    }
    function params(key) {
        var p = "codec=MP3&hidebroken=true&order=clickcount&reverse=true&limit=40"
        if (key === "near") p += "&countrycode=" + encodeURIComponent(country)
        if (key === "search") p += "&name=" + encodeURIComponent(query)
        return p
    }
    function label(key) {
        return key === "near" ? root.t("Most listened in %1", country) : key === "search" ? root.t("Search: %1", query) : root.t("Most listened worldwide")
    }

    // switch tab: show cached results at once, then refresh from the network
    function show(key) {
        tab = key; pageNo = 0; typing = false
        if (key === "favs") return
        var c = cache()[key]
        if (c && Array.isArray(c.items) && (key !== "search" || c.q === query) && (key !== "near" || c.q === country)) { results = c.items; fromCache = true; rstatus = c.items.length ? "" : "empty" }
        else { results = []; fromCache = false }
        if (key === "search" && !query) { rstatus = ""; return }
        fetch(key, 0)
    }
    function fetch(key, server) {
        var my = ++ticket
        if (!results.length) rstatus = "loading"
        rerror = ""
        var x = new XMLHttpRequest()
        watchdog.req = x; watchdog.ticket = my; watchdog.restart()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE || my !== ticket) return
            watchdog.stop()
            var items = null
            if (x.status === 200) {
                try {
                    var seen = {}
                    items = JSON.parse(x.responseText).filter(function (s) {
                        var u = s.url_resolved || ""
                        if (!u || String(s.codec).toUpperCase() !== "MP3" || seen[u]) return false
                        seen[u] = true; return true
                    }).map(slim)
                } catch (e) { items = null }
            }
            if (items === null && server + 1 < servers.length) { fetch(key, server + 1); return }
            if (items === null) {
                rerror = x.status === 0 ? root.t("Couldn't reach Radio Browser. Check the Wi-Fi connection.") : root.t("Radio Browser answered with an error (%1). Try again later.", x.status)
                rstatus = results.length ? "" : "error"
                return
            }
            results = items; fromCache = false
            rstatus = items.length ? "" : "empty"
            var c = cache()
            c[key] = { label: label(key), q: key === "search" ? query : key === "near" ? country : "", items: items }
            c.last = { tab: key, q: query }
            sys.writeData("radio_cache", JSON.stringify(c))
        }
        x.open("GET", servers[server] + "/json/stations/search?" + params(key))
        x.send()
    }
    // no answer in 15 s: give up on this request (and ignore it if it answers later)
    Timer { id: watchdog; property var req: null; property int ticket: 0; interval: 15000
        onTriggered: {
            if (ticket !== ra.ticket) return
            ra.ticket++
            if (req) req.abort()
            ra.rerror = root.t("Radio Browser didn't answer. Check the Wi-Fi connection.")
            ra.rstatus = ra.results.length ? "" : "error"
        } }

    function search() {
        var q = kb.text.trim()
        typing = false
        if (!q) return
        query = q
        show("search")
    }
    function isFav(s) { for (var i = 0; i < favs.length; i++) if (favs[i].url === s.url) return true; return false }
    function toggleFav(s) {
        var a = favs.filter(function (f) { return f.url !== s.url })
        if (a.length === favs.length) a.push(s)
        favs = a
        sys.writeData("radio", JSON.stringify({ favs: a }))
        if (tab === "favs" && pageNo >= pages) pageNo = pages - 1
    }
    function play(s) {
        if (!ok) return
        curUrl = s.url
        pl.playUrl(s.url, s.name)
        if (s.id) {   // Radio Browser counts a "click" so popular stations stay findable for everyone
            var x = new XMLHttpRequest(); x.open("GET", servers[0] + "/json/url/" + encodeURIComponent(s.id)); x.send()
        }
    }

    AppHeader { id: hd; title: root.t("Radio"); note: root.t("RADIO BROWSER") }

    Column {
        id: topCol; y: hd.height + 6; width: 858; spacing: 16
        // why there is no sound
        Rectangle {
            visible: !ra.ok || !ra.btOn || !ra.pl.headphones; width: 858; height: 96; radius: 14; color: "black"
            Text { x: 24; width: ra.ok ? 530 : 810; anchors.verticalCenter: parent.verticalCenter; wrapMode: Text.WordWrap; color: "white"
                   font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.DemiBold; maximumLineCount: 2; elide: Text.ElideRight
                   text: !ra.ok ? root.t("Headphone audio isn't installed: open Music, or Settings › Bluetooth, to install it.")
                        : !ra.btOn ? root.t("Bluetooth is off. Turn it on to listen on headphones or a speaker.")
                        : root.t("Connect Bluetooth headphones or a speaker: Settings › Bluetooth") }
            Rectangle { visible: ra.ok; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
                        width: 260; height: 68; radius: 12; color: "white"
                Text { anchors.centerIn: parent; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Bold
                       text: !ra.btOn ? (bt.state === "starting" ? root.t("Starting…") : root.t("Turn on")) : root.t("Bluetooth ›") }
                MouseArea { anchors.fill: parent
                    onClicked: { root.touch(); if (!ra.btOn) { root.setSetting("bt.on", true); bt.setOn(true) } else root.go("app:Settings#Bluetooth") } }
            }
        }
        Row {
            visible: !ra.typing; spacing: 14
            readonly property int w: ra.country ? 204 : 276
            Btn { width: parent.w; height: 88; size: 27; label: root.t("Popular"); filled: ra.tab === "popular"; onClicked: ra.show("popular") }
            Btn { visible: ra.country !== ""; width: visible ? parent.w : 0; height: 88; size: 27; label: root.t("Near me"); filled: ra.tab === "near"; onClicked: ra.show("near") }
            Btn { width: parent.w; height: 88; size: 27; label: root.t("Search"); filled: ra.tab === "search"; onClicked: { ra.tab = "search"; ra.typing = true } }
            Btn { width: parent.w; height: 88; size: 27; label: root.t("★ Favourites"); filled: ra.tab === "favs"; onClicked: ra.show("favs") }
        }
        Item {
            visible: !ra.typing; width: 858; height: 40
            Caps { anchors.verticalCenter: parent.verticalCenter; width: 858; elide: Text.ElideRight; color: "#777"; font.pixelSize: root.fs(18)
                   text: (ra.tab === "favs" ? root.t("YOUR FAVOURITES") : ra.label(ra.tab).toUpperCase())
                         + (ra.list.length ? "  ·  " + (ra.list.length === 1 ? root.t("1 STATION") : root.t("%1 STATIONS", ra.list.length)) : "")
                         + (ra.tab !== "favs" && ra.rstatus === "loading" && ra.results.length ? "  ·  " + root.t("UPDATING…") : "")
                         + (ra.tab !== "favs" && ra.fromCache && ra.rerror ? "  ·  " + root.t("OFFLINE, LAST RESULTS") : "") }
        }
    }

    // ── search entry ──
    Item {
        anchors.fill: parent; visible: ra.typing
        Text { id: prompt; y: topCol.y + topCol.height + 20; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: "#555"
               font.family: root.serif; font.pixelSize: root.fs(34); text: root.t("Type part of a station's name, then press Send.") }
        Text { anchors.top: prompt.bottom; anchors.topMargin: 36; width: 858; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
               font.family: root.serif; font.pixelSize: root.fs(56); text: kb.text.length ? kb.text + "▏" : "…"; color: kb.text.length ? "black" : "#aaa" }
    }
    Keyboard { id: kb; visible: ra.typing; anchors.bottom: parent.bottom; onEnter: ra.search(); onHide: { ra.typing = false; ra.show(ra.query ? "search" : "popular") } }

    // ── stations ──
    Item {
        visible: !ra.typing
        anchors.top: topCol.bottom; anchors.topMargin: 6; anchors.bottom: nav.top; anchors.bottomMargin: 10; width: 858
        Text {
            visible: ra.list.length === 0; y: 50; width: 858; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
            font.family: root.serif; font.pixelSize: root.fs(34); color: ra.rstatus === "error" && ra.tab !== "favs" ? root.accent : "#666"
            text: ra.tab === "favs" ? root.t("No favourites yet. Tap ☆ next to a station to keep it here.")
                : ra.rstatus === "loading" ? root.t("Finding stations…")
                : ra.rstatus === "error" ? ra.rerror
                : ra.rstatus === "empty" ? (ra.tab === "search" ? root.t("No MP3 stations found for “%1”. Try another name.", ra.query) : root.t("No stations found."))
                : ra.tab === "search" ? root.t("Tap Search to look for a station by name.") : ""
        }
        Btn { visible: ra.list.length === 0 && ra.rstatus === "error" && ra.tab !== "favs"; y: 200; anchors.horizontalCenter: parent.horizontalCenter
              width: 300; height: 88; label: root.t("Try again"); onClicked: ra.show(ra.tab) }
        Column {
            width: 858
            Repeater {
                model: ra.rows
                Item {
                    width: 858; height: 112
                    readonly property bool cur: ra.onRadio && modelData.url === ra.curUrl
                    readonly property bool fav: ra.favs.length >= 0 && ra.isFav(modelData)
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Rectangle { visible: parent.cur; y: 14; width: 8; height: parent.height - 28; color: "black" }
                    Column {
                        x: 24; width: 640; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                        Text { width: parent.width; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(34)
                               font.weight: parent.parent.cur ? Font.Bold : Font.DemiBold; text: (parent.parent.cur ? "▶ " : "") + (modelData.name === "Unnamed station" ? root.t("Unnamed station") : modelData.name) }
                        Text { width: parent.width; elide: Text.ElideRight; font.family: root.sans; font.pixelSize: root.fs(20); color: "#666"
                               text: [modelData.country, modelData.tags].filter(function (t) { return t }).join("  ·  ") || " " }
                    }
                    Caps { x: 672; width: 90; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; color: "#777"; font.pixelSize: root.fs(18)
                           text: modelData.bitrate ? modelData.bitrate + "K" : "" }
                    MouseArea { width: 770; height: parent.height; onClicked: { root.touch(); ra.play(modelData) } }
                    Item {
                        anchors.right: parent.right; width: 88; height: parent.height
                        Text { anchors.centerIn: parent; text: parent.parent.fav ? "★" : "☆"; font.family: "Noto Sans"; font.pixelSize: 46
                               color: parent.parent.fav ? root.accent : "#666" }
                        MouseArea { anchors.fill: parent; onClicked: { root.touch(); ra.toggleFav(modelData) } }
                    }
                }
            }
        }
    }
    Row {
        id: nav; visible: !ra.typing
        anchors.bottom: bar.top; anchors.bottomMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
        Btn { width: 250; height: 84; label: root.t("‹ Prev"); dim: ra.pageNo === 0; onClicked: ra.pageNo = Math.max(0, ra.pageNo - 1) }
        Caps { width: 200; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: root.fs(20)
               text: (ra.pageNo + 1) + " / " + ra.pages }
        Btn { width: 250; height: 84; label: root.t("Next ›"); dim: ra.pageNo >= ra.pages - 1; onClicked: ra.pageNo = Math.min(ra.pages - 1, ra.pageNo + 1) }
    }

    // ── now playing ──
    Rectangle {
        id: bar; visible: !ra.typing
        anchors.bottom: parent.bottom; width: 858; height: 196; radius: 18; border.width: 3; border.color: "black"; color: "white"
        Column {
            x: 26; y: 18; width: 806; spacing: 2
            Caps { color: ra.ok && ra.pl.state === "error" && ra.onRadio ? root.accent : "#777"; font.pixelSize: root.fs(18)
                   text: !ra.onRadio ? root.t("NOT PLAYING") : ra.pl.state === "loading" ? root.t("TUNING IN…") : ra.pl.state === "paused" ? root.t("PAUSED")
                         : ra.pl.state === "error" ? root.t("COULDN'T PLAY THIS STATION") : root.t("ON AIR") }
            Text { width: 806; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(36); font.weight: Font.DemiBold
                   text: ra.onRadio ? (ra.pl.artist || root.t("Radio")) : root.t("Tap a station to listen"); color: ra.onRadio ? "black" : "#888" }
        }
        Row {
            x: 26; anchors.bottom: parent.bottom; anchors.bottomMargin: 16; spacing: 12
            Text { width: 340; height: 84; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.WordWrap
                   font.family: root.sans; font.pixelSize: root.fs(21); color: "#444"
                   // player errors (player.cpp):
                   // t: "Bluetooth audio isn't installed"  // t: "Bluetooth is off"  // t: "The player didn't start"  // t: "Not a web address"
                   // t: "The headphones' sound channel isn't ready yet. Wait a few seconds and press play again."
                   // t: "Connect Bluetooth headphones or a speaker first"  // t: "Audio isn't running: turn Bluetooth off and on"
                   // t: "Couldn't start the sound on your headphones; try again"  // t: "Couldn't reach that station"
                   text: !ra.onRadio ? "" : ra.pl.state === "error" ? (ra.pl.error ? root.t(ra.pl.error) : root.t("The stream didn't start."))
                         : ra.pl.title && ra.pl.title !== ra.pl.artist ? "♪ " + ra.pl.title : "" }
            Btn { width: 100; height: 84; size: 34; label: ra.onRadio && (ra.pl.state === "playing" || ra.pl.state === "loading") ? "❚❚" : "▶"; dim: !ra.onRadio
                  onClicked: if (ra.onRadio) ra.pl.toggle() }
            Btn { width: 100; height: 84; size: 34; label: "■"; dim: !ra.onRadio; onClicked: if (ra.onRadio) ra.pl.stop() }
            Btn { width: 70; height: 84; size: 36; label: "−"; dim: !ra.ok; onClicked: if (ra.ok) ra.pl.setVolume(Math.max(0, ra.pl.volume - 10)) }
            Text { width: 64; height: 84; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
                   font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.DemiBold; text: ra.ok ? ra.pl.volume + "%" : "" }
            Btn { width: 70; height: 84; size: 36; label: "+"; dim: !ra.ok; onClicked: if (ra.ok) ra.pl.setVolume(Math.min(100, ra.pl.volume + 10)) }
        }
    }
}

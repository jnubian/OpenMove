import QtQuick
// Settings › Location & region: home location (city search via Open-Meteo geocoding), time zone,
// public holidays, display currency and the Netherlands-only 112 module, plus a second tab with
// units & format (clock, units, first weekday, date format).
Item {
    id: st
    property bool searching: false
    property var results: []
    property string msg: ""
    property bool needRestart: false
    property int tab: 0
    property int reqId: 0
    readonly property bool busy: searching || results.length > 0
    readonly property var cfg: sys.config
    readonly property bool hasLocation: cfg.location && (cfg.location.lat !== 0 || cfg.location.lon !== 0)

    function save(part, note) { sys.setConfig(part); msg = note || root.t("Saved") }
    function search() {
        var q = kb.text.trim()
        if (!q) return
        searching = false; results = []; msg = root.t("Searching…")
        var x = new XMLHttpRequest(), id = ++st.reqId
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || id !== st.reqId) return   // cancelled or a newer search
            try { st.results = (JSON.parse(x.responseText).results || []).slice(0, 6) } catch (e) { st.results = [] }
            st.msg = st.results.length ? root.t("Tap your city") : x.status === 200 ? root.t("No place found with that name") : root.t("Could not reach the geocoder. Check Wi-Fi.")
        }
        x.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=6&language=en&format=json&name=" + encodeURIComponent(q))
        x.send()
    }
    function pick(r) {
        var tzChanged = r.timezone && r.timezone !== cfg.timezone
        // two decimals (about 1 km) is plenty for weather and the sky, and keeps your exact address out of the file
        sys.setConfig({ location: { name: r.name, lat: Math.round(r.latitude * 100) / 100, lon: Math.round(r.longitude * 100) / 100 },
                        timezone: r.timezone || cfg.timezone })
        results = []; kb.text = ""
        live.refreshWeather(); live.refreshRain()
        if (tzChanged) needRestart = true
        msg = tzChanged ? root.t("Location set to %1. Restart the launcher to switch the clock to %2.", r.name, r.timezone) : root.t("Location set to %1.", r.name)
    }

    Item { id: hd; width: 858; height: 0 }

    // ── sub-tabs (hidden while searching, the keyboard needs the room) ──
    Row {
        visible: !st.busy; y: 6; spacing: 10
        Repeater {
            model: [root.t("Location"), root.t("Units & format")]
            Btn { width: 424; height: 80; size: 28; label: modelData; filled: st.tab === index; onClicked: st.tab = index }
        }
    }

    // ── location ──
    Item {
        id: locBox; visible: st.tab === 0 || st.busy; y: st.busy ? 10 : 100; width: 858; height: 150
        Caps { text: root.t("HOME LOCATION"); color: "#777"; font.pixelSize: root.fs(18) }
        Serif { y: 28; width: 560; elide: Text.ElideRight; font.pixelSize: root.fs(46); font.weight: Font.DemiBold
                text: st.hasLocation ? st.cfg.location.name || root.t("Unnamed place") : root.t("Not set"); color: st.hasLocation ? "black" : root.accent }
        Serif { y: 90; font.pixelSize: root.fs(24); color: "#666"
                text: st.hasLocation ? st.cfg.location.lat.toFixed(2) + ", " + st.cfg.location.lon.toFixed(2) + "  ·  " + st.cfg.timezone : root.t("Weather, sky and air quality need a location") }
        Btn { anchors.right: parent.right; y: 24; width: 260; label: st.searching ? root.t("Cancel") : root.t("Change"); filled: !st.hasLocation
              onClicked: { st.reqId++; st.searching = !st.searching; st.results = []; st.msg = st.searching ? root.t("Type a city, then Send") : "" } }
    }

    // search results (while searching)
    Column {
        visible: st.searching || st.results.length > 0; y: locBox.y + locBox.height; width: 858; spacing: 0
        Serif { width: 858; height: 56; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; verticalAlignment: Text.AlignVCenter
                text: kb.text.length ? kb.text : root.t("City name…"); color: kb.text.length ? "black" : "#777" }
        Repeater {
            model: st.results
            Item { width: 858; height: 84
                Rectangle { width: 858; height: 1; color: "#ccc" }
                Serif { x: 10; y: 10; font.pixelSize: root.fs(36); font.weight: Font.DemiBold; text: modelData.name }
                Serif { x: 10; y: 50; font.pixelSize: root.fs(22); color: "#666"
                        text: [modelData.admin1, modelData.country].filter(function(v) { return !!v }).join(", ") + "  ·  " + (modelData.timezone || "") }
                MouseArea { anchors.fill: parent; onClicked: st.pick(modelData) } }
        }
    }

    // ── preferences (hidden while searching, the keyboard needs the room) ──
    Column {
        visible: !st.busy && st.tab === 0
        y: locBox.y + locBox.height + 6; width: 858; spacing: 22
        Repeater {
            model: [
                { label: root.t("PUBLIC HOLIDAYS"), key: "holidays", opts: [["none", root.t("None")], ["uk", "UK"], ["us", "US"], ["nl", "NL"], ["de", "DE"], ["fr", "FR"], ["be", "BE"], ["ca", "CA"], ["au", "AU"], ["ie", "IE"], ["es", "ES"], ["it", "IT"], ["at", "AT"], ["ch", "CH"]] },
                { label: root.t("CURRENCY (MARKETS)"), key: "currency", opts: [["eur", "€ EUR"], ["usd", "$ USD"], ["gbp", "£ GBP"]] }
            ]
            Column {
                width: 858; spacing: 8
                readonly property var row: modelData
                readonly property string cur: row.key === "top" || row.key === "bottom" ? (st.cfg.home ? st.cfg.home[row.key] : "") : st.cfg[row.key]
                Caps { text: parent.row.label; color: "#777"; font.pixelSize: root.fs(18) }
                Flow {
                    width: 858; spacing: 10
                    Repeater {
                        model: parent.parent.row.opts
                        Btn {
                            readonly property var r: parent.parent.row
                            width: { var n = r.opts.length > 4 ? 4 : r.opts.length; return Math.min(274, (858 - 10 * (n - 1)) / n) } height: 80; size: 26
                            label: modelData[1]; filled: parent.parent.cur === modelData[0]
                            onClicked: {
                                var part = {}
                                if (r.key === "top" || r.key === "bottom") { var h = JSON.parse(JSON.stringify(st.cfg.home || {})); h[r.key] = modelData[0]; part.home = h }
                                else part[r.key] = modelData[0]
                                st.save(part, root.t("%1 saved", modelData[1]))
                            }
                        }
                    }
                }
            }
        }
        Column {
            width: 858; spacing: 8
            Caps { text: root.t("NETHERLANDS ONLY · 112 NEARBY"); color: "#777"; font.pixelSize: root.fs(18) }
            Row { spacing: 10
                Btn { width: 274; height: 80; size: 26; label: st.cfg.nl112 ? root.t("On") : root.t("Off"); filled: st.cfg.nl112
                      onClicked: { var on = !st.cfg.nl112, part = { nl112: on }
                                   if (!on && st.cfg.home && st.cfg.home.bottom === "nearby112") part.home = { top: st.cfg.home.top, bottom: "today" }
                                   st.save(part, on ? root.t("112 Nearby shown (needs p2000.conf, see docs)") : root.t("112 Nearby hidden")) } }
                Serif { width: 560; height: 80; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(22); color: "#666"
                        text: root.t("Emergency service alerts (P2000) near your home. Needs the collector set up with p2000.conf.") } }
        }
    }

    // ── units & format ──
    Column {
        visible: !st.busy && st.tab === 1; y: 106; width: 858; spacing: 24
        SetChoice { label: root.t("CLOCK"); path: "region.clock24"; dflt: true; options: [[true, root.t("24-hour")], [false, root.t("12-hour")]]
                    note: root.t("Shown as %1", root.clock(root.now)) }
        SetChoice { label: root.t("UNITS"); path: "region.units"; dflt: "metric"; options: [["metric", root.t("Metric")], ["imperial", root.t("Imperial")]]
                    note: root.t("Temperature, wind, distance and rain: %1", root.temp(21) + ", " + root.speed(15) + ", " + root.dist(5) + ", " + root.rain(2.5)) }
        SetChoice { label: root.t("FIRST DAY OF THE WEEK"); path: "region.weekStart"; dflt: 1; options: [[1, root.t("Monday")], [0, root.t("Sunday")], [6, root.t("Saturday")]] }
        SetChoice { label: root.t("DATE FORMAT"); path: "region.dateFormat"; dflt: "dmy"; options: [["dmy", root.t("31 Dec 2026")], ["mdy", root.t("Dec 31, 2026")], ["ymd", "2026-12-31"]]
                    note: root.t("Shown as %1", root.shortDate(root.now)) }
    }

    Serif { id: info; visible: st.tab === 0 && (!st.searching || st.msg !== ""); y: st.searching ? kb.y - 60 : 1150; width: 858; horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#555"; text: st.msg }
    Btn { visible: st.needRestart && !st.searching && st.tab === 0; y: 1220; anchors.horizontalCenter: parent.horizontalCenter; width: 420; label: root.t("Restart launcher"); filled: true
          onClicked: sys.restartLauncher() }

    Keyboard { id: kb; visible: st.searching; anchors.bottom: parent.bottom; onEnter: st.search(); onHide: st.searching = false }
}

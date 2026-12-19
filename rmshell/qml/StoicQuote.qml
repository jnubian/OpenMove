import QtQuick

// Stoic quote page (opened by tapping the Today quote): today / all / saved,
// with a Save toggle — mirrors the Quotes app, using the locally stored
// stoic list from The Daily's source (data/stoic-quotes.json, 100 quotes).
Item {
    id: sq
    property string mode: "today"          // today | all | saved
    property var list: []                  // quote indices in the current view
    property int pos: 0
    property var saved: []                 // stoic indices the reader saved
    property var stoic: []                 // [text, author] pairs

    readonly property int cur: list.length && pos < list.length ? list[pos] : -1
    readonly property var q: cur >= 0 ? stoic[cur] : null
    readonly property bool isSaved: cur >= 0 && saved.indexOf(cur) >= 0

    Component.onCompleted: {
        loadStoic(); loadSaved()
        var qi = String(root.page).indexOf("#q=")
        if (qi >= 0) {
            var idx = parseInt(String(root.page).slice(qi + 3))
            if (!isNaN(idx) && idx >= 0 && idx < stoic.length) {
                mode = "all"; list = []
                for (var i = 0; i < stoic.length; i++) list.push(i)
                pos = idx; return
            }
        }
        setMode("today")
    }

    function loadStoic() {
        var h = [], lens = "", tags = ["a", "b", "c", "d"], kk
        for (kk = 0; kk < tags.length; kk++) {
            var raw = ""
            try { raw = sys.readData("stoic-quotes-" + tags[kk]) || "" } catch (e) {}
            lens += tags[kk] + "=" + raw.length + " "
            try { var part = JSON.parse(raw || "[]"); if (Array.isArray(part)) h = h.concat(part) } catch (e) {}
        }
        var out = []
        if (h) for (var i = 0; i < h.length; i++) {
            var t = h[i].text || ""
            if (t.charAt(0) === "“") t = t.substring(1)
            if (t.length && t.charAt(t.length - 1) === "”") t = t.substring(0, t.length - 1)
            out.push([t, h[i].author || ""])
        }
        stoic = out
    }
    function stoicIndex(n, day) {
        // fixed-seed shuffle: a different quote every day, no repeats for n days
        var a = [], i, x = 123456789
        for (i = 0; i < n; i++) a.push(i)
        for (i = n - 1; i > 0; i--) {
            x = (x * 1103515245 + 12345) % 2147483648
            var j = x % (i + 1), tmp = a[i]; a[i] = a[j]; a[j] = tmp
        }
        return a[((day % n) + n) % n]
    }
    function loadSaved() {
        try { var a = JSON.parse(sys.readData("stoic_saved") || "[]"); saved = Array.isArray(a) ? a : [] } catch (e) { saved = [] }
    }
    function todayIndex() {
        try {
            var h = JSON.parse(sys.readData("yrb-quote-history") || "null")
            var today = Qt.formatDate(root.now, "yyyy-MM-dd")
            if (h) for (var i = 0; i < h.length; i++) if (h[i].date === today) {
                var t = h[i].text || ""
                if (t.charAt(0) === "“") t = t.substring(1)
                if (t.length && t.charAt(t.length - 1) === "”") t = t.substring(0, t.length - 1)
                for (var j = 0; j < stoic.length; j++) if (stoic[j][0] === t) return j
                return -1
            }
        } catch (e) {}
        return -1
    }
    function setMode(m) {
        mode = m; pos = 0
        if (!stoic.length) { list = []; return }
        if (m === "today") {
            var ti = todayIndex()
            if (ti >= 0) list = [ti]
            else {
                var day = Math.floor(new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()).getTime() / 86400000)
                list = [stoicIndex(stoic.length, day)]
            }
        }
        else if (m === "all") { list = []; for (var i = 0; i < stoic.length; i++) list.push(i) }
        else if (m === "saved") list = saved.slice()
    }
    function step(d) { pos = Math.max(0, Math.min(list.length - 1, pos + d)) }
    function toggleSaved() {
        if (cur < 0) return
        var s = saved.slice(), i = s.indexOf(cur)
        if (i >= 0) s.splice(i, 1); else s.push(cur)
        saved = s
        sys.writeData("stoic_saved", JSON.stringify(s))
        if (mode === "saved") { list = s.slice(); if (pos >= list.length) pos = Math.max(0, list.length - 1) }
    }

    Item {
        anchors.fill: parent

        AppHeader { id: hd; title: "Stoic Quotes"; note: sq.stoic.length + " QUOTES" }

        Row {
            id: tabs
            anchors.top: hd.bottom; anchors.topMargin: 12; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
            Btn { width: 208; height: 76; size: 26; label: "Today"; filled: sq.mode === "today"; onClicked: sq.setMode("today") }
            Btn { width: 208; height: 76; size: 26; label: "All"; filled: sq.mode === "all"; onClicked: sq.setMode("all") }
            Btn { width: 208; height: 76; size: 26; label: "Saved " + sq.saved.length; filled: sq.mode === "saved"; onClicked: sq.setMode("saved") }
        }

        Item {
            id: stage
            anchors.top: tabs.bottom; anchors.topMargin: 20
            anchors.left: parent.left; anchors.right: parent.right
            anchors.bottom: nav.top; anchors.bottomMargin: 16

            Column {
                anchors.centerIn: parent; width: 740; spacing: 34
                Text {
                    width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                    text: sq.q ? "“" + sq.q[0] + "”" : sq.mode === "saved" ? "No saved quotes yet.\nTap Save on any quote to keep it here." : "No stoic quotes loaded."
                    font.family: "Noto Sans"; color: "black"
                    font.pixelSize: !sq.q ? 40 : sq.q[0].length > 240 ? 36 : sq.q[0].length > 130 ? 44 : 56
                    lineHeightMode: Text.ProportionalHeight; lineHeight: 1.15
                }
                Caps {
                    visible: sq.q !== null; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                    text: sq.q ? sq.q[1].toUpperCase() : ""; color: "#555"; font.pixelSize: 22
                }
            }
        }

        Caps {
            id: counter
            anchors.bottom: nav.top; anchors.bottomMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            color: "#777"; font.pixelSize: 18
            text: sq.list.length ? (sq.pos + 1) + " / " + sq.list.length : "0 / 0"
        }
        Row {
            id: nav
            anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Btn { width: 240; label: "‹ Prev"; dim: sq.pos === 0; onClicked: sq.step(-1) }
            Btn { width: 200; label: sq.isSaved ? "Saved" : "Save"; filled: sq.isSaved; visible: sq.q !== null
                  onClicked: sq.toggleSaved() }
            Btn { width: 240; label: "Next ›"; dim: sq.pos >= sq.list.length - 1; onClicked: sq.step(1) }
        }
    }
}

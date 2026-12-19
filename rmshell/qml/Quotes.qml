import QtQuick
import "QuotesData.js" as Q
Item {
    id: qt
    property string mode: "today"          // today | all | saved | author | authors
    property var list: []                  // quote indices in the current view
    property int pos: 0
    property string who: ""                // author shown in author mode
    property var saved: []                 // quote indices the reader saved
    property int apage: 0                  // page of the author browser
    readonly property var authorList: Q.authors()
    readonly property int apages: Math.max(1, Math.ceil(authorList.length / 6))
    readonly property var pageAuthors: authorList.slice(apage * 6, apage * 6 + 6)
    readonly property int cur: list.length && pos < list.length ? list[pos] : -1
    readonly property var q: { var e = cur >= 0 ? Q.QUOTES[cur] : null; return e === undefined ? null : e }
    function stripQ(t) { if (t.charAt(0) === "\u201c") t = t.substring(1); if (t.length && t.charAt(t.length - 1) === "\u201d") t = t.substring(0, t.length - 1); return t }
    function findQuote(t) { for (var i = 0; i < Q.QUOTES.length; i++) { var e = Q.QUOTES[i]; if (e && e[0] === t) return i } return -1 }
    function readStoic() {
        var out = [], tags = ["a", "b", "c", "d"], k
        for (k = 0; k < tags.length; k++) {
            try { var part = JSON.parse(sys.readData("stoic-quotes-" + tags[k]) || "[]"); if (Array.isArray(part)) out = out.concat(part) } catch (e) {}
        }
        return out.length ? out : null
    }
    function stoicIndex(n, day) {
        var a = [], i, x = 123456789
        for (i = 0; i < n; i++) a.push(i)
        for (i = n - 1; i > 0; i--) {
            x = (x * 1103515245 + 12345) % 2147483648
            var j = x % (i + 1), tmp = a[i]; a[i] = a[j]; a[j] = tmp
        }
        return a[((day % n) + n) % n]
    }
    // the quote of the day exactly as the home screen picks it
    readonly property var todayPick: {
        var now = root.now, today = Qt.formatDate(now, "yyyy-MM-dd")
        var h = typeof qHist !== "undefined" ? qHist.data : null
        if (!h) { try { h = JSON.parse(sys.readData("yrb-quote-history") || "null") } catch (e) {} }
        if (h) for (var i = 0; i < h.length; i++) if (h[i].date === today) {
            var t = stripQ(h[i].text || "")
            return { text: t, author: h[i].author || "", extra: "", idx: findQuote(t) }
        }
        var s = readStoic()
        if (s && s.length) {
            var day = Math.floor(new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime() / 86400000)
            var it = s[stoicIndex(s.length, day)]
            return { text: stripQ(it.text || ""), author: it.author || "", extra: "", idx: -1 }
        }
        var ix = Q.qotd(now), qq = Q.QUOTES[ix]
        if (!qq) return null
        return { text: qq[0], author: qq[1], extra: qq[2], idx: ix }
    }
    // what the quote view shows: the day's quote on Today, the browsed one elsewhere
    readonly property var shownQ: {
        var t = mode === "today" ? todayPick : (q ? { text: q[0], author: q[1], extra: q[2], idx: cur } : null)
        return t === undefined ? null : t
    }
    Net { id: qHist; cacheName: "yrb-quote-history"
          url: "https://raw.githubusercontent.com/jnubian/yrb-newspaper/master/quote-history.json" }
    readonly property bool isSaved: shownQ ? (shownQ.idx >= 0 && saved.indexOf(shownQ.idx) >= 0) : false
    readonly property bool quoteMode: mode !== "authors"

    Component.onCompleted: { loadSaved(); setMode("today"); qHist.load() }

    function loadSaved() {
        try { var a = JSON.parse(sys.readData("quotes_saved") || "[]"); saved = Array.isArray(a) ? a : [] } catch (e) { saved = [] }
    }
    function setMode(m) {
        mode = m; pos = 0
        if (m === "today") list = [Q.qotd(root.now)]
        else if (m === "all") list = Q.range()
        else if (m === "saved") list = saved.slice()
        else if (m === "authors") apage = 0
    }
    function openAuthor(name) { mode = "author"; who = name; list = Q.byAuthor(name); pos = 0 }
    function step(d) {
        if (!quoteMode) { apage = Math.max(0, Math.min(apages - 1, apage + d)); return }
        pos = Math.max(0, Math.min(list.length - 1, pos + d))
    }
    function toggleSaved() {
        var ix = shownQ ? shownQ.idx : -1
        if (ix < 0) return
        var s = saved.slice(), i = s.indexOf(ix)
        if (i >= 0) s.splice(i, 1); else s.push(ix)
        saved = s
        sys.writeData("quotes_saved", JSON.stringify(s))
        if (mode === "saved") { list = s.slice(); if (pos >= list.length) pos = Math.max(0, list.length - 1) }
    }

    Item {
        anchors.fill: parent

        AppHeader { id: hd; title: root.t("Quotes"); note: root.t("%1 QUOTES", Q.QUOTES.length) }

        Row {
            id: tabs
            anchors.top: hd.bottom; anchors.topMargin: 12; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
            Btn { width: 208; height: 76; size: 26; label: root.t("Today"); filled: qt.mode === "today"; onClicked: qt.setMode("today") }
            Btn { width: 208; height: 76; size: 26; label: root.t("All"); filled: qt.mode === "all"; onClicked: qt.setMode("all") }
            Btn { width: 208; height: 76; size: 26; label: root.t("Saved %1", qt.saved.length); filled: qt.mode === "saved"; onClicked: qt.setMode("saved") }
            Btn { width: 208; height: 76; size: 26; label: root.t("Authors"); filled: qt.mode === "authors" || qt.mode === "author"; onClicked: qt.setMode("authors") }
        }

        // ── quote view ──
        Item {
            id: stage
            visible: qt.quoteMode
            anchors.top: tabs.bottom; anchors.topMargin: 20
            anchors.left: parent.left; anchors.right: parent.right
            anchors.bottom: nav.top; anchors.bottomMargin: 16

            Column {
                anchors.centerIn: parent; width: 740; spacing: 34
                Text {
                    width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                    text: qt.shownQ ? "“" + qt.shownQ.text + "”" : qt.mode === "saved" ? root.t("No saved quotes yet.\nTap Save on any quote to keep it here.") : ""
                    font.family: root.serif; color: "black"
                    font.pixelSize: root.fs(!qt.shownQ ? 40 : qt.shownQ.text.length > 240 ? 36 : qt.shownQ.text.length > 130 ? 44 : 56)
                    lineHeightMode: Text.ProportionalHeight; lineHeight: 1.15
                }
                Caps {
                    visible: qt.shownQ !== null; width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                    text: qt.shownQ ? qt.shownQ.author.toUpperCase() + (qt.shownQ.extra ? "  ·  " + qt.shownQ.extra : "") : ""; color: "#555"; font.pixelSize: root.fs(22)
                }
            }
        }

        // ── author browser ──
        Column {
            id: alist
            visible: qt.mode === "authors"
            anchors.top: tabs.bottom; anchors.topMargin: 24
            anchors.left: parent.left; anchors.right: parent.right
            Repeater {
                model: qt.pageAuthors
                Item {
                    width: 858; height: 116
                    readonly property var a: modelData
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Serif { x: 40; anchors.verticalCenter: parent.verticalCenter; text: parent.a.name; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; width: 600; elide: Text.ElideRight }
                    Caps { anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter
                           text: parent.a.count === 1 ? root.t("1 QUOTE") : root.t("%1 QUOTES", parent.a.count); color: root.blue; font.pixelSize: root.fs(18) }
                    MouseArea { anchors.fill: parent; onClicked: qt.openAuthor(parent.a.name) }
                }
            }
        }

        // ── navigation ──
        Caps {
            id: counter
            anchors.bottom: nav.top; anchors.bottomMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            color: "#777"; font.pixelSize: root.fs(18)
            text: qt.quoteMode
                  ? (qt.list.length ? (qt.pos + 1) + " / " + qt.list.length : "0 / 0") + (qt.mode === "author" ? "  ·  " + qt.who.toUpperCase() : "")
                  : root.t("PAGE %1 / %2", qt.apage + 1, qt.apages)
        }
        Row {
            id: nav
            anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Btn { width: 240; label: root.t("‹ Prev")
                  dim: qt.quoteMode ? qt.pos === 0 : qt.apage === 0
                  onClicked: qt.step(-1) }
            Btn { width: 200; label: qt.isSaved ? root.t("Saved") : root.t("Save"); filled: qt.isSaved; visible: qt.quoteMode && qt.shownQ !== null && qt.shownQ !== undefined && qt.shownQ.idx >= 0
                  onClicked: qt.toggleSaved() }
            Btn { width: 240; label: root.t("Next ›")
                  dim: qt.quoteMode ? qt.pos >= qt.list.length - 1 : qt.apage >= qt.apages - 1
                  onClicked: qt.step(1) }
        }
    }
}

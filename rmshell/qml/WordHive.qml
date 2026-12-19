import QtQuick
import "WordHiveLib.js" as H
Item {
    id: wh
    property var prep: null
    property int set: 0
    property string centre: ""
    property var outer: []
    property var list: []
    property var found: []
    property bool revealed: false
    property string cur: ""
    property string msg: ""                // English (colour logic reads it); shown through root.t
    // t: "Word list unavailable"
    // t: "Loading words…"
    // t: "No hint: the puzzle is revealed"
    // t: "No hint: you have found every word"
    // t: "%1 letters, starts with %2"
    // t: "Puzzle revealed"
    // t: "Too short"
    // t: "Missing centre letter"
    // t: "Bad letter"
    // t: "Already found"
    // t: "Not in the word list"
    // t: "Pangram! +%1  %2"
    property int pageNo: 0
    property int solved: 0
    property int hints: 0                  // hints used on this hive (not saved)
    property string hintWord: ""           // last hinted word, so asking again is not counted twice
    property string hintStart: ""          // first two letters of the hint while its mark shows
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property int pageSize: 40
    readonly property int maxScore: H.total(list, set)
    readonly property int score: H.total(found, set)
    readonly property int rk: H.rank(score, maxScore)
    readonly property var shown: revealed ? list.slice().sort() : found
    readonly property int pages: Math.max(1, Math.ceil(shown.length / pageSize))
    readonly property int pangrams: found.filter(function(w) { return H.mask(w) === set }).length

    function save() { if (!prep) return; sys.writeData("wordhive", JSON.stringify({ set: set, centre: centre, outer: outer, found: found, revealed: revealed, solved: solved })) }
    property bool loading: true
    function ensurePrep() {
        if (prep) return
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            var txt = (x.status === 0 || x.status === 200) ? x.responseText : ""
            Qt.callLater(function() {
                wh.prep = H.prepare(txt); wh.loading = false; wh.msg = ""
                wh.load2()
                if (wh.pendingHint) Qt.callLater(wh.hint)
            })
        }
        x.open("GET", Qt.resolvedUrl("words/enable1.txt"))
        x.send()
    }
    property bool pendingHint: false
    function setup(g) { set = g.set; centre = g.centre; outer = g.outer; list = g.list || H.solve(prep, g.set, g.centre) }
    function newGame() {
        if (!prep) return
        if (found.length && !revealed && rk >= 7) solved++
        var g = H.pick(prep, Math.random)
        if (!g) { msg = "Word list unavailable"; return }
        setup(g); found = []; cur = ""; msg = ""; revealed = false; pageNo = 0; hints = 0; hintWord = ""; clearHint(); save()
    }
    function load() { msg = "Loading words…"; ensurePrep() }
    function load2() {
        try {
            var o = JSON.parse(sys.readData("wordhive") || "null")
            if (o && o.set && o.centre) { solved = o.solved || 0; setup(o); found = o.found || []; revealed = !!o.revealed; return }
        } catch (e) {}
        newGame()
    }
    function clearHint() { hintStart = ""; hintT.stop() }
    function hint() {
        if (!prep) return
        if (revealed) { msg = "No hint: the puzzle is revealed"; return }
        var h = H.hint(list, found)
        if (!h) { msg = "No hint: you have found every word"; return }
        if (hintWord !== h.word) { hintWord = h.word; hints++ }
        hintStart = h.start; hintT.restart()
        msg = h.len + " letters, starts with " + h.start.toUpperCase()
    }
    Timer { id: hintT; interval: 8000; onTriggered: { wh.hintStart = ""; if (wh.cur === "") wh.msg = "" } }
    function type(c) { if (cur.length < 20) { cur += c; msg = ""; clearHint() } }
    function back() { cur = cur.slice(0, -1); clearHint() }
    function shuffle() { var a = outer.slice(); for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(Math.random() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t } outer = a; clearHint(); save() }
    function enter() {
        var w = cur; cur = ""; clearHint()
        if (revealed) { msg = "Puzzle revealed"; return }
        if (w.length < 4) msg = "Too short"
        else if (w.indexOf(centre) < 0) msg = "Missing centre letter"
        else if ((H.mask(w) & ~set) !== 0) msg = "Bad letter"
        else if (found.indexOf(w) >= 0) msg = "Already found"
        else if (list.indexOf(w) < 0) msg = "Not in the word list"
        else {
            var pg = H.mask(w) === set
            found = [w].concat(found); pageNo = 0
            msg = (pg ? "Pangram! +" : "+") + H.points(w, set) + "  " + w.toUpperCase(); save()
        }
    }
    Component.onCompleted: { load(); if (startPage.indexOf("#hint") >= 0) pendingHint = true }

    AppHeader { id: hd; title: root.t("Word Hive"); note: root.t("%1 / %2 WORDS", wh.found.length, wh.list.length) + (wh.rk >= 7 && wh.hints > 0 ? " · " + (wh.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", wh.hints)) : "") }

    Item {
        id: rankBox; anchors.top: hd.bottom; anchors.topMargin: 4; width: 858; height: 74
        Serif { id: rankTxt; x: 8; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(44); font.weight: Font.DemiBold; color: wh.rk >= 7 ? root.green : "black"; text: root.t(H.ranks[wh.rk][0]) }
        Row { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Repeater { model: 8
                Rectangle { width: 34; height: 34; radius: 17; color: index <= wh.rk ? (index === 7 ? root.green : "black") : "white"; border.width: 3; border.color: "black"
                    Text { anchors.centerIn: parent; visible: index === 7; text: "★"; font.family: "Noto Sans"; font.pixelSize: 24; color: index <= wh.rk ? "white" : "black" } } } }
        Caps { anchors.horizontalCenter: parent.horizontalCenter; anchors.verticalCenter: parent.verticalCenter; anchors.horizontalCenterOffset: -50; text: root.t("%1 PTS", wh.score); color: "#777" }
    }
    Rectangle { id: entry; anchors.top: rankBox.bottom; width: 858; height: 96; color: "transparent"
        Text { anchors.centerIn: parent; font.family: root.serif; font.weight: Font.DemiBold; font.letterSpacing: 4
               color: wh.msg !== "" && wh.cur === "" ? (wh.msg.charAt(0) === "+" || wh.msg.charAt(0) === "P" ? root.green : root.accent) : "black"
               text: wh.cur !== "" ? wh.cur.toUpperCase() : (wh.msg !== "" ? root.t(wh.msg) : root.t("Tap letters")) ; font.pixelSize: root.fs(wh.cur === "" ? 40 : 64) }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width - 120; x: 60; height: 3; color: "#bbb" } }

    Item {
        id: hive; anchors.top: entry.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; width: 600; height: 560
        readonly property real cx: 300
        readonly property real cy: 280
        Repeater { model: 7
            Item {
                readonly property bool isC: index === 0
                readonly property string ch: isC ? wh.centre : (wh.outer[index - 1] || "")
                readonly property real ang: (index - 1) * Math.PI / 3 - Math.PI / 2 + Math.PI / 6
                width: 200; height: 174
                x: hive.cx - 100 + (isC ? 0 : 184 * Math.cos(ang) * 1.0)
                y: hive.cy - 87 + (isC ? 0 : 184 * Math.sin(ang) * 1.0)
                Canvas { id: cv; anchors.fill: parent
                    property bool c: parent.isC
                    property bool pr: ma.pressed
                    property bool hl: wh.hintStart !== "" && wh.hintStart.indexOf(parent.ch) >= 0
                    onCChanged: requestPaint(); onPrChanged: requestPaint(); onHlChanged: requestPaint()
                    onPaint: { var g = getContext("2d"); g.reset(); g.beginPath()
                        for (var k = 0; k < 6; k++) { var a = k * Math.PI / 3; var px = 100 + 96 * Math.cos(a), py = 87 + 96 * Math.sin(a); if (k === 0) g.moveTo(px, py); else g.lineTo(px, py) }
                        g.closePath(); g.fillStyle = pr ? "#ddd" : (c ? "#e09a00" : "#ffffff"); g.fill(); g.lineWidth = hl ? 11 : 5; g.strokeStyle = hl ? root.accent : "black"; g.lineJoin = "round"; g.stroke() } }
                Text { anchors.centerIn: parent; text: parent.ch.toUpperCase(); font.family: root.sans; font.pixelSize: root.fs(72); font.weight: Font.Bold }
                MouseArea { id: ma; anchors.fill: parent; onClicked: wh.type(parent.ch) }
            } }
    }
    Row { id: acts; anchors.top: hive.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
        Btn { width: 200; label: root.t("Delete"); onClicked: wh.back() }
        Btn { width: 200; label: "↻"; size: 44; onClicked: wh.shuffle() }
        Btn { width: 200; label: root.t("Enter"); filled: wh.cur.length > 0; onClicked: wh.enter() } }

    Item { id: listBox; anchors.top: acts.bottom; anchors.topMargin: 14; anchors.bottom: foot.top; anchors.bottomMargin: 6; width: 858; clip: true
        Flow { x: 8; width: 842; spacing: 22
            Repeater { model: wh.shown.slice(wh.pageNo * wh.pageSize, (wh.pageNo + 1) * wh.pageSize)
                Text { readonly property bool got: wh.found.indexOf(modelData) >= 0
                       text: modelData; font.family: root.serif; font.pixelSize: root.fs(34); font.weight: H.mask(modelData) === wh.set ? Font.Bold : Font.Normal
                       color: !got ? "#666" : H.mask(modelData) === wh.set ? root.green : "black"
                       font.underline: H.mask(modelData) === wh.set } } }
    }
    Row { id: foot; anchors.bottom: parent.bottom; spacing: 8
        Btn { width: 90; height: 80; size: 34; label: "‹"; dim: wh.pageNo === 0; onClicked: if (wh.pageNo > 0) wh.pageNo-- }
        Btn { width: 90; height: 80; size: 34; label: "›"; dim: wh.pageNo >= wh.pages - 1; onClicked: if (wh.pageNo < wh.pages - 1) wh.pageNo++ }
        Btn { width: 130; height: 80; size: 28; label: root.t("Hint"); visible: wh.hintsOn; dim: wh.revealed; onClicked: wh.hint() }
        Btn { width: 230; height: 80; size: 28; label: wh.revealed ? root.t("Back to mine") : root.t("Give up"); onClicked: { wh.revealed = !wh.revealed; wh.pageNo = 0; wh.clearHint(); wh.save() } }
        Btn { width: 230; height: 80; size: 28; label: root.t("New hive"); filled: wh.revealed; onClicked: wh.newGame() } }
}

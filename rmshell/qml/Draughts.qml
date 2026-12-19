import QtQuick
import "Draughts.js" as D
Item {
    id: dr
    property var b: D.start()
    property int sel: -1
    property var last: null
    property bool thinking: false
    property int level: 1
    property string result: ""
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property var hintMv: null
    property string hintText: ""
    function clearHint() { hintMv = null; hintText = ""; hintT.stop() }
    Timer { id: hintT; interval: 8000; onTriggered: dr.clearHint() }
    function showHint() {
        if (thinking || result) return
        var r = D.hint(b); if (!r) return
        if (!hintMv) hints++
        hintMv = r.m; hintText = root.t("Hint: move the dark-ringed piece to the red-ringed square. %1", root.t(r.why)); hintT.restart()
    }
    onBChanged: clearHint()
    onSelChanged: clearHint()
    readonly property var legal: D.moves(b, "w")
    readonly property var targets: sel < 0 ? [] : legal.filter(function(m) { return m.path[0] === sel })
    readonly property bool mustCapture: legal.length > 0 && legal[0].caps.length > 0
    function count(s) { return b.filter(function(p) { return p.toLowerCase() === s }).length }
    function save() { sys.writeData("draughts", JSON.stringify({ b: b, level: level, turn: thinking ? "b" : "w" })) }
    function play(m) {
        b = D.apply(b, m); last = m; sel = -1
        if (!D.moves(b, "b").length) { result = "You win!"; save(); return }
        thinking = true; save(); ai.start()
    }
    Timer { id: ai; interval: 120; onTriggered: {
        var m = D.best(dr.b, [2, 5, 7][dr.level], [400, 2500, 6000][dr.level]); dr.thinking = false
        if (!m) { dr.result = "You win!"; return }
        dr.b = D.apply(dr.b, m); dr.last = m; dr.save()
        if (!D.moves(dr.b, "w").length) dr.result = "Computer wins" } }
    function tap(i) {
        if (thinking || result) return
        var t = targets.filter(function(m) { return m.path[m.path.length - 1] === i })
        if (t.length) { play(t[0]); return }
        sel = legal.some(function(m) { return m.path[0] === i }) ? i : -1
    }
    Component.onCompleted: { if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook
        try { var o = JSON.parse(sys.readData("draughts") || "null"); if (o && o.b) { b = o.b; level = o.level
            if (!D.moves(b, "w").length) result = "Computer wins"; else if (!D.moves(b, "b").length) result = "You win!"
            else if (o.turn === "b") { thinking = true; ai.start() } } } catch (e) {} }
    AppHeader { id: hd; title: root.t("Draughts"); note: dr.hints > 0 && dr.result === "You win!" ? (dr.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", dr.hints)) : root.t("DAMMEN · 10×10") }
    Row { id: sc; anchors.top: hd.bottom; anchors.topMargin: 4
        Repeater { model: [[root.t("YOU · WHITE"), "w"], [root.t("TABLET · BLACK"), "b"]]
            Row { width: 429; spacing: 14
                Caps { anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: "#777" }
                Serif { text: dr.count(modelData[1]); font.pixelSize: root.fs(48); font.weight: Font.DemiBold } } } }
    Grid {
        id: board; anchors.top: sc.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; columns: 10
        Repeater { model: 100
            Rectangle {
                readonly property bool dark: (Math.floor(index / 10) + index % 10) % 2 === 1
                readonly property string p: dr.b[index]
                readonly property bool onPath: dr.last !== null && dr.last.path.indexOf(index) >= 0
                readonly property bool target: dr.targets.some(function(m) { return m.path[m.path.length - 1] === index })
                width: 85; height: 85
                color: !dark ? "#f2e6cf" : onPath ? "#c9a640" : "#9c7650"
                Rectangle { visible: parent.p !== ""; anchors.centerIn: parent; width: 68; height: 68; radius: 34
                            color: parent.p.toLowerCase() === "w" ? "white" : "black"; border.width: dr.sel === index ? 6 : 3; border.color: dr.sel === index ? root.accent : "black"
                    Text { anchors.centerIn: parent; visible: parent.parent.p === "W" || parent.parent.p === "B"; text: "♛"; font.family: "Noto Sans"; font.pixelSize: 40
                           color: parent.parent.p === "W" ? root.amber : "#f2c200" } }
                Rectangle { visible: parent.target; anchors.centerIn: parent; width: 26; height: 26; radius: 13; color: root.accent }
                Rectangle { visible: dr.hintMv !== null && dr.hintMv.path.indexOf(index) >= 0; anchors.fill: parent; anchors.margins: 3; color: "transparent"; border.width: 7; border.color: dr.hintMv !== null && dr.hintMv.path[0] === index ? "black" : root.accent }
                MouseArea { anchors.fill: parent; onClicked: dr.tap(index) }
            } }
    }
    Serif { anchors.top: board.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(48); font.weight: Font.DemiBold
            color: dr.result === "You win!" ? root.green : dr.mustCapture && !dr.thinking ? root.accent : "black"
            text: root.t(dr.result) || (dr.thinking ? root.t("Thinking…") : dr.mustCapture ? (dr.legal[0].caps.length > 1 ? root.t("You must capture %1", dr.legal[0].caps.length) : root.t("You must capture")) : root.t("Your move")) }
        // t: "You win!"
        // t: "Computer wins"
    Serif { anchors.top: board.bottom; anchors.topMargin: 90; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(dr.hintText ? 32 : 26); color: dr.hintText ? "black" : "#777"
            text: dr.hintText ? dr.hintText : root.t("Men capture forwards and backwards · take the most pieces possible · kings fly") }
    Row { anchors.bottom: parent.bottom; spacing: 18
        Btn { width: dr.hintOn ? 274 : 420; size: dr.hintOn ? 28 : 32; label: root.t("Level: %1", [root.t("Easy"), root.t("Medium"), root.t("Hard")][dr.level]); onClicked: { dr.level = (dr.level + 1) % 3; dr.save() } }
        Btn { width: 274; visible: dr.hintOn; label: root.t("Hint"); dim: dr.thinking || dr.result !== ""; onClicked: dr.showHint() }
        Btn { width: dr.hintOn ? 274 : 420; label: root.t("New game"); filled: dr.result !== ""; onClicked: { dr.hints = 0; dr.b = D.start(); dr.last = null; dr.sel = -1; dr.result = ""; dr.save() } } }
}

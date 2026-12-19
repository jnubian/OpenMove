import QtQuick
import "GameHints.js" as GH
Item {
    id: db
    readonly property int k: 5                // boxes per side
    property var h: []                        // (k+1)*k horizontal edges, 0/1/2 owner
    property var v: []                        // k*(k+1) vertical edges
    property var box: []                      // k*k owners
    property int turn: 1
    property var score: [0, 0]
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property var hintEdge: null               // { kind: "h" | "v", i }
    property string hintText: ""
    function clearHint() { hintEdge = null; hintText = ""; hintT.stop() }
    function showHint() {
        if (over || turn !== 1) return
        var r = GH.dbHint(k, h, v); if (!r) return
        if (!hintEdge) hints++
        hintEdge = { kind: r.kind, i: r.i }; hintText = root.t("Hint: %1", root.t(r.why)); hintT.restart()
        // t: "Completes a box, and you go again"  // t: "A safe line: it gives no box away"  // t: "Gives away the fewest boxes (%1)"
    }
    Timer { id: hintT; interval: 8000; onTriggered: db.clearHint() }
    onHChanged: clearHint()
    onVChanged: clearHint()
    readonly property bool over: box.length > 0 && box.every(function(x) { return x > 0 })
    function reset() { var a = [], c = [], d = []; for (var i = 0; i < (k + 1) * k; i++) { a.push(0); c.push(0) } for (i = 0; i < k * k; i++) d.push(0); h = a; v = c; box = d; turn = 1; score = [0, 0]; hints = 0; clearHint() }
    function sides(H, V, bi) { var r = Math.floor(bi / k), c = bi % k; return (H[r * k + c] ? 1 : 0) + (H[(r + 1) * k + c] ? 1 : 0) + (V[r * (k + 1) + c] ? 1 : 0) + (V[r * (k + 1) + c + 1] ? 1 : 0) }
    function boxesOf(kind, i) { var out = []
        if (kind === "h") { var r = Math.floor(i / k), c = i % k; if (r > 0) out.push((r - 1) * k + c); if (r < k) out.push(r * k + c) }
        else { var r2 = Math.floor(i / (k + 1)), c2 = i % (k + 1); if (c2 > 0) out.push(r2 * k + c2 - 1); if (c2 < k) out.push(r2 * k + c2) }
        return out }
    function draw(kind, i, p) {               // returns boxes completed
        var H = h.slice(), V = v.slice(), B = box.slice(), got = 0
        if (kind === "h") { if (H[i]) return -1; H[i] = p } else { if (V[i]) return -1; V[i] = p }
        boxesOf(kind, i).forEach(function(bi) { if (sides(H, V, bi) === 4 && !B[bi]) { B[bi] = p; got++ } })
        h = H; v = V; box = B
        if (got) { var s = score.slice(); s[p - 1] += got; score = s } else turn = 3 - p
        return got
    }
    function edges() { var e = []; for (var i = 0; i < h.length; i++) if (!h[i]) e.push(["h", i]); for (i = 0; i < v.length; i++) if (!v[i]) e.push(["v", i]); return e }
    function gives(kind, i) {                 // boxes the opponent could then chain-capture
        var H = h.slice(), V = v.slice(); if (kind === "h") H[i] = 1; else V[i] = 1
        var total = 0, changed = true
        while (changed) { changed = false
            for (var bi = 0; bi < k * k; bi++) if (sides(H, V, bi) === 3) {
                var r = Math.floor(bi / k), c = bi % k
                if (!H[r * k + c]) H[r * k + c] = 1; else if (!H[(r + 1) * k + c]) H[(r + 1) * k + c] = 1; else if (!V[r * (k + 1) + c]) V[r * (k + 1) + c] = 1; else V[r * (k + 1) + c + 1] = 1
                total++; changed = true } }
        return total
    }
    function aiMove() {
        if (over || turn !== 2) return
        var e = edges(), take = e.filter(function(x) { return boxesOf(x[0], x[1]).some(function(bi) { return sides(h, v, bi) === 3 }) })
        var pick
        if (take.length) pick = take[0]
        else { var safe = e.filter(function(x) { return !boxesOf(x[0], x[1]).some(function(bi) { return sides(h, v, bi) === 2 }) })
               if (safe.length) pick = safe[Math.floor(Math.random() * safe.length)]
               else { var bv = 1e9; e.forEach(function(x) { var g = db.gives(x[0], x[1]); if (g < bv) { bv = g; pick = x } }) } }
        draw(pick[0], pick[1], 2)
        if (turn === 2 && !over) ai.restart()
    }
    function tap(kind, i) { if (turn !== 1 || over) return; var got = draw(kind, i, 1); if (got === 0 && !over) ai.restart() }
    Timer { id: ai; interval: 500; onTriggered: db.aiMove() }
    Component.onCompleted: { reset(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }       // screenshot hook
    readonly property real step: 820 / k
    AppHeader { id: hd; title: root.t("Dots & Boxes"); note: db.hints > 0 && db.over && db.score[0] > db.score[1] ? (db.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", db.hints)) : "" }
    Row { id: sc; anchors.top: hd.bottom; anchors.topMargin: 10
        Repeater { model: [[root.t("YOU"), 0, root.blue], [root.t("TABLET"), 1, root.accent]]
            Column { width: 429
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0] + (db.turn === modelData[1] + 1 && !db.over ? " ●" : ""); color: modelData[2] }
                Serif { anchors.horizontalCenter: parent.horizontalCenter; text: db.score[modelData[1]]; font.pixelSize: root.fs(72); font.weight: Font.DemiBold; color: modelData[2] } } } }
    Item {
        id: board; anchors.top: sc.bottom; anchors.topMargin: 40; x: 19; width: 820; height: 820
        Repeater { model: db.k * db.k
            Rectangle { x: (index % db.k) * db.step + 6; y: Math.floor(index / db.k) * db.step + 6; width: db.step - 12; height: db.step - 12
                        color: db.box[index] === 1 ? "#cfe0f7" : db.box[index] === 2 ? "#f7d0d2" : "transparent"
                Text { anchors.centerIn: parent; visible: db.box[index] > 0; text: db.box[index] === 1 ? "Y" : "T"; font.family: root.serif; font.pixelSize: root.fs(80); font.weight: Font.DemiBold
                       color: db.box[index] === 1 ? root.blue : root.accent } } }
        Repeater { model: (db.k + 1) * db.k
            Item { x: (index % db.k) * db.step + 14; y: Math.floor(index / db.k) * db.step - 30; width: db.step - 28; height: 60
                Rectangle { visible: db.hintEdge !== null && db.hintEdge.kind === "h" && db.hintEdge.i === index; anchors.centerIn: parent; width: parent.width + 24; height: 40; radius: 8; color: "transparent"; border.width: 6; border.color: root.accent }
                Rectangle { anchors.centerIn: parent; width: parent.width + 8; height: db.h[index] ? 10 : 3; color: db.h[index] === 1 ? root.blue : db.h[index] === 2 ? root.accent : "#ddd" }
                MouseArea { anchors.fill: parent; onClicked: db.tap("h", index) } } }
        Repeater { model: db.k * (db.k + 1)
            Item { x: (index % (db.k + 1)) * db.step - 30; y: Math.floor(index / (db.k + 1)) * db.step + 14; width: 60; height: db.step - 28
                Rectangle { visible: db.hintEdge !== null && db.hintEdge.kind === "v" && db.hintEdge.i === index; anchors.centerIn: parent; height: parent.height + 24; width: 40; radius: 8; color: "transparent"; border.width: 6; border.color: root.accent }
                Rectangle { anchors.centerIn: parent; height: parent.height + 8; width: db.v[index] ? 10 : 3; color: db.v[index] === 1 ? root.blue : db.v[index] === 2 ? root.accent : "#ddd" }
                MouseArea { anchors.fill: parent; onClicked: db.tap("v", index) } } }
        Repeater { model: (db.k + 1) * (db.k + 1)
            Rectangle { x: (index % (db.k + 1)) * db.step - 9; y: Math.floor(index / (db.k + 1)) * db.step - 9; width: 18; height: 18; radius: 9; color: "black" } }
    }
    Serif { anchors.top: board.bottom; anchors.topMargin: 50; anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(db.hintText && !db.over && db.turn === 1 ? 36 : 50); font.weight: Font.DemiBold
            text: db.over ? (db.score[0] > db.score[1] ? root.t("You win!") : db.score[0] < db.score[1] ? root.t("Tablet wins") : root.t("Draw")) : db.turn === 1 ? (db.hintText || root.t("Draw a line · finish a box to go again")) : root.t("Tablet's turn…") }
    Row { anchors.bottom: parent.bottom; spacing: 18
        Btn { width: db.hintOn ? 420 : 858; label: root.t("New game"); filled: db.over; onClicked: db.reset() }
        Btn { width: 420; visible: db.hintOn; label: root.t("Hint"); dim: db.over || db.turn !== 1; onClicked: db.showHint() } }
}

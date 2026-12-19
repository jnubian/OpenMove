import QtQuick
import "GameHints.js" as GH
Item {
    id: sb
    readonly property var fleet: [5, 4, 3, 3, 2]
    property var mine: []                     // ship id+1 per cell, 0 water
    property var theirs: []
    property var shotsAt: []                  // my shots at them: 0 none, 1 miss, 2 hit
    property var shotsMe: []
    property var hunt: []                     // AI target queue
    property bool myTurn: true
    property string msg: root.t("Fire at the enemy grid")
    property int over: 0
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    property int hints: 0
    property int hintCell: -1
    property string hintText: ""
    function clearHint() { hintCell = -1; hintText = ""; hintT.stop() }
    // most likely cell for an enemy ship: density of every placement of the ships still afloat that fits what has been shot
    function showHint() {
        if (!myTurn || over || !theirs.length) return
        var resolved = [], remaining = []
        for (var i = 0; i < 100; i++) resolved.push(shotsAt[i] === 2 && theirs[i] > 0 && sunk(theirs, shotsAt, theirs[i]))
        for (var k = 0; k < fleet.length; k++) if (!sunk(theirs, shotsAt, k + 1)) remaining.push(fleet[k])
        var h = GH.seaHint(shotsAt, resolved, remaining); if (!h) return
        if (hintCell < 0) hints++
        // GH.seaHint reasons (GameHints.js):
        // t: "Next to a hit: a ship runs through here"
        // t: "The most likely spot for a ship"
        hintCell = h.cell; hintText = root.t("Hint: %1", root.t(h.why)); hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: sb.clearHint() }
    onShotsAtChanged: clearHint()
    function place() { var g = []; for (var i = 0; i < 100; i++) g.push(0)
        for (var s = 0; s < fleet.length; s++) { var ok = false
            while (!ok) { var hor = Math.random() < 0.5, r = Math.floor(Math.random() * (hor ? 10 : 11 - fleet[s])), c = Math.floor(Math.random() * (hor ? 11 - fleet[s] : 10)), cells = []
                for (var k = 0; k < fleet[s]; k++) cells.push((r + (hor ? 0 : k)) * 10 + c + (hor ? k : 0))
                ok = cells.every(function(x) { var rr = Math.floor(x / 10), cc = x % 10
                    for (var dr = -1; dr <= 1; dr++) for (var dc = -1; dc <= 1; dc++) { var nr = rr + dr, nc = cc + dc; if (nr >= 0 && nr < 10 && nc >= 0 && nc < 10 && g[nr * 10 + nc]) return false } return true })
                if (ok) cells.forEach(function(x) { g[x] = s + 1 }) } }
        return g }
    function reset() { mine = place(); theirs = place(); var z = []; for (var i = 0; i < 100; i++) z.push(0); shotsAt = z.slice(); shotsMe = z.slice(); ai.stop(); hunt = []; myTurn = true; over = 0; msg = root.t("Fire at the enemy grid"); hints = 0; clearHint() }
    function sunk(grid, shots, id) { for (var i = 0; i < 100; i++) if (grid[i] === id && shots[i] !== 2) return false; return true }
    function allSunk(grid, shots) { for (var i = 0; i < 100; i++) if (grid[i] && shots[i] !== 2) return false; return true }
    function fire(i) {
        if (!myTurn || over || shotsAt[i]) return
        var s = shotsAt.slice(), hit = theirs[i] > 0; s[i] = hit ? 2 : 1; shotsAt = s
        msg = hit ? (sunk(theirs, s, theirs[i]) ? [root.t("Sunk their carrier!"), root.t("Sunk their battleship!"), root.t("Sunk their cruiser!"), root.t("Sunk their submarine!"), root.t("Sunk their destroyer!")][theirs[i] - 1] : root.t("Hit! Fire again")) : root.t("Miss")
        if (allSunk(theirs, s)) { over = 1; msg = root.t("You sank the whole fleet!"); return }
        if (!hit) { myTurn = false; ai.restart() }
    }
    function aiShot() {
        var s = shotsMe.slice(), q = hunt.slice(), i = -1
        while (q.length && i < 0) { var t = q.shift(); if (!s[t]) i = t }
        if (i < 0) { var opts = []; for (var k = 0; k < 100; k++) if (!s[k] && (Math.floor(k / 10) + k % 10) % 2 === 0) opts.push(k)
                     if (!opts.length) for (k = 0; k < 100; k++) if (!s[k]) opts.push(k)
                     i = opts[Math.floor(Math.random() * opts.length)] }
        var hit = mine[i] > 0; s[i] = hit ? 2 : 1; shotsMe = s
        if (hit) { var r = Math.floor(i / 10), c = i % 10
            if (sunk(mine, s, mine[i])) q = []
            else [[-1, 0], [1, 0], [0, -1], [0, 1]].forEach(function(d) { var nr = r + d[0], nc = c + d[1]; if (nr >= 0 && nr < 10 && nc >= 0 && nc < 10 && !s[nr * 10 + nc]) q.push(nr * 10 + nc) }) }
        hunt = q
        if (allSunk(mine, s)) { over = 2; msg = root.t("Your fleet is gone"); return }
        if (hit) ai.restart(); else { myTurn = true; msg = root.t("Your turn") }
    }
    Timer { id: ai; interval: 700; onTriggered: sb.aiShot() }
    Component.onCompleted: { reset(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }       // screenshot hook
    AppHeader { id: hd; title: root.t("Sea Battle"); note: sb.hints > 0 && sb.over === 1 ? (sb.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", sb.hints)) : "" }
    Caps { id: l1; anchors.top: hd.bottom; anchors.topMargin: 4; text: root.t("ENEMY WATERS"); color: root.blue }
    Grid { id: enemy; anchors.top: l1.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter; columns: 10; spacing: 3
        Repeater { model: 100
            Rectangle { width: 74; height: 74; radius: 6
                readonly property int s: sb.shotsAt[index] || 0
                readonly property bool reveal: sb.over && sb.theirs[index] > 0 && s !== 2
                color: s === 2 ? root.accent : s === 1 ? "#d6e4f5" : reveal ? "#999" : "#5b8fd6"
                Rectangle { visible: parent.s === 1; anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: "white" }
                Text { visible: parent.s === 2; anchors.centerIn: parent; text: "×"; color: "white"; font.pixelSize: root.fs(56); font.family: root.sans; font.weight: Font.Bold }
                Rectangle { visible: sb.hintCell === index; anchors.centerIn: parent; width: 44; height: 44; radius: 22; color: "white"; border.width: 8; border.color: "black" }
                MouseArea { anchors.fill: parent; onClicked: sb.fire(index) } } } }
    Serif { id: m; anchors.top: enemy.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(44); font.weight: Font.DemiBold
            width: 858; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.Fit; minimumPixelSize: 24
            text: sb.hintText && !sb.over ? sb.hintText : sb.msg; color: sb.over === 1 ? root.green : sb.over === 2 ? root.accent : "black" }
    Row { anchors.top: m.bottom; anchors.topMargin: 14; spacing: 30
        Column { spacing: 6
            Caps { text: root.t("YOUR FLEET"); color: "#777" }
            Grid { columns: 10; spacing: 2
                Repeater { model: 100
                    Rectangle { width: 40; height: 40
                        readonly property int s: sb.shotsMe[index] || 0
                        color: s === 2 ? root.accent : sb.mine[index] ? "#555" : s === 1 ? "#d6e4f5" : "#9cc0ec" } } } }
        Column { spacing: 10; width: 400
            Caps { text: root.t("ENEMY SHIPS LEFT"); color: "#777" }
            Repeater { model: sb.fleet
                Row { spacing: 4
                    readonly property bool gone: sb.theirs.length ? sb.sunk(sb.theirs, sb.shotsAt, index + 1) : false
                    Repeater { model: modelData; Rectangle { width: 40; height: 26; radius: 4; color: parent.gone ? "#ddd" : "#555" } } } }
            Item { width: 1; height: 20 }
            Row { spacing: 10
                Btn { width: 150; visible: sb.hintOn; label: root.t("Hint"); size: 28; dim: !sb.myTurn || sb.over > 0; onClicked: sb.showHint() }
                Btn { width: sb.hintOn ? 220 : 380; label: root.t("New battle"); size: sb.hintOn ? 26 : 32; filled: sb.over > 0; onClicked: sb.reset() } } } }
}

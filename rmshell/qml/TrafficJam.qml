import QtQuick
import "TrafficJam.js" as J
Item {
    id: tj
    property int lv: 0
    property var cars: []                // current car positions (car 0 is the red target)
    property var start: []               // positions at the start of this level
    property var hist: []                // previous positions for Undo (one entry per square moved)
    property int steps: 0                // car moves on this level (a slide of any distance = 1)
    property int sel: -1                 // selected car, -1 if none
    property int hintCar: -1
    property int hintDir: 0
    property int hintK: 0                // squares the hinted car slides
    property int hints: 0                // hints used on this level
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property var best: []               // fewest steps per level, -1 = not solved
    property string msg: ""
    readonly property real cell: 858 / 6
    readonly property int levelCount: J.LEVELS.length
    readonly property int bestPossible: J.LEVELS[lv][1]
    readonly property bool won: cars.length > 0 && J.solved(cars)
    readonly property int solvedCount: best.filter(function (b) { return b >= 0 }).length

    function save() { sys.writeData("trafficjam", JSON.stringify({ lv: lv, best: best })) }
    function load(n) {
        lv = n
        cars = J.parse(J.LEVELS[n][0]); start = cars; hist = []; steps = 0
        sel = -1; hintCar = -1; hintDir = 0; hints = 0
        msg = root.t("Slide the red car out through the exit on the right")
        save()
    }
    // cont = true continues the same drag: the car keeps moving but it stays one move
    function slide(i, d, k, cont) {
        if (won) return 0
        var cur = cars, h = hist.slice(), moved = 0
        for (var s = 0; s < k; s++) {
            var ok = J.moves(cur).some(function (m) { return m.i === i && m.d === d })
            if (!ok) break
            cur = J.apply(cur, { i: i, d: d })
            moved++
        }
        if (moved === 0) return 0
        if (!cont) { h.push(cars); steps += 1 }
        hist = h.slice(-400)
        cars = cur
        hintCar = -1
        if (J.solved(cur)) finish()
        return moved
    }
    function finish() {
        var b = best.slice()
        if (b[lv] < 0 || steps < b[lv]) { b[lv] = steps; best = b; save() }
        sel = -1
        msg = steps === bestPossible ? root.t("Out in %1 moves — the best possible", steps) : root.t("Out in %1 moves (best possible is %2)", steps, bestPossible)
    }
    function tapCar(i) {
        if (won) return
        hintCar = -1
        sel = sel === i ? -1 : i
        msg = sel >= 0 ? root.t("Tap the lane to slide it there, or drag the car") : root.t("Tap a car to select it")
    }
    function tapCell(x, y) {
        if (won) return
        if (sel < 0) { msg = root.t("Tap a car first, then the square to slide it towards"); return }
        var c = cars[sel], d = 0, k = 0
        if (c.h) {
            if (y !== c.y) { msg = root.t("That square is not in the car's lane"); return }
            if (x >= c.x + c.len) { d = 1; k = x - (c.x + c.len - 1) }
            else if (x < c.x) { d = -1; k = c.x - x }
            else return
        } else {
            if (x !== c.x) { msg = root.t("That square is not in the car's lane"); return }
            if (y >= c.y + c.len) { d = 1; k = y - (c.y + c.len - 1) }
            else if (y < c.y) { d = -1; k = c.y - y }
            else return
        }
        var idx = sel
        sel = -1
        if (slide(idx, d, k) === 0) msg = root.t("That way is blocked")
    }
    function undo() {
        if (hist.length === 0 || won) return
        var h = hist.slice(), prev = h.pop()
        hist = h; cars = prev; steps = Math.max(0, steps - 1); sel = -1; hintCar = -1
        msg = root.t("Undone")
    }
    function restart() {
        cars = start; hist = []; steps = 0; sel = -1; hintCar = -1
        msg = root.t("Level restarted")
    }
    function giveHint() {
        if (won) return
        var plan = J.solveSlides(cars)
        if (!plan || plan.length === 0) { msg = root.t("No hint: this position cannot be solved. Undo or restart."); return }
        hintCar = plan[0].i; hintDir = plan[0].d; hintK = plan[0].k; sel = -1
        var dir = tj.cars[hintCar].h ? (hintDir > 0 ? "right" : "left") : (hintDir > 0 ? "down" : "up")
        msg = plan[0].k === 1 ? root.t("Slide the ringed car " + dir + " 1 square (%1 moves left)", plan.length) : root.t("Slide the ringed car " + dir + " %1 squares (%2 moves left)", plan[0].k, plan.length)
        // t: "Slide the ringed car right 1 square (%1 moves left)"
        // t: "Slide the ringed car left 1 square (%1 moves left)"
        // t: "Slide the ringed car down 1 square (%1 moves left)"
        // t: "Slide the ringed car up 1 square (%1 moves left)"
        // t: "Slide the ringed car right %1 squares (%2 moves left)"
        // t: "Slide the ringed car left %1 squares (%2 moves left)"
        // t: "Slide the ringed car down %1 squares (%2 moves left)"
        // t: "Slide the ringed car up %1 squares (%2 moves left)"
        hints++; hintTimer.restart()
    }

    Timer { id: hintTimer; interval: 8000; onTriggered: tj.hintCar = -1 }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(giveHint)
        var n = 0
        var b = []
        for (var k = 0; k < J.LEVELS.length; k++) b.push(-1)
        best = b
        try {
            var d = JSON.parse(sys.readData("trafficjam") || "{}")
            if (d.best && d.best.length === J.LEVELS.length) best = d.best
            if (d.lv !== undefined && d.lv >= 0 && d.lv < J.LEVELS.length) n = d.lv
        } catch (e) {}
        load(n)
    }

    AppHeader { id: hd; title: root.t("Traffic Jam"); note: root.t("LEVEL %1/%2", tj.lv + 1, tj.levelCount) + (tj.won && tj.hints > 0 ? " · " + (tj.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", tj.hints)) : "") }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
            color: tj.won ? root.green : "black"; text: tj.msg }
    Serif { id: info; anchors.top: st.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(28); color: "#444"
            text: root.t("Moves %1   ·   Best possible %2   ·   Your best %3", tj.steps, tj.bestPossible, tj.best[tj.lv] < 0 ? root.t("none") : tj.best[tj.lv]) }

    Item {
        id: board
        anchors.top: info.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; height: 858
        Rectangle { anchors.fill: parent; color: "white"; border.width: 6; border.color: "black" }
        Rectangle { x: 858 - 6; y: 2 * tj.cell + 14; width: 10; height: tj.cell - 28; color: root.green }
        Repeater {
            model: tj.cars.length
            Rectangle {
                id: carBox
                readonly property var car: tj.cars[index]
                readonly property bool target: index === 0
                readonly property real inset: 8
                x: car.x * tj.cell + inset; y: car.y * tj.cell + inset
                width: car.h ? car.len * tj.cell - 2 * inset : tj.cell - 2 * inset
                height: car.h ? tj.cell - 2 * inset : car.len * tj.cell - 2 * inset
                radius: 14
                color: target ? root.accent : ["#cfe0f7", "#d6eedc", "#fbe8bf", "#e2e2e2"][index % 4]
                border.width: tj.sel === index ? 10 : tj.hintCar === index ? 6 : 3
                border.color: tj.sel === index ? root.blue : "black"
                property real ax: 0
                property real ay: 0
                property bool moved: false
                MouseArea {
                    anchors.fill: parent
                    onPressed: function (m) {
                        var p = mapToItem(board, m.x, m.y)
                        carBox.ax = p.x; carBox.ay = p.y; carBox.moved = false
                    }
                    onPositionChanged: function (m) {
                        if (!pressed) return
                        var p = mapToItem(board, m.x, m.y)
                        var dd = carBox.car.h ? p.x - carBox.ax : p.y - carBox.ay
                        var st = Math.trunc(dd / tj.cell)
                        if (st === 0) return
                        var dir = st > 0 ? 1 : -1
                        var got = tj.slide(index, dir, Math.abs(st), carBox.moved)
                        if (got > 0) {
                            carBox.moved = true
                            if (carBox.car.h) carBox.ax += dir * got * tj.cell
                            else carBox.ay += dir * got * tj.cell
                        }
                    }
                    onReleased: { if (!carBox.moved) tj.tapCar(index) }
                }
            }
        }
        // hint: where the hinted car ends up
        Rectangle {
            readonly property var hc: tj.hintCar >= 0 ? tj.cars[tj.hintCar] : null
            visible: hc !== null
            x: hc ? (hc.h ? hc.x + tj.hintDir * tj.hintK : hc.x) * tj.cell + 8 : 0
            y: hc ? (hc.h ? hc.y : hc.y + tj.hintDir * tj.hintK) * tj.cell + 8 : 0
            width: hc ? (hc.h ? hc.len * tj.cell - 16 : tj.cell - 16) : 0
            height: hc ? (hc.h ? tj.cell - 16 : hc.len * tj.cell - 16) : 0
            radius: 14; color: "transparent"; border.width: 6; border.color: "black"
        }
        MouseArea {
            anchors.fill: parent
            z: -1
            onClicked: function (m) {
                tj.tapCell(Math.floor(m.x / tj.cell), Math.floor(m.y / tj.cell))
            }
        }
    }
    Row { id: r1; anchors.top: board.bottom; anchors.topMargin: 22; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { width: tj.hintsOn ? 274 : 417; label: root.t("‹ Undo"); dim: tj.hist.length === 0; onClicked: tj.undo() }
        Btn { visible: tj.hintsOn; width: 274; label: root.t("Hint"); dim: tj.won; onClicked: tj.giveHint() }
        Btn { width: tj.hintsOn ? 274 : 417; label: root.t("Restart"); onClicked: tj.restart() } }
    Row { anchors.top: r1.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { width: 417; label: root.t("‹ Prev level"); dim: tj.lv === 0; onClicked: { if (tj.lv > 0) tj.load(tj.lv - 1) } }
        Btn { width: 417; label: root.t("Next level ›"); filled: tj.won; dim: tj.lv >= tj.levelCount - 1; onClicked: { if (tj.lv < tj.levelCount - 1) tj.load(tj.lv + 1) } } }
}

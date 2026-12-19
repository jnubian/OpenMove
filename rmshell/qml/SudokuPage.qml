import QtQuick
import "SudokuPen.js" as Pen
import "Handwriting.js" as HW
import "HintsGrid.js" as HG
Item {
    id: sp
    readonly property bool hl: root.setting("games.sudoku.highlight", true)
    readonly property bool mistakes: root.setting("games.sudoku.mistakes", false)
    function updatePenEcho() {
        if (echoRect) sys.releasePenEcho(echoRect[0], echoRect[1], echoRect[2], echoRect[3]); echoRect = null
        if (root.setting("games.sudoku.pen", true) === false || root.setting("games.pen", true) === false) return
        var p = board.mapToItem(null, 0, 0)
        echoRect = [p.x, p.y, board.width, board.height]
        sys.setPenEcho(p.x, p.y, board.width, board.height)
    }
    property var echoRect: null
    // ── hint: marks one cell and says why ──
    property var hintCells: []
    property string hintText: ""
    function clearHint() { hintCells = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        var h = HG.sudoku(root.sdkVal, root.sdkSol, root.sdkGiven, root.sdkSel)
        if (!hintText) root.sdkHints++
        hintCells = h.cells; hintText = root.t(h.text)
        // hint texts from HintsGrid.js (sudoku), shown through root.t:
        // t: "Only %1 fits here: 1-9 minus its row, column and box"
        // t: "This %1 is wrong. Only %2 fits here: 1-9 minus its row, column and box"
        // t: "Only this square in its row can be %1: the others are blocked"
        // t: "Only this square in its column can be %1: the others are blocked"
        // t: "Only this square in its box can be %1: the others are blocked"
        // t: "This %1 is wrong. Only this square in its row can be %2: the others are blocked"
        // t: "This %1 is wrong. Only this square in its column can be %2: the others are blocked"
        // t: "This %1 is wrong. Only this square in its box can be %2: the others are blocked"
        // t: "This %1 is wrong. Clear it and try again"
        // t: "Reveal: this square is %1"
        // t: "No hint: nothing is left to fill"
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: sp.clearHint() }
    Connections { target: root; function onSdkValChanged() { sp.clearHint() } function onSdkSelChanged() { sp.clearHint() } }
    Component.onDestruction: if (echoRect) sys.releasePenEcho(echoRect[0], echoRect[1], echoRect[2], echoRect[3])
    Component.onCompleted: {
        HW.attach(sys)
        Qt.callLater(updatePenEcho)
        if (root.sdkSol.length !== 81) {
            var lv = ["easy", "medium", "hard"].indexOf(root.setting("games.sudoku.level", "medium"))
            root.sdkLevel = lv >= 0 ? lv : 1
            root.sdkNew()
        }
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint)       // screenshot hook: "sudoku#hint"
        if (startPage.indexOf("#peninput") >= 0) {      // screenshot hook: "sudoku#peninput" writes a 7 into the first empty cell
            var c = 0
            while (c < 80 && root.sdkGiven[c]) c++
            var ox = 3 + (c % 9) * 94, oy = 3 + Math.floor(c / 9) * 94
            penCell = c
            var pts = []                                 // the top bar, then the diagonal
            for (var i = 0; i <= 8; i++) pts.push({ x: ox + 28 + i * 4.5, y: oy + 22 })
            for (i = 1; i <= 12; i++) pts.push({ x: ox + 64 - i * 2.2, y: oy + 22 + i * 4.2 })
            penStrokes = [pts]
            finishPen()
        }
    }

    // ── pen input: write a digit in a cell, scribble to clear ──
    property var penStrokes: []
    property int penCell: -1
    function cellAt(x, y) {
        var c = Math.floor((x - 3) / 94), r = Math.floor((y - 3) / 94)
        return c < 0 || r < 0 || c > 8 || r > 8 ? -1 : r * 9 + c
    }
    function nearCell(c, x, y) {                    // within 30 px of cell c
        var ox = 3 + (c % 9) * 94, oy = 3 + Math.floor(c / 9) * 94
        return x > ox - 30 && x < ox + 124 && y > oy - 30 && y < oy + 124
    }
    function finishPen() {
        settle.stop()
        var cell = penCell, strokes = penStrokes
        penCell = -1; penStrokes = []
        if (cell < 0) return
        var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9
        strokes.forEach(function (st) { st.forEach(function (p) { x0 = Math.min(x0, p.x); y0 = Math.min(y0, p.y); x1 = Math.max(x1, p.x); y1 = Math.max(y1, p.y) }) })
        wipe.x = x0 - 8; wipe.y = y0 - 8; wipe.width = x1 - x0 + 16; wipe.height = y1 - y0 + 16
        wipe.visible = true; wipe.opacity = wipe.opacity === 1 ? 0.99 : 1   // a change in that area makes the scene graph redraw it
        var ox = 3 + (cell % 9) * 94, oy = 3 + Math.floor(cell / 9) * 94
        var rel = strokes.map(function (st) { return st.map(function (p) { return { x: p.x - ox, y: p.y - oy } }) })
        var r = Pen.classify(rel, 94, penOpts(cell))
        root.touch()
        if (r.kind === "tap") root.sdkSel = cell
        else if (r.kind === "digit" && root.sdkNotesOn) { root.sdkSel = cell; root.sdkNote(cell, r.v) }
        else if (r.kind === "clear") { root.sdkPut(cell, 0); learnFrom({ type: "set", cell: cell, v: 0, t: Date.now() }) }
        else if (r.kind === "digit") { root.sdkPut(cell, r.v); learnFrom({ type: "pen", cell: cell, v: r.v, t: Date.now(), strokes: rel }) }
    }
    // context for the recognizer: only digits that are legal in this cell (not in its row, column or box)
    function penOpts(cell) {
        var b = root.sdkVal.slice(); b[cell] = 0
        return { allowed: Pen.legalDigits(b, cell) }
    }
    // a pen digit that the user then deletes / replaces within 10 s was misread: keep the strokes as a sample of the right digit
    property var penTrack: null
    function learnFrom(ev) {
        var t = Pen.track(penTrack, ev)
        penTrack = t.state
        if (t.learn) HW.teach("" + t.learn.v, t.learn.strokes)
    }
    function press(v) {
        if (root.sdkNotesOn && v > 0) { root.sdkNote(root.sdkSel, v); return }
        learnFrom({ type: "set", cell: root.sdkSel, v: v, t: Date.now() })
        root.sdkSet(v)
    }
    function liftPen() {                            // finish now when the one stroke is confidently a digit written in one go
        var c = penCell
        if (c >= 0 && penStrokes.length) {
            var ox = 3 + (c % 9) * 94, oy = 3 + Math.floor(c / 9) * 94
            var rel = penStrokes.map(function (st) { return st.map(function (p) { return { x: p.x - ox, y: p.y - oy } }) })
            var d = Pen.settleDelay(rel, 94, penOpts(c))
            if (d === 0) { finishPen(); return }
            settle.interval = d; settle.restart(); return
        }
        settle.interval = Pen.SETTLE_MS; settle.restart()
    }
    Timer { id: settle; interval: 350; onTriggered: sp.finishPen() }
    AppHeader { id: sdh; title: root.t("Sudoku"); back: "home"; note: root.sdkSolved() ? root.t("SOLVED") + (root.sdkHints ? " · " + (root.sdkHints > 1 ? root.t("%1 HINTS", root.sdkHints) : root.t("1 HINT")) : "") : root.caps(root.t(root.sdkLevels[root.sdkLevel][0])) }
    // t: "Easy"
    // t: "Medium"
    // t: "Hard"
    Item {
        id: board
        anchors.top: sdh.bottom; anchors.topMargin: 20; width: 858; height: 858
        Grid {
            x: 3; y: 3; columns: 9
            Repeater {
                model: 81
                Rectangle {
                    readonly property int ci: index
                    readonly property int v: root.sdkVal[index] || 0
                    readonly property bool given: (root.sdkGiven[index] || 0) !== 0
                    readonly property bool sel: root.sdkSel === index
                    readonly property bool same: sp.hl && !sel && v !== 0 && root.sdkSel >= 0 && root.sdkVal[root.sdkSel] === v
                    width: 94; height: 94
                    color: sel ? "black" : same ? "#ddd" : "white"
                    border.color: "#bbb"; border.width: 1
                    Text {
                        anchors.centerIn: parent; visible: parent.v !== 0; text: parent.v
                        font.family: parent.given ? root.sans : root.serif; font.pixelSize: root.fs(parent.given ? 46 : 56)
                        font.weight: parent.given ? Font.Bold : Font.Normal
                        color: parent.sel ? "white" : (root.sdkWrong.indexOf(index) >= 0 || (sp.mistakes && !parent.given && parent.v !== 0 && parent.v !== root.sdkSol[index])) ? root.accent : (parent.given ? "black" : root.blue)
                    }
                    Grid {                                     // pencil marks: 3x3 mini grid
                        anchors.fill: parent; anchors.margins: 6; columns: 3; visible: parent.v === 0
                        Repeater {
                            model: 9
                            Text {
                                width: (94 - 12) / 3; height: (94 - 12) / 3; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                readonly property bool on: ((root.sdkNotes[parent.parent.ci] || 0) & (1 << (index + 1))) !== 0
                                text: on ? index + 1 : ""; font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.DemiBold
                                color: parent.parent.sel ? "white" : "#444"
                            }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: { root.touch(); root.sdkSel = index } }
                    Rectangle { visible: sp.hintCells.indexOf(index) >= 0; anchors.fill: parent; color: "transparent"; border.width: 6; border.color: root.accent }
                }
            }
        }
        Rectangle {                                    // after a digit: repaint where the ink was (the pen draws it straight to the panel)
            id: wipe
            color: "#01ffffff"; visible: false
        }
        MouseArea {                                    // the pen arrives as a real mouse; a finger is a touch-synthesised one and falls through to the cells
            anchors.fill: parent
            enabled: root.setting("games.sudoku.pen", true) !== false && root.setting("games.pen", true) !== false
            preventStealing: true
            onPressed: (m) => {
                if (m.source !== Qt.MouseEventNotSynthesized) { m.accepted = false; return }
                var c = sp.cellAt(m.x, m.y)
                if (c < 0) { m.accepted = false; return }
                settle.stop()
                if (sp.penCell >= 0 && c !== sp.penCell && !sp.nearCell(sp.penCell, m.x, m.y)) sp.finishPen()
                else if (sp.penCell >= 0) c = sp.penCell      // an X stroke that overshoots the cell still belongs to it
                sp.penCell = c
                var a = sp.penStrokes.slice(); a.push([{ x: m.x, y: m.y }]); sp.penStrokes = a
            }
            onPositionChanged: (m) => {
                var a = sp.penStrokes
                if (!a.length) return
                a[a.length - 1].push({ x: m.x, y: m.y })
            }
            onReleased: sp.liftPen()
            onCanceled: { settle.interval = Pen.SETTLE_MS; settle.restart() }
        }
        Repeater {                                     // the 3×3 box lines
            model: 4
            Rectangle { x: index * 282; y: 0; width: 6; height: 852; color: "black" }
        }
        Repeater {
            model: 4
            Rectangle { x: 0; y: index * 282; width: 852; height: 6; color: "black" }
        }
    }
    Row {
        id: pad
        anchors.top: board.bottom; anchors.topMargin: 26; spacing: 8
        Repeater {
            model: 9
            Button { width: (858 - 8 * 9) / 10; height: 100; size: 44; label: index + 1; onClicked: sp.press(index + 1) }
        }
        Button { width: (858 - 8 * 9) / 10; height: 100; size: 30; label: root.t("Del"); onClicked: sp.press(0) }
    }
    Row {
        id: btnRow
        anchors.top: pad.bottom; anchors.topMargin: 18; spacing: 12
        Button { width: (858 - 48) / 5; label: root.t("New · %1", root.t(root.sdkLevels[root.sdkLevel][0])); size: 24; filled: true; onClicked: { root.sdkHints = 0; root.sdkNew() } }
        Button { width: (858 - 48) / 5; label: root.t("Level"); size: 26; onClicked: root.sdkLevel = (root.sdkLevel + 1) % 3 }
        Button { width: (858 - 48) / 5; label: root.t("Check"); size: 26
                 onClicked: { var w = []; for (var i = 0; i < 81; i++) if (root.sdkVal[i] && root.sdkVal[i] !== root.sdkSol[i]) w.push(i); root.sdkWrong = w } }
        Button { width: (858 - 48) / 5; label: root.t("Notes"); size: 26; filled: root.sdkNotesOn; onClicked: root.sdkNotesOn = !root.sdkNotesOn }
        Button { width: (858 - 48) / 5; label: root.t("Hint"); size: 26; visible: root.setting("games.hints", true) !== false && !root.sdkSolved(); onClicked: sp.showHint() }
    }
    Text {
        anchors.top: btnRow.bottom; anchors.topMargin: 22; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.family: root.serif; font.pixelSize: root.fs(32); color: "black"; text: sp.hintText
    }
}

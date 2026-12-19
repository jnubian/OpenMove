import QtQuick
import "HintsLogic.js" as HL
Item {
    id: ng
    // original 10×10 pictures ("#" filled)
    readonly property var pictures: [
        ["Heart",    [".##...##..", "####.####.", "#########.", "#########.", ".#######..", "..#####...", "...###....", "....#.....", "..........", ".........."]],
        ["Windmill", ["#...#.....", ".#.#......", "..#.......", ".#.#......", "#.###.....", "..###.....", "..###.....", ".#####....", ".##.##....", "##########"]],
        ["Tulip",    ["..#.#.#...", "..#####...", "..#####...", "...###....", "....#.....", "#...#...#.", "##..#..##.", ".##.#.##..", "..#####...", "....#....."]],
        ["House",    ["....##....", "...####...", "..######..", ".########.", "##########", ".#......#.", ".#.##.#.#.", ".#.##.#.#.", ".#.##...#.", ".########."]],
        ["Cat",      ["#.......#.", "##.....##.", "#########.", "#.##.##.#.", "#########.", "####.####.", ".#######..", "..#####...", ".#######..", "#########."]],
        ["Boat",     ["....#.....", "....##....", "....###...", "....####..", "....#####.", "....#.....", "##########", ".########.", "..######..", ".........."]],
        ["Mushroom", ["...####...", ".########.", "##.####.##", "##########", "#.######.#", "...####...", "...#..#...", "...#..#...", "...####...", ".........."]],
        ["Cup",      ["..#..#....", "...#..#...", "..#..#....", "..........", "#######...", "#######.#.", "#######..#", "#######.#.", ".#####....", "########.."]],
        ["Key",      ["..####....", ".##..##...", ".#....#...", ".##..##...", "..####....", "...##.....", "...##.....", "...####...", "...##.....", "...###...."]],
        ["Fish",     ["...####...", "..######.#", ".##.#####.", "#########.", "########..", ".#######..", "..######.#", "...####...", "..........", ".........."]],
        ["Tree",     ["....##....", "...####...", "..######..", "...####...", "..######..", ".########.", "##########", "....##....", "....##....", "..######.."]],
        ["Bike",     [".....##...", "......#...", ".##..###..", "..#.#..#..", ".####..##.", "#..##.#..#", "#..#..#..#", "#..#..#..#", ".##....##.", ".........."]]]
    property int puzzle: 0                    // index, or -1 random
    property int n: 10
    property var sol: []
    property var cells: []                    // 0 empty, 1 filled, 2 crossed
    property bool crossMode: false
    property bool solved: false
    property string title: ""
    property var hintCells: []
    property var hintRefs: []
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintCells = []; hintRefs = []; hintText = ""; hintTimer.stop() }
    function showHint() {
        var h = HL.nonogram(ng.n, ng.cells, ng.sol)
        if (!hintText && h.kind !== "none") hints++
        hintCells = h.cells; hintRefs = h.refs || []; hintText = root.t(h.text)
        hintTimer.restart()
    }
    Timer { id: hintTimer; interval: 8000; onTriggered: ng.clearHint() }
    // hint texts from HintsLogic.js nonogram():
    // t: "Row %1 can't match its numbers. One of its marks is wrong"
    // t: "Column %1 can't match its numbers. One of its marks is wrong"
    // t: "Row %1: the %2 has only %3 squares to slide, so these are always filled"
    // t: "Column %1: the %2 has only %3 squares to slide, so these are always filled"
    // t: "Row %1: the %2 has only %3 square to slide, so these are always filled"
    // t: "Column %1: the %2 has only %3 square to slide, so these are always filled"
    // t: "Row %1: its numbers take %2 of %3 squares, so these are always filled"
    // t: "Column %1: its numbers take %2 of %3 squares, so these are always filled"
    // t: "Row %1: only one place fits its numbers and your marks, so these are filled"
    // t: "Column %1: only one place fits its numbers and your marks, so these are filled"
    // t: "Row %1: no number can reach these squares, so cross them"
    // t: "Column %1: no number can reach these squares, so cross them"
    // t: "No hint: nothing is left to mark"
    // t: "No hint: nothing is forced yet. Check your marks against the numbers"
    // t: "Reveal: this square is filled"
    // t: "Reveal: this square stays empty"
    // picture names (shown when solved):
    // t: "Heart"
    // t: "Windmill"
    // t: "Tulip"
    // t: "House"
    // t: "Cat"
    // t: "Boat"
    // t: "Mushroom"
    // t: "Cup"
    // t: "Key"
    // t: "Fish"
    // t: "Tree"
    // t: "Bike"
    // t: "Random"
    readonly property bool hintOn: root.setting("games.hints", true) !== false
    onCellsChanged: clearHint()
    function clues(grid, row, k) { var out = [], run = 0
        for (var i = 0; i < n; i++) { var v = row ? grid[k * n + i] === 1 : grid[i * n + k] === 1; if (v) run++; else if (run) { out.push(run); run = 0 } }
        if (run) out.push(run); return out.length ? out : [0] }
    function load(p) {
        puzzle = p; var s = []
        if (p >= 0) { n = 10; pictures[p][1].forEach(function(r) { for (var i = 0; i < 10; i++) s.push(r[i] === "#" ? 1 : 0) }); title = "?" }
        else { n = 12; for (var i = 0; i < n * n; i++) s.push(Math.random() < 0.58 ? 1 : 0); title = "Random" }
        sol = s; var z = []; for (var k = 0; k < n * n; k++) z.push(0); cells = z; solved = false; hints = 0; clearHint()
    }
    function check() {
        for (var k = 0; k < n; k++) { if (clues(cells, true, k).join() !== clues(sol, true, k).join() || clues(cells, false, k).join() !== clues(sol, false, k).join()) return }
        solved = true; if (puzzle >= 0) title = pictures[puzzle][0]
        var o = {}; try { o = JSON.parse(sys.readData("nonogram") || "{}") } catch (e) {} ; o[puzzle] = true; sys.writeData("nonogram", JSON.stringify(o))
    }
    property var doneSet: ({})
    Component.onCompleted: { try { doneSet = JSON.parse(sys.readData("nonogram") || "{}") } catch (e) {} load(0); if (startPage.indexOf("#hint") >= 0) Qt.callLater(showHint) }
    readonly property real clueW: 190
    readonly property real cell: (858 - clueW) / n
    AppHeader { id: hd; title: root.t("Nonograms"); note: ng.solved ? root.t(ng.title).toUpperCase() + " ✓" + (ng.hints ? " · " + (ng.hints > 1 ? root.t("%1 HINTS", ng.hints) : root.t("1 HINT")) : "") : (ng.puzzle >= 0 ? root.t("PICTURE %1/%2", ng.puzzle + 1, ng.pictures.length) : root.t("RANDOM 12×12")) }
    Item {
        id: board; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: ng.clueW + ng.n * ng.cell
        Repeater { model: ng.n     // column clues
            Column { x: ng.clueW + index * ng.cell; y: ng.clueW - height - 4; width: ng.cell
                readonly property var cl: ng.clues(ng.sol, false, index)
                readonly property bool ok: ng.clues(ng.cells, false, index).join() === cl.join()
                Repeater { model: parent.cl
                    Text { width: ng.cell; horizontalAlignment: Text.AlignHCenter; text: modelData; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(ng.n > 10 ? 20 : 24)
                           color: parent.ok ? root.green : "black" } } } }
        Repeater { model: ng.n     // row clues
            Row { y: ng.clueW + index * ng.cell; height: ng.cell; spacing: 8; layoutDirection: Qt.RightToLeft; width: ng.clueW - 10
                readonly property var cl: ng.clues(ng.sol, true, index)
                readonly property bool ok: ng.clues(ng.cells, true, index).join() === cl.join()
                Repeater { model: parent.cl.slice().reverse()
                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(ng.n > 10 ? 20 : 24)
                           color: parent.ok ? root.green : "black" } } } }
        Rectangle { x: ng.clueW - 2; y: ng.clueW - 2; width: ng.n * ng.cell + 4; height: width; color: "black" }
        Repeater { model: ng.n * ng.n
            Rectangle { x: ng.clueW + (index % ng.n) * ng.cell + 1; y: ng.clueW + Math.floor(index / ng.n) * ng.cell + 1; width: ng.cell - 2; height: ng.cell - 2
                readonly property int v: ng.cells[index] || 0
                color: v === 1 ? (ng.solved ? root.blue : "#222") : "white"
                Text { anchors.centerIn: parent; visible: parent.v === 2; text: "×"; font.pixelSize: root.fs(ng.cell * 0.7); color: "#aaa" } } }
        Repeater { model: ng.hintCells     // the hinted squares
            Rectangle { x: ng.clueW + (modelData % ng.n) * ng.cell; y: ng.clueW + Math.floor(modelData / ng.n) * ng.cell; width: ng.cell; height: ng.cell
                        color: "transparent"; border.width: 5; border.color: root.accent } }
        Repeater { model: ng.n / 5 + 1     // 5-cell guide lines
            Rectangle { x: ng.clueW + index * 5 * ng.cell - 2; y: ng.clueW; width: 4; height: ng.n * ng.cell; color: "black" } }
        Repeater { model: ng.n / 5 + 1
            Rectangle { y: ng.clueW + index * 5 * ng.cell - 2; x: ng.clueW; height: 4; width: ng.n * ng.cell; color: "black" } }
        MouseArea {                             // tap or drag to paint
            x: ng.clueW; y: ng.clueW; width: ng.n * ng.cell; height: width
            property int paint: -1
            function idx(mx, my) { var c = Math.floor(mx / ng.cell), r = Math.floor(my / ng.cell); return c < 0 || r < 0 || c >= ng.n || r >= ng.n ? -1 : r * ng.n + c }
            function set(i) { if (i < 0 || ng.solved || ng.cells[i] === paint) return; var a = ng.cells.slice(); a[i] = paint; ng.cells = a }
            onPressed: { var i = idx(mouse.x, mouse.y); if (i < 0 || ng.solved) return; var want = ng.crossMode ? 2 : 1; paint = ng.cells[i] === want ? 0 : want; set(i) }
            onPositionChanged: set(idx(mouse.x, mouse.y))
            onReleased: ng.check()
        }
        PenCells { mode: "mark"; cellsX: ng.n; cellsY: ng.n; cellW: ng.cell; cellH: ng.cell; originX: ng.clueW; originY: ng.clueW
                   testPick: function () { return [0, 1, 2] }
                   onMarked: (c, kind) => {                // fill (dot or scribble) = filled, cross = crossed; the same mark again clears
                       if (ng.solved) return
                       var want = kind === "cross" ? 2 : 1, a = ng.cells.slice(); a[c] = a[c] === want ? 0 : want; ng.cells = a; ng.check() } }
    }
    Serif { anchors.top: board.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(ng.hintText ? 32 : 44); font.weight: Font.DemiBold
            color: ng.solved ? root.green : ng.hintText ? "black" : "#777"; text: ng.solved ? (ng.puzzle >= 0 ? root.t("It's a %1!", root.t(ng.title).toLowerCase()) : root.t("Solved!")) : ng.hintText ? ng.hintText : root.t("Fill cells so every row and column matches its numbers") ; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap }
    Row { anchors.bottom: parent.bottom; spacing: 10
        Btn { width: 164; label: ng.crossMode ? root.t("Mode: ×") : root.t("Mode: fill"); filled: ng.crossMode; size: 24; onClicked: ng.crossMode = !ng.crossMode }
        Btn { width: 164; label: root.t("‹ Prev"); size: 24; onClicked: ng.load(ng.puzzle <= 0 ? ng.pictures.length - 1 : ng.puzzle - 1) }
        Btn { width: 164; label: root.t("Next ›"); size: 24; filled: ng.solved; onClicked: ng.load(ng.puzzle < 0 || ng.puzzle >= ng.pictures.length - 1 ? 0 : ng.puzzle + 1) }
        Btn { width: 164; label: root.t("Random"); size: 24; onClicked: ng.load(-1) }
        Btn { width: 164; label: root.t("Hint"); size: 24; visible: ng.hintOn && !ng.solved; onClicked: ng.showHint() } }
}

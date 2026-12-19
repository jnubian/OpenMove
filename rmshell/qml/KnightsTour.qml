import QtQuick
import "KnightsTour.js" as K
Item {
    id: kt
    property int n: 5
    property var path: []                // visited squares in order
    property int hintCell: -1
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property int hints: 0            // hints used on the current tour
    property var tours: [0, 0, 0, 0]     // completed tours for 5x5 .. 8x8
    property var bestHints: [-1, -1, -1, -1]   // fewest hints for a completed tour, -1 = none
    property string msg: root.t("Tap any square to start the tour")
    readonly property real cs: 858 / n
    readonly property var legal: K.legal(n, path)
    readonly property bool complete: path.length === n * n
    readonly property bool stuck: path.length > 0 && !complete && legal.length === 0
    readonly property int current: path.length ? path[path.length - 1] : -1

    function save() { sys.writeData("knightstour", JSON.stringify({ n: n, tours: tours, bestHints: bestHints })) }
    function reset() {
        path = []; hintCell = -1; hints = 0
        msg = root.t("Tap any square to start the tour")
    }
    function setSize(v) { n = v; reset() }
    function tap(i) {
        if (complete) return
        if (path.length === 0) {
            path = [i]; msg = root.t("Now jump with knight moves to unvisited squares")
            return
        }
        if (path.indexOf(i) >= 0) { msg = root.t("That square is already visited"); return }
        if (legal.indexOf(i) < 0) { msg = root.t("Not a knight's move away"); return }
        path = path.concat([i])
        hintCell = -1
        if (complete) {
            var idx = n - 5
            var t = tours.slice(); t[idx] = t[idx] + 1; tours = t
            if (bestHints[idx] < 0 || hints < bestHints[idx]) {
                var b = bestHints.slice(); b[idx] = hints; bestHints = b
            }
            save()
            msg = hints === 0 ? root.t("Complete! Every square visited with no hints") : hints === 1 ? root.t("Complete! Every square visited with 1 hint") : root.t("Complete! Every square visited with %1 hints", hints)
        } else if (legal.length === 0) {
            msg = root.t("No moves left. Undo or start again.")
        } else {
            msg = root.t("%1 squares left", n * n - path.length)
        }
    }
    function undo() {
        if (path.length === 0) return
        path = path.slice(0, path.length - 1)
        hintCell = -1
        msg = path.length ? root.t("Undone") : root.t("Tap any square to start the tour")
    }
    function giveHint() {
        if (complete) return
        if (path.length === 0) { msg = root.t("Start the tour first. Any square will do"); return }
        var h = K.hintInfo(n, path, 20000)
        if (!h) { msg = root.t("No moves left. Undo or start again."); return }
        hintCell = h.cell; hints++; hintTimer.restart()
        msg = h.tour ? root.t("Jump to the ringed square: the tour can still finish") : root.t("Jump to the ringed square: it has the fewest onward moves")
    }

    Timer { id: hintTimer; interval: 8000; onTriggered: kt.hintCell = -1 }
    Component.onCompleted: {
        if (startPage.indexOf("#hint") >= 0) Qt.callLater(function() { tap(0); giveHint() })
        try {
            var d = JSON.parse(sys.readData("knightstour") || "{}")
            if (d.tours && d.tours.length === 4) tours = d.tours
            if (d.bestHints && d.bestHints.length === 4) bestHints = d.bestHints
            if (d.n >= 5 && d.n <= 8) n = d.n
        } catch (e) {}
    }

    AppHeader { id: hd; title: root.t("Knight's Tour"); note: kt.stuck ? root.t("NO MOVES LEFT") : root.t("TOURS %1", kt.tours[kt.n - 5]) + " · " + kt.n + "×" + kt.n + (kt.complete && kt.hints > 0 ? " · " + (kt.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", kt.hints)) : "") }
    Serif { id: st; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
            width: 820; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
            color: kt.complete ? root.green : kt.path.length > 0 && kt.legal.length === 0 && !kt.complete ? root.accent : "black"
            text: kt.msg }
    Serif { id: info; anchors.top: st.bottom; anchors.topMargin: 8; anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: root.fs(28); color: "#444"
            text: root.t("Visited %1 of %2", kt.path.length, kt.n * kt.n) + "   ·   " + root.t("Hints %1", kt.hints) + "   ·   " + root.t("Best %1", kt.bestHints[kt.n - 5] < 0 ? root.t("none") : root.t("%1 hints", kt.bestHints[kt.n - 5])) }

    Item {
        id: board
        anchors.top: info.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; height: 858
        Repeater {
            model: kt.n * kt.n
            Rectangle {
                id: sq
                readonly property int ord: kt.path.indexOf(index) + 1
                readonly property bool isLegal: kt.legal.indexOf(index) >= 0
                readonly property bool isHint: kt.hintCell === index
                readonly property bool isCur: kt.current === index
                x: (index % kt.n) * kt.cs; y: Math.floor(index / kt.n) * kt.cs; width: kt.cs; height: kt.cs
                color: isCur ? root.blue : ((index % kt.n + Math.floor(index / kt.n)) % 2 === 0 ? "white" : "#e2e2e2")
                border.width: isHint ? 6 : 2
                border.color: isHint ? "black" : "#777"
                Text { anchors.centerIn: parent; visible: sq.ord > 0
                       text: sq.ord; font.family: root.serif; font.pixelSize: root.fs(Math.max(20, kt.cs * 0.42)); font.weight: Font.DemiBold
                       color: sq.isCur ? "white" : "black" }
                Rectangle { visible: sq.isLegal && !sq.isHint; anchors.centerIn: parent; width: kt.cs * 0.26; height: width
                            radius: width / 2; color: root.blue }
                MouseArea { anchors.fill: parent; onClicked: kt.tap(index) }
            }
        }
    }
    Row { id: r1; anchors.top: board.bottom; anchors.topMargin: 22; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { width: kt.hintsOn ? 274 : 417; label: root.t("‹ Undo"); onClicked: kt.undo() }
        Btn { visible: kt.hintsOn; width: 274; label: root.t("Hint"); dim: kt.complete || kt.path.length === 0; onClicked: kt.giveHint() }
        Btn { width: kt.hintsOn ? 274 : 417; label: root.t("Restart"); onClicked: kt.reset() } }
    Row { anchors.top: r1.bottom; anchors.topMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
        Btn { width: 417; label: root.t("Size %1", kt.n + "×" + kt.n); onClicked: kt.setSize(kt.n >= 8 ? 5 : kt.n + 1) }
        NewBtn { width: 417; caption: root.t("New tour"); filledWhen: kt.complete || kt.stuck; busy: kt.path.length > 1 && !kt.complete && !kt.stuck; onConfirmed: kt.reset() } }
}

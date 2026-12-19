import QtQuick
import "RouletteLib.js" as RL
Item {
    id: rl
    Bank { id: bank }
    property var bets: ({})            // {key: amount} placed this round
    property var stack: []             // [key, amount] in placing order, for Undo
    property var lastBets: ({})        // last round's bets, for Repeat
    property var lastWinners: []
    property int chip: 25
    property int last: -1              // last spin, -1 before the first
    property var hist: []              // recent results, newest first
    property int spins: 0
    property int bestWin: 0
    property string msg: "Place chips on the table, then spin"     // English (colour logic reads it); shown through root.t
    // t: "Place chips on the table, then spin"
    // t: "Not enough chips for that chip"
    // t: "Nothing to undo"
    // t: "Bets cleared"
    // t: "No previous bets"
    // t: "Clear bets first"
    // t: "Not enough chips to repeat"
    // t: "Repeated last bets"
    // t: "Place a bet first"
    // t: "Won %1 chips"
    // t: "Break even"
    // t: "Lost %1 chips"
    readonly property var chips: [5, 25, 100, 500]
    readonly property var outside: [{ k: "low", t: "1 – 18" }, { k: "even", t: root.t("EVEN") }, { k: "red", t: root.t("RED") },
                                    { k: "black", t: root.t("BLACK") }, { k: "odd", t: root.t("ODD") }, { k: "high", t: "19 – 36" }]
    readonly property var dozens: [{ k: "d1", t: root.t("1st 12") }, { k: "d2", t: root.t("2nd 12") }, { k: "d3", t: root.t("3rd 12") }]
    readonly property var columns: [{ k: "c1", t: root.t("Column %1 · 2:1", 1) }, { k: "c2", t: root.t("Column %1 · 2:1", 2) }, { k: "c3", t: root.t("Column %1 · 2:1", 3) }]
    readonly property int staked: { var s = 0; for (var k in bets) s += bets[k]; return s }

    function colOf(c) { return c === "r" ? root.accent : (c === "g" ? root.green : "black") }
    function amt(k) { return bets[k] || 0 }
    function save() { sys.writeData("roulette", JSON.stringify({ hist: hist, spins: spins, bestWin: bestWin })) }

    function place(k) {
        if (bank.chips < chip) { msg = "Not enough chips for that chip"; return }
        var b = JSON.parse(JSON.stringify(bets)); b[k] = (b[k] || 0) + chip; bets = b
        var s = stack.slice(); s.push([k, chip]); stack = s
        bank.add(-chip); msg = ""
    }
    function undo() {
        if (stack.length === 0) { msg = "Nothing to undo"; return }
        var s = stack.slice(), e = s.pop(); stack = s
        var b = JSON.parse(JSON.stringify(bets)); b[e[0]] -= e[1]; if (b[e[0]] <= 0) delete b[e[0]]; bets = b
        bank.add(e[1]); msg = ""
    }
    function clearBets() {
        if (staked === 0) return
        bank.add(staked); bets = ({}); stack = []; msg = "Bets cleared"
    }
    function repeat() {
        var sum = 0; for (var k in lastBets) sum += lastBets[k]
        if (staked > 0 || sum === 0) { msg = sum === 0 ? "No previous bets" : "Clear bets first"; return }
        if (bank.chips < sum) { msg = "Not enough chips to repeat"; return }
        bets = JSON.parse(JSON.stringify(lastBets)); stack = []; bank.add(-sum); msg = "Repeated last bets"
    }
    function spinNow() {
        if (staked === 0) { msg = "Place a bet first"; return }
        var n = RL.spin(), r = RL.settle(bets, n)
        last = n; hist = [n].concat(hist).slice(0, 12)
        lastBets = JSON.parse(JSON.stringify(bets)); lastWinners = r.winners
        bets = ({}); stack = []
        if (r.returned > 0) bank.add(r.returned)
        spins++
        if (r.net > bestWin) bestWin = r.net
        msg = r.net > 0 ? "Won " + r.net + " chips" : (r.net === 0 ? "Break even" : "Lost " + (-r.net) + " chips")
        save()
    }

    Component.onDestruction: if (staked > 0) bank.add(staked)
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("roulette") || "{}"); hist = o.hist || []; spins = o.spins || 0; bestWin = o.bestWin || 0 } catch (e) {}
    }

    AppHeader { id: hd; title: root.t("Roulette"); note: root.t("%1 CHIPS", bank.chips) }

    // Result
    Rectangle {
        id: ball
        x: 40; y: 140; width: 200; height: 200; radius: 100; border.width: 5; border.color: "black"
        color: rl.last < 0 ? "#eeeeee" : rl.colOf(RL.colour(rl.last))
        Text { anchors.centerIn: parent; text: rl.last < 0 ? "–" : rl.last; font.family: root.sans; font.pixelSize: root.fs(96); font.weight: Font.Bold
               color: rl.last < 0 ? "#999" : "white" }
    }
    Text { x: 280; y: 150; width: 540; wrapMode: Text.WordWrap; text: root.t(rl.msg); font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.DemiBold
           color: rl.msg.indexOf("Won") === 0 ? root.green : (rl.msg.indexOf("Lost") === 0 ? root.accent : "black") }
    Caps { x: 280; y: 276; width: 540; color: "#666"; text: rl.last < 0 ? root.t("EUROPEAN WHEEL · ONE ZERO") :
           (rl.last === 0 ? root.t("ZERO · GREEN") : RL.colour(rl.last) === "r" ? root.t("RED") : root.t("BLACK")) + " · " + (rl.last === 0 ? root.t("NO EVEN/ODD") : (rl.last % 2 ? root.t("ODD") : root.t("EVEN"))) + " · " + (rl.last === 0 ? "" : rl.last <= 18 ? "1–18" : "19–36") }
    Caps { x: 280; y: 314; width: 540; color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 2; text: rl.last < 0 ? "" : root.t("ON THE WHEEL: %1", RL.neighbours(rl.last, 3).join("  ")) }
    Row { x: 40; y: 352; spacing: 8
        Repeater { model: rl.hist.slice(0, 10)
            Rectangle { width: 40; height: 40; radius: 20; border.width: 2; border.color: "black"
                        color: rl.colOf(RL.colour(modelData))
                        Text { anchors.centerIn: parent; text: modelData; font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; color: "white" } } } }

    // Table: zero + 3 x 12 numbers
    Rectangle {
        id: zero; x: 3; y: 404; width: 84; height: 288; border.width: 2; border.color: "black"
        readonly property bool won: rl.last === 0
        color: won ? "black" : "#d6eedc"
        Text { anchors.centerIn: parent; text: "0"; font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.Bold; color: parent.won ? "white" : root.green }
        Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 8; font.family: root.sans; font.pixelSize: root.fs(20)
               font.weight: Font.Bold; color: parent.won ? "white" : root.blue; text: rl.amt("n0") > 0 ? rl.amt("n0") : "" }
        MouseArea { anchors.fill: parent; onClicked: rl.place("n0") }
    }
    Repeater {
        model: 36
        Rectangle {
            readonly property int n: index + 1
            readonly property bool won: rl.last === n
            x: 3 + 84 + RL.gridCol(n) * 64; y: 404 + RL.gridRow(n) * 96; width: 64; height: 96
            border.width: 2; border.color: "black"
            color: won ? "black" : "white"
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 16; text: n; font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.Bold
                   color: parent.won ? "white" : rl.colOf(RL.colour(n)) }
            Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; font.family: root.sans; font.pixelSize: root.fs(19)
                   font.weight: Font.Bold; color: parent.won ? "white" : root.blue; text: rl.amt("n" + n) > 0 ? rl.amt("n" + n) : "" }
            MouseArea { anchors.fill: parent; onClicked: rl.place("n" + n) }
        }
    }

    // Dozens and columns
    Repeater {
        model: rl.dozens
        Rectangle {
            readonly property bool won: rl.lastWinners.indexOf(modelData.k) >= 0
            x: 3 + index * 284; y: 700; width: 284; height: 76; border.width: won ? 6 : 2; border.color: "black"; color: won ? "#fbe8bf" : "white"
            Text { anchors.centerIn: parent; text: modelData.t; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold }
            Text { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; font.family: root.sans; font.pixelSize: root.fs(22)
                   font.weight: Font.Bold; color: root.blue; text: rl.amt(modelData.k) > 0 ? rl.amt(modelData.k) : "" }
            MouseArea { anchors.fill: parent; onClicked: rl.place(modelData.k) }
        }
    }
    Repeater {
        model: rl.columns
        Rectangle {
            readonly property bool won: rl.lastWinners.indexOf(modelData.k) >= 0
            x: 3 + index * 284; y: 782; width: 284; height: 76; border.width: won ? 6 : 2; border.color: "black"; color: won ? "#fbe8bf" : "white"
            Text { anchors.centerIn: parent; text: modelData.t; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold }
            Text { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; font.family: root.sans; font.pixelSize: root.fs(22)
                   font.weight: Font.Bold; color: root.blue; text: rl.amt(modelData.k) > 0 ? rl.amt(modelData.k) : "" }
            MouseArea { anchors.fill: parent; onClicked: rl.place(modelData.k) }
        }
    }

    // Outside bets
    Repeater {
        model: rl.outside
        Rectangle {
            readonly property bool won: rl.lastWinners.indexOf(modelData.k) >= 0
            readonly property bool isRed: modelData.k === "red"
            x: index * 143; y: 866; width: 142; height: 90; border.width: won ? 6 : 2; border.color: "black"
            color: won ? "#fbe8bf" : (isRed ? "#f7d0d2" : "white")
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 14; text: modelData.t; font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.DemiBold
                   color: parent.isRed ? root.accent : "black" }
            Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 8; font.family: root.sans; font.pixelSize: root.fs(20)
                   font.weight: Font.Bold; color: root.blue; text: rl.amt(modelData.k) > 0 ? rl.amt(modelData.k) : "" }
            MouseArea { anchors.fill: parent; onClicked: rl.place(modelData.k) }
        }
    }

    // Chip selector
    Row {
        id: chipRow; x: 3; y: 984; spacing: 12
        Caps { width: 120; anchors.verticalCenter: parent.verticalCenter; text: root.t("CHIP") }
        Repeater {
            model: rl.chips
            Btn { width: 160; height: 96; size: 34; label: modelData; filled: rl.chip === modelData; dim: bank.chips < modelData
                  onClicked: rl.chip = modelData }
        }
    }
    Row {
        id: actRow; x: 3; y: 1100; spacing: 6
        Btn { width: 240; height: 110; size: 40; filled: true; label: root.t("Spin"); dim: rl.staked === 0; onClicked: rl.spinNow() }
        Btn { width: 200; height: 110; size: 30; label: root.t("Undo"); dim: rl.stack.length === 0; onClicked: rl.undo() }
        Btn { width: 200; height: 110; size: 30; label: root.t("Clear"); dim: rl.staked === 0; onClicked: rl.clearBets() }
        Btn { width: 200; height: 110; size: 30; label: root.t("Repeat"); onClicked: rl.repeat() }
    }
    Row {
        x: 3; y: 1232; spacing: 12
        Btn { visible: bank.chips < 5; width: 852; height: 96; size: 30; label: root.t("Out of chips · refill 1000"); onClicked: bank.add(1000 - bank.chips) }
    }
    Caps { x: 3; y: 1350; width: 852; color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 1.5
           text: root.t("STAKED %1   ·   SPINS %2   ·   BEST WIN +%3   ·   HOUSE EDGE 2.7%", rl.staked, rl.spins, rl.bestWin) }
}

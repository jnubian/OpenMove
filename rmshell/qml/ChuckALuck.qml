import QtQuick
Item {
    id: cl
    Bank { id: bank }
    property var dice: [0, 0, 0]
    property var bets: ({})            // key: "1".."6" for numbers, "big" or "small"
    property var lastBets: ({})
    property var stack: []             // placed keys, for Undo
    property var lastWinners: []
    property int chip: 25
    property int rolls: 0
    property var counts: [0, 0, 0, 0, 0, 0, 0]   // how often each face has come up, index 1..6
    property int bestWin: 0
    // msg stays English (its colour is picked from it) and is translated where shown:
    // t: "Place bets, then roll the three dice"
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
    // t: "Won %1 chips · triple %2 — big and small lose"
    // t: "Break even · triple %1 — big and small lose"
    // t: "Lost %1 chips · triple %2 — big and small lose"
    property string msg: "Place bets, then roll the three dice"
    readonly property var chips: [5, 25, 100, 500]
    readonly property int staked: { var s = 0; for (var k in bets) s += bets[k]; return s }
    readonly property int total: dice[0] + dice[1] + dice[2]

    function amt(k) { return bets[k] || 0 }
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
    function clearBets() { if (staked === 0) return; bank.add(staked); bets = ({}); stack = []; msg = "Bets cleared" }
    function repeat() {
        var sum = 0; for (var k in lastBets) sum += lastBets[k]
        if (staked > 0 || sum === 0) { msg = sum === 0 ? "No previous bets" : "Clear bets first"; return }
        if (bank.chips < sum) { msg = "Not enough chips to repeat"; return }
        bets = JSON.parse(JSON.stringify(lastBets)); stack = []; bank.add(-sum); msg = "Repeated last bets"
    }
    function roll() {
        if (staked === 0) { msg = "Place a bet first"; return }
        var d = [1 + Math.floor(Math.random() * 6), 1 + Math.floor(Math.random() * 6), 1 + Math.floor(Math.random() * 6)]
        var c = counts.slice(), cash = 0, win = [], triple = d[0] === d[1] && d[1] === d[2]
        for (var i = 0; i < 3; i++) c[d[i]]++
        for (var f = 1; f <= 6; f++) {
            var b = amt(String(f)), hits = d.filter(function (x) { return x === f }).length
            if (b > 0 && hits > 0) { cash += b * (hits + 1); win.push(String(f)) }
        }
        var sum = d[0] + d[1] + d[2]
        if (!triple) {
            if (amt("big") > 0 && sum >= 11) { cash += amt("big") * 2; win.push("big") }
            if (amt("small") > 0 && sum <= 10) { cash += amt("small") * 2; win.push("small") }
        }
        var staking = staked
        dice = d; counts = c; rolls++
        lastBets = JSON.parse(JSON.stringify(bets)); lastWinners = win
        bets = ({}); stack = []
        if (cash > 0) bank.add(cash)
        if (cash - staking > bestWin) bestWin = cash - staking
        msg = (cash > staking ? "Won " + (cash - staking) + " chips" : (cash === staking ? "Break even" : "Lost " + (staking - cash) + " chips")) +
              (triple ? " · triple " + d[0] + " — big and small lose" : "")
        sys.writeData("chuckaluck", JSON.stringify({ counts: c, rolls: rolls, bestWin: bestWin }))
    }

    Component.onDestruction: if (staked > 0) bank.add(staked)
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("chuckaluck") || "{}"); if (o.counts) counts = o.counts; rolls = o.rolls || 0; bestWin = o.bestWin || 0 } catch (e) {}
    }

    AppHeader { id: hd; title: root.t("Chuck-a-Luck"); note: root.t("%1 CHIPS", bank.chips) }

    // Three dice
    Row {
        x: 79; y: 140; spacing: 30
        Repeater { model: 3; Die { width: 150; height: 150; v: cl.dice[index] } }
    }
    Caps { x: 0; y: 310; width: 858; horizontalAlignment: Text.AlignHCenter; color: "#666"
           text: cl.rolls === 0 ? root.t("NO ROLL YET") : root.t("TOTAL %1   ·   ROLL %2", cl.total, cl.rolls) }
    Text { x: 30; y: 352; width: 798; height: 80; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; verticalAlignment: Text.AlignVCenter
           text: root.t(cl.msg); font.family: root.serif; font.pixelSize: root.fs(34); font.weight: Font.DemiBold
           color: cl.msg.indexOf("Won") === 0 ? root.green : (cl.msg.indexOf("Lost") === 0 ? root.accent : "black") }

    // Number bets: 3 x 2 grid of faces, each with a chip count
    Repeater {
        model: 6
        Rectangle {
            readonly property int face: index + 1
            readonly property bool won: cl.lastWinners.indexOf(String(face)) >= 0
            x: (index % 3) * 289; y: 456 + Math.floor(index / 3) * 230; width: 280; height: 218; radius: 18
            border.width: won ? 7 : 3; border.color: "black"; color: won ? "#d6eedc" : "white"
            Die { anchors.horizontalCenter: parent.horizontalCenter; y: 18; width: 110; height: 110; v: face }
            Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 14
                   font.family: root.sans; font.pixelSize: root.fs(30); font.weight: Font.Bold; color: cl.amt(String(face)) > 0 ? root.blue : "#777"
                   text: cl.amt(String(face)) > 0 ? root.t("$%1 on %2", cl.amt(String(face)), face) : root.t("Tap to bet %1", face) }
            MouseArea { anchors.fill: parent; onClicked: cl.place(String(face)) }
        }
    }

    // Big / small
    Repeater {
        model: [{ k: "small", t: root.t("SMALL 4–10") }, { k: "big", t: root.t("BIG 11–17") }]
        Rectangle {
            readonly property bool won: cl.lastWinners.indexOf(modelData.k) >= 0
            x: index * 432; y: 932; width: 426; height: 150; radius: 18; border.width: won ? 7 : 3; border.color: "black"
            color: won ? "#d6eedc" : "white"
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 24; text: modelData.t; font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.Bold }
            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 84; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Bold; color: root.blue
                   text: cl.amt(modelData.k) > 0 ? root.t("$%1 · pays 1 to 1", cl.amt(modelData.k)) : root.t("Tap to bet · pays 1 to 1") }
            MouseArea { anchors.fill: parent; onClicked: cl.place(modelData.k) }
        }
    }

    // Chip selector
    Row {
        x: 0; y: 1110; spacing: 14
        Caps { width: 100; anchors.verticalCenter: parent.verticalCenter; text: root.t("CHIP") }
        Repeater {
            model: cl.chips
            Btn { width: 150; height: 96; size: 34; label: modelData; filled: cl.chip === modelData; dim: bank.chips < modelData; onClicked: cl.chip = modelData }
        }
    }
    Row {
        x: 0; y: 1236; spacing: 6
        Btn { width: 286; height: 120; size: 40; filled: true; label: root.t("Roll"); dim: cl.staked === 0; onClicked: cl.roll() }
        Btn { width: 196; height: 120; size: 30; label: root.t("Undo"); dim: cl.stack.length === 0; onClicked: cl.undo() }
        Btn { width: 170; height: 120; size: 30; label: root.t("Clear"); dim: cl.staked === 0; onClicked: cl.clearBets() }
        Btn { width: 188; height: 120; size: 30; label: root.t("Repeat"); onClicked: cl.repeat() }
    }
    Btn { visible: bank.chips < 5; x: 0; y: 1370; width: 858; height: 96; size: 30; label: root.t("Out of chips · refill 1000"); onClicked: bank.add(1000 - bank.chips) }
    Caps { x: 0; y: 1490; width: 858; color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 1.5; wrapMode: Text.WordWrap
           text: root.t("STAKED %1   ·   BEST WIN +%2   ·   FACE HITS %3", cl.staked, cl.bestWin, cl.counts.slice(1).join(" ")) }
}

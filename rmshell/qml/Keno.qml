import QtQuick
import "KenoLib.js" as KL
Item {
    id: kn
    Bank { id: bank }
    property var picks: []             // chosen numbers, sorted, up to 10
    property var drawn: []             // last draw, 20 numbers
    property int bet: 25
    property int lastWin: 0            // winnings from the last draw (0 when it lost)
    property int lastHits: 0
    property int draws: 0
    property int bestWin: 0
    property string msg: root.t("Pick up to 10 numbers, then draw")
    readonly property var chips: [5, 25, 100, 500]
    readonly property int spot: picks.length
    readonly property var table: KL.rows(spot)
    readonly property int half: Math.ceil(table.length / 2)

    function save() { sys.writeData("keno", JSON.stringify({ draws: draws, bestWin: bestWin })) }
    function toggle(n) {
        var p = picks.slice(), i = p.indexOf(n)
        if (i >= 0) p.splice(i, 1)
        else if (p.length < 10) p.push(n)
        else { msg = root.t("You can pick at most 10 numbers"); return }
        p.sort(function (a, b) { return a - b })
        picks = p; drawn = []; lastWin = 0; lastHits = 0
        msg = p.length ? root.t("%1 picked. Draw when ready", p.length) : root.t("Pick up to 10 numbers, then draw")
    }
    function quick() { picks = KL.quickPick(5); drawn = []; lastWin = 0; lastHits = 0; msg = root.t("Quick pick: 5 numbers") }
    function clearPicks() { picks = []; drawn = []; lastWin = 0; lastHits = 0; msg = root.t("Pick up to 10 numbers, then draw") }
    function play() {
        if (spot === 0) { msg = root.t("Pick at least one number"); return }
        if (bank.chips < bet) { msg = root.t("Not enough chips for that bet"); return }
        bank.add(-bet)
        var d = KL.draw(), h = KL.hitList(picks, d).length, m = KL.pay(spot, h), ret = bet * m
        if (ret > 0) bank.add(ret)
        drawn = d; lastHits = h; lastWin = ret - bet
        draws++
        if (ret - bet > bestWin) bestWin = ret - bet
        msg = h === 0 ? root.t("No hits. Better luck next time") : (ret > bet ? root.t("Hit %1 of %2 · won %3", h, spot, ret - bet) : (ret === bet ? root.t("Hit %1 of %2 · your stake back", h, spot) : root.t("Hit %1 of %2 · paid %3 back", h, spot, ret)))
        save()
    }

    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("keno") || "{}"); draws = o.draws || 0; bestWin = o.bestWin || 0 } catch (e) {}
    }

    AppHeader { id: hd; title: root.t("Keno"); note: root.t("%1 CHIPS", bank.chips) }

    Text { x: 30; y: 132; width: 798; height: 70; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap
           text: kn.msg; font.family: root.serif; font.pixelSize: root.fs(38); font.weight: Font.DemiBold
           color: kn.lastWin > 0 ? root.green : (kn.drawn.length && kn.lastWin <= 0 ? root.accent : "black") }

    // The 80 numbers
    Repeater {
        model: 80
        Rectangle {
            readonly property int n: index + 1
            readonly property bool picked: kn.picks.indexOf(n) >= 0
            readonly property bool drew: kn.drawn.indexOf(n) >= 0
            readonly property bool hit: picked && drew
            x: 4 + (index % 10) * 85; y: 212 + Math.floor(index / 10) * 80; width: 81; height: 76; radius: 8
            border.width: picked ? 4 : 2; border.color: hit ? root.accent : "black"
            color: hit ? "#f7d0d2" : (drew ? "black" : (picked ? "#cfe0f7" : "white"))
            Text { anchors.centerIn: parent; text: parent.n; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: parent.picked ? Font.Bold : Font.Normal
                   color: parent.hit ? root.accent : (parent.drew ? "white" : "black") }
            MouseArea { anchors.fill: parent; onClicked: kn.toggle(parent.n) }
        }
    }
    Caps { x: 4; y: 858; width: 850; color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 2
           text: root.t("BLUE = YOUR PICKS   ·   BLACK = DRAWN   ·   RED = HIT") }

    // Pay table for the current spot
    Rectangle {
        x: 4; y: 896; width: 850; height: 270; radius: 16; border.width: 2; border.color: "black"; color: "white"
        Caps { x: 24; y: 18; text: kn.spot > 0 ? root.t("PAY TABLE · %1 SPOT", kn.spot) : root.t("PAY TABLE · PICK NUMBERS TO SEE IT"); color: root.blue }
        Column {
            x: 24; y: 58; spacing: 2
            Repeater {
                model: kn.table.slice(0, kn.half)
                Item { width: 380; height: 40
                       readonly property bool mine: kn.drawn.length > 0 && modelData.k === kn.lastHits
                       Rectangle { anchors.fill: parent; color: mine ? "#fbe8bf" : "transparent" }
                       Text { x: 12; anchors.verticalCenter: parent.verticalCenter; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold
                              text: modelData.k === 1 ? root.t("1 hit") : root.t("%1 hits", modelData.k) }
                       Text { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Bold
                              text: "×" + modelData.m } } }
        }
        Column {
            x: 440; y: 58; spacing: 2
            Repeater {
                model: kn.table.slice(kn.half)
                Item { width: 380; height: 40
                       readonly property bool mine: kn.drawn.length > 0 && modelData.k === kn.lastHits
                       Rectangle { anchors.fill: parent; color: mine ? "#fbe8bf" : "transparent" }
                       Text { x: 12; anchors.verticalCenter: parent.verticalCenter; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold
                              text: root.t("%1 hits", modelData.k) }
                       Text { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Bold
                              text: "×" + modelData.m } } }
        }
        Caps { x: 24; y: 206; width: 800; color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 1.5; wrapMode: Text.WordWrap
               text: root.t("×N IS THE TOTAL RETURN PER CHIP, STAKE INCLUDED. NO ENTRY = NOTHING PAID.") }
    }

    // Actions
    Row {
        x: 4; y: 1190; spacing: 10
        Btn { width: 330; height: 110; size: 38; filled: true; label: root.t("Draw · %1", kn.bet); dim: kn.spot === 0 || bank.chips < kn.bet; onClicked: kn.play() }
        Btn { width: 260; height: 110; size: 34; label: root.t("Quick pick"); onClicked: kn.quick() }
        Btn { width: 240; height: 110; size: 34; label: root.t("Clear"); dim: kn.spot === 0; onClicked: kn.clearPicks() }
    }
    Row {
        x: 4; y: 1326; spacing: 14
        Caps { width: 110; anchors.verticalCenter: parent.verticalCenter; text: root.t("BET") }
        Repeater {
            model: kn.chips
            Btn { width: 170; height: 96; size: 34; label: modelData; filled: kn.bet === modelData; dim: bank.chips < modelData; onClicked: kn.bet = modelData }
        }
    }
    Btn { visible: bank.chips < 5; x: 4; y: 1440; width: 850; height: 96; size: 30; label: root.t("Out of chips · refill 1000"); onClicked: bank.add(1000 - bank.chips) }
    Caps { x: 4; y: 1560; width: 850; color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 2
           text: root.t("DRAWS %1   ·   BEST WIN +%2   ·   20 OF 80 DRAWN, 10 SPOTS MAX", kn.draws, kn.bestWin) }
}

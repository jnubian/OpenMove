import QtQuick
import "CrapsLib.js" as CL
Item {
    id: cr
    Bank { id: bank }
    property int d1: 0
    property int d2: 0
    property int point: 0              // 0 = come-out roll
    property int line: 0               // chips on the line bet
    property bool dont: false          // side of the line bet
    property int odds: 0               // chips of odds behind the line bet
    property int chip: 25
    property int wins: 0
    property int losses: 0
    property int rolls: 0
    property string msg: root.t("Place a line bet, then roll")
    property string lastEv: ""         // outcome of the last roll, for the message colour; cleared when the message changes
    onMsgChanged: lastEv = ""
    readonly property var chips: [10, 25, 50, 100]
    readonly property int total: d1 + d2

    function save() { sys.writeData("craps", JSON.stringify({ wins: wins, losses: losses, rolls: rolls })) }
    function placeLine(side) {
        if (point !== 0) { msg = root.t("The point is on: the line bet is locked"); return }
        if (line > 0 && side !== dont) { msg = dont ? root.t("Your line bet is on the don't pass side") : root.t("Your line bet is on the pass side"); return }
        if (bank.chips < chip) { msg = root.t("Not enough chips"); return }
        bank.add(-chip); line += chip; dont = side; msg = side ? root.t("Don't pass bet: %1", line) : root.t("Pass line bet: %1", line)
    }
    function addOdds() {
        if (point === 0 || line === 0) { msg = root.t("Odds can be added once a point is set"); return }
        var room = line * 3 - odds
        if (room <= 0) { msg = root.t("Odds are capped at 3 times the line bet"); return }
        var amt = Math.min(room, chip)
        if (bank.chips < amt) { msg = root.t("Not enough chips for odds"); return }
        bank.add(-amt); odds += amt; msg = root.t("Odds %1 added", odds)
    }
    function roll() {
        if (line === 0) { msg = root.t("Place a line bet first"); return }
        d1 = 1 + Math.floor(Math.random() * 6); d2 = 1 + Math.floor(Math.random() * 6)
        rolls++
        var r = CL.step(point, dont, d1 + d2)
        msg = root.t(r.msg); lastEv = r.ev
        if (r.ev === "point") { point = r.point; save(); return }
        if (r.ev === "continue") { save(); return }
        var cash = CL.settleCash(r.ev, dont, point, line, odds)
        if (cash > 0) bank.add(cash)
        if (r.ev === "win") wins++
        else if (r.ev === "lose") losses++
        line = 0; odds = 0; point = 0
        save()
    }

    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("craps") || "{}"); wins = o.wins || 0; losses = o.losses || 0; rolls = o.rolls || 0 } catch (e) {}
    }

    AppHeader { id: hd; title: root.t("Craps"); note: root.t("%1 CHIPS", bank.chips) }

    Text { x: 40; y: 140; width: 778; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; text: cr.msg
           font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.DemiBold; height: 110
           color: cr.lastEv === "win" ? root.green : (cr.lastEv === "lose" ? root.accent : "black") }

    // Dice
    Die { x: 259; y: 268; width: 150; height: 150; v: cr.d1 }
    Die { x: 449; y: 268; width: 150; height: 150; v: cr.d2 }

    // Point puck: black side = ON (point set), white side = OFF
    Rectangle {
        id: puck; x: 40; y: 460; width: 170; height: 170; radius: 85; border.width: 4; border.color: "black"
        color: cr.point > 0 ? "black" : "white"
        Caps { anchors.horizontalCenter: parent.horizontalCenter; y: 40; text: root.t("POINT"); color: cr.point > 0 ? "#bbb" : "#777" }
        Text { anchors.horizontalCenter: parent.horizontalCenter; y: 74; text: cr.point > 0 ? cr.point : root.t("OFF"); font.family: root.serif; font.pixelSize: root.fs(58); font.weight: Font.DemiBold
               color: cr.point > 0 ? "white" : "black" }
    }
    Rectangle {
        x: 240; y: 460; width: 578; height: 170; radius: 18; border.width: 3; border.color: "black"; color: "white"
        Caps { x: 30; y: 24; text: root.t("BETS"); color: root.blue }
        Text { x: 30; y: 60; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
               text: cr.line > 0 ? (cr.dont ? root.t("Don't pass  %1", cr.line) : root.t("Pass line  %1", cr.line)) : root.t("No line bet") }
        Text { x: 30; y: 112; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               text: cr.odds > 0 ? root.t("Odds  %1   (true odds, up to 3x)", cr.odds) : (cr.point > 0 ? root.t("Odds available (up to 3x line)") : root.t("Odds open after a point is set")) }
    }

    // Rolls summary
    Caps { x: 40; y: 660; width: 778; color: "#666"; font.pixelSize: root.fs(18)
           text: cr.d1 > 0 ? root.t("LAST ROLL %1 + %2 = %3", cr.d1, cr.d2, cr.total) : root.t("NO ROLL YET") }

    // Rules of the table panel
    Rectangle {
        x: 40; y: 720; width: 778; height: 230; radius: 18; color: "#e6f1e9"; border.width: 2; border.color: "#0f5c2a"
        Text { x: 28; y: 22; width: 722; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(30); color: "#123"
               text: cr.point === 0 ? root.t("Come out: 7 or 11 wins for pass, 2, 3 or 12 loses. Any other number sets the point.") :
                     root.t("Point %1: roll it again to win pass; roll a 7 first to lose. Don't pass is the reverse.", cr.point) }
        Text { x: 28; y: 110; width: 722; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24); color: "#333"
               text: root.t("Pass and don't pass pay 1 to 1. Odds pay true odds: 4 or 10 at 2 to 1, 5 or 9 at 3 to 2, 6 or 8 at 6 to 5. Odds have no house edge.") }
    }

    // Chip selector
    Row {
        x: 40; y: 952; spacing: 16
        Caps { width: 120; anchors.verticalCenter: parent.verticalCenter; text: root.t("CHIP") }
        Repeater {
            model: cr.chips
            Btn { width: 152; height: 96; size: 34; label: modelData; filled: cr.chip === modelData; dim: bank.chips < modelData; onClicked: cr.chip = modelData }
        }
    }

    // Actions
    Row {
        x: 40; y: 1080; spacing: 14
        Btn { width: 184; height: 120; size: 30; label: root.t("Pass %1", cr.chip); dim: cr.point > 0 || (cr.line > 0 && cr.dont); onClicked: cr.placeLine(false) }
        Btn { width: 184; height: 120; size: 30; label: root.t("Don't %1", cr.chip); dim: cr.point > 0 || (cr.line > 0 && !cr.dont); onClicked: cr.placeLine(true) }
        Btn { width: 184; height: 120; size: 30; label: root.t("Odds %1", cr.chip); dim: cr.point === 0 || cr.line === 0; onClicked: cr.addOdds() }
        Btn { width: 184; height: 120; size: 40; filled: true; label: root.t("Roll"); dim: cr.line === 0; onClicked: cr.roll() }
    }
    Row {
        x: 40; y: 1230; spacing: 18
        Btn { visible: bank.chips < 10; width: 778; height: 96; size: 30; label: root.t("Out of chips · refill 1000"); onClicked: bank.add(1000 - bank.chips) }
    }
    Caps { x: 40; y: 1360; width: 778; color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 1.5; wrapMode: Text.WordWrap
           text: root.t("WON %1   ·   LOST %2   ·   ROLLS %3   ·   HOUSE EDGE ON LINE 1.4%", cr.wins, cr.losses, cr.rolls) }
}

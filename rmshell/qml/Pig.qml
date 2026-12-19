import QtQuick
import "PigLib.js" as PG
import "HintsDice.js" as HD
Item {
    id: pg
    property int mode: 1               // 1 = one die, 2 = two dice
    property int me: 0
    property int bot: 0
    property int turn: 0               // running total of the current turn
    property int owner: 0              // 0 = you, 1 = bot
    property var vals: []              // last roll
    property int turns: 0              // turns taken this game (both players)
    property bool over: false
    property string msg: "Roll to build your turn total"
    property int wins: 0
    property int losses: 0
    property int fastest: 0            // fewest turns (both players) to win a game
    readonly property int goal: 100
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property string hintAct: ""                // "roll" | "hold": the button the hint points at
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintAct = ""; hintText = ""; hintT.stop() }
    function showHint() {
        if (hintText !== "") { hintT.restart(); return }
        if (over || owner !== 0) { hintText = over ? root.t("No hint: the game is over.") : root.t("No hint: wait for your turn."); hintT.restart(); return }
        var r = HD.pig(turn, me, bot, mode, goal)
        hintAct = r.act; hintText = r.reason; hints++; hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: pg.clearHint() }
    Timer { interval: 500; running: root.page.indexOf("#hint") > 0; onTriggered: { if (pg.turn === 0 && pg.owner === 0) pg.roll(); pg.showHint() } }

    // msg stays English (its words pick the colour below) and is shown through root.t:
    // t: "Roll to build your turn total"
    // t: "Rook's turn"
    // t: "Your turn"
    // t: "You reached 100. You win!"
    // t: "You reached 100. You win! (1 hint used)"
    // t: "You reached 100. You win! (%1 hints used)"
    // t: "Rook reached 100 first"
    // t: "Rolled %1. Turn total %2"
    // t: "Rolled %1. Turn lost"
    // t: "Pig out! Your whole score is lost"
    // t: "You bank %1"
    // t: "Rook banks %1 (%2)"
    // t: "Rook rolled %1, turn total %2"
    // t: "Rook rolled %1 and loses the turn"
    // t: "Rook rolled a pig out and loses everything"
    // t: "Finish the game to change dice"
    // hint reasons from HintsDice.pig (a shared library):
    // t: "Hold: banking %1 takes you to %2 and wins the game."
    // t: "Roll: your turn total is 0, so there is nothing to lose yet."
    // t: "Hold at %1: a roll could lose all %1 to gain about %2 on average."
    // t: "Hold at %1: a roll could lose all %1 to gain about %2 on average. Rook is close to 100, so take a little more risk."
    // t: "Roll: %1 is under %2, where the average gain of a roll is still bigger than the chance of losing the total."
    // t: "Roll: %1 is under %2, where the average gain of a roll is still bigger than the chance of losing the total. Rook is close to 100, so take a little more risk."
    function save() { sys.writeData("pig", JSON.stringify({ wins: wins, losses: losses, fastest: fastest, mode: mode })) }
    function endTurn() {
        clearHint()
        turns++; owner = 1 - owner; turn = 0
        if (owner === 1) { msg = "Rook's turn"; bt.restart() }
        else msg = "Your turn"
    }
    function checkWin() {
        if (me >= goal) { over = true; wins++; if (fastest === 0 || turns < fastest) fastest = turns; msg = "You reached 100. You win!" + (hints > 0 ? " (" + hints + (hints === 1 ? " hint" : " hints") + " used)" : ""); save(); return true }
        if (bot >= goal) { over = true; losses++; msg = "Rook reached 100 first"; save(); return true }
        return false
    }
    function roll() {
        if (owner !== 0 || over) return
        clearHint()
        vals = PG.rollDice(mode)
        var j = PG.judge(vals), shown = vals.join(" + ")
        if (j.kind === "add") { turn += j.add; msg = "Rolled " + shown + ". Turn total " + turn }
        else if (j.kind === "turn") { msg = "Rolled " + shown + ". Turn lost"; endTurn() }
        else { me = 0; msg = "Pig out! Your whole score is lost"; endTurn() }
    }
    function hold() {
        if (owner !== 0 || over || turn === 0) return
        clearHint()
        me += turn; msg = "You bank " + turn
        if (!checkWin()) endTurn()
    }
    function botStep() {
        if (owner !== 1 || over) return
        vals = PG.rollDice(mode)
        var j = PG.judge(vals), shown = vals.join(" + ")
        if (j.kind === "add") {
            turn += j.add
            if (PG.botHold(turn, bot, me, mode)) {
                bot += turn; msg = "Rook banks " + turn + " (" + shown + ")"
                if (!checkWin()) endTurn()
            } else { msg = "Rook rolled " + shown + ", turn total " + turn; bt.restart() }
        } else if (j.kind === "turn") { msg = "Rook rolled " + shown + " and loses the turn"; endTurn() }
        else { bot = 0; msg = "Rook rolled a pig out and loses everything"; endTurn() }
    }
    function newGame() { hints = 0; clearHint(); me = 0; bot = 0; turn = 0; owner = 0; vals = []; turns = 0; over = false; msg = "Roll to build your turn total" }
    function setMode(m) { if (me || bot || turn || turns) { msg = "Finish the game to change dice"; return } mode = m; save() }

    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("pig") || "{}"); wins = o.wins || 0; losses = o.losses || 0; fastest = o.fastest || 0; mode = o.mode || 1 } catch (e) {}
    }
    Timer { id: bt; interval: 1000; repeat: false; onTriggered: pg.botStep() }

    AppHeader { id: hd; title: root.t("Pig"); note: pg.fastest ? root.t("%1 WON · %2 LOST · BEST %3 TURNS", pg.wins, pg.losses, pg.fastest) : root.t("%1 WON · %2 LOST", pg.wins, pg.losses) }

    // Scoreboard
    Rectangle {
        x: 40; y: 144; width: 379; height: 200; radius: 18; border.width: 4; border.color: "black"
        color: !pg.over && pg.owner === 0 ? "#cfe0f7" : "white"
        Caps { x: 28; y: 22; text: root.t("YOU"); color: root.blue }
        Text { x: 28; y: 52; text: pg.me; font.family: root.serif; font.pixelSize: root.fs(120); font.weight: Font.DemiBold }
    }
    Rectangle {
        x: 439; y: 144; width: 379; height: 200; radius: 18; border.width: 4; border.color: "black"
        color: !pg.over && pg.owner === 1 ? "#f7d0d2" : "white"
        Caps { x: 28; y: 22; text: root.t("ROOK"); color: root.accent }
        Text { x: 28; y: 52; text: pg.bot; font.family: root.serif; font.pixelSize: root.fs(120); font.weight: Font.DemiBold }
    }
    // Progress to 100
    Rectangle { x: 40; y: 370; width: 778; height: 22; border.width: 2; border.color: "black"; color: "white"
        Rectangle { x: 0; y: 0; height: parent.height; width: parent.width * Math.min(1, pg.me / pg.goal); color: root.blue } }
    Rectangle { x: 40; y: 402; width: 778; height: 22; border.width: 2; border.color: "black"; color: "white"
        Rectangle { x: 0; y: 0; height: parent.height; width: parent.width * Math.min(1, pg.bot / pg.goal); color: root.accent } }
    Caps { x: 40; y: 432; width: 778; color: "#777"; font.pixelSize: root.fs(18); text: pg.mode === 1 ? root.t("FIRST TO 100 · ONE DIE · TURN %1", pg.turns + 1) : root.t("FIRST TO 100 · TWO DICE, PIG OUT ON DOUBLE ONES · TURN %1", pg.turns + 1) }

    // Turn total
    Rectangle {
        x: 40; y: 480; width: 778; height: 150; radius: 18; border.width: 3; border.color: "black"; color: "white"
        Caps { x: 30; y: 26; text: root.t("TURN TOTAL") }
        Text { anchors.right: parent.right; anchors.rightMargin: 30; y: 32; text: pg.turn; font.family: root.serif; font.pixelSize: root.fs(96); font.weight: Font.DemiBold }
    }

    // Dice
    Die { x: pg.mode === 1 ? 354 : 259; y: 660; width: 150; height: 150; v: pg.vals.length > 0 ? pg.vals[0] : 0 }
    Die { visible: pg.mode === 2; x: 449; y: 660; width: 150; height: 150; v: pg.vals.length > 1 ? pg.vals[1] : 0 }

    Text { x: 40; y: 840; width: 778; height: 110; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
           text: root.t(pg.hintText !== "" ? pg.hintText : pg.msg); font.family: root.serif; font.pixelSize: root.fs(pg.hintText !== "" ? 32 : 38)
           color: pg.hintText !== "" ? root.accent : pg.msg.indexOf("win") >= 0 || pg.msg.indexOf("bank") >= 0 ? root.green : (pg.msg.indexOf("lost") >= 0 || pg.msg.indexOf("lose") >= 0 || pg.msg.indexOf("Pig") >= 0 || pg.msg.indexOf("out") >= 0 ? root.accent : "black") }

    // Mode
    Row {
        x: 40; y: 972; spacing: 18
        Btn { width: pg.hintsOn ? 247 : 380; height: 96; size: 30; label: root.t("One die"); filled: pg.mode === 1; onClicked: pg.setMode(1) }
        Btn { width: pg.hintsOn ? 247 : 380; height: 96; size: 30; label: root.t("Two dice"); filled: pg.mode === 2; onClicked: pg.setMode(2) }
        Btn { visible: pg.hintsOn; width: 247; height: 96; size: 30; label: root.t("Hint"); dim: pg.over || pg.owner !== 0; onClicked: pg.showHint() }
    }

    // Actions
    Row {
        x: 40; y: 1096; spacing: 18; visible: !pg.over && pg.owner === 0
        Btn { width: 380; height: 150; size: 44; filled: true; label: root.t("Roll"); onClicked: pg.roll()
              Rectangle { visible: pg.hintAct === "roll"; anchors.fill: parent; anchors.margins: -8; radius: 22; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { width: 380; height: 150; size: 44; label: root.t("Hold %1", pg.turn); dim: pg.turn === 0; onClicked: pg.hold()
              Rectangle { visible: pg.hintAct === "hold"; anchors.fill: parent; anchors.margins: -8; radius: 22; color: "transparent"; border.width: 6; border.color: root.accent } }
    }
    Caps { x: 40; y: 1130; width: 778; horizontalAlignment: Text.AlignHCenter; visible: !pg.over && pg.owner === 1; color: "#777"; text: root.t("ROOK IS ROLLING...") }
    Btn { visible: pg.over; x: 40; y: 1096; width: 778; height: 150; size: 44; filled: true; label: root.t("New game"); onClicked: pg.newGame() }

    Caps { x: 40; y: 1320; width: 778; color: "#777"; font.pixelSize: root.fs(18)
           text: pg.mode === 1 ? root.t("A 1 ENDS YOUR TURN AND LOSES THE TURN TOTAL") : root.t("ONE 1 ENDS THE TURN · DOUBLE 1s LOSE YOUR WHOLE SCORE") }
}

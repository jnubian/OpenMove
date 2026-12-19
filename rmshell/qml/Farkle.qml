import QtQuick
import "HintsDice.js" as HD
Item {
    id: fk
    property var dice: [1, 2, 3, 4, 5, 6]
    property var live: [true, true, true, true, true, true]   // still rollable this turn
    property var held: [false, false, false, false, false, false]
    property var scores: [0, 0]
    property int turnPts: 0
    property int who: 0                       // 0 you, 1 tablet
    property bool rolled: false
    property string msg: "Roll the dice · first to 10,000"   // English: shown through root.t, also tested with indexOf
    // t: "Roll the dice · first to 10,000"  // t: "Roll the dice"  // t: "Set aside scoring dice first"  // t: "Hot dice! All six again"
    // t: "You farkled! Lost %1"  // t: "Tablet farkled! Lost %1"  // t: "Tablet farkled! Lost %1 · your turn"  // t: "You bank %1"
    // t: "Tablet banks %1"  // t: "Tablet banks %1 · your turn"  // t: "Tablet keeps %1"  // t: "Tablet wins"  // t: "You win!"
    // hint reasons from HintsDice.js farkle():
    // t: "Keep %1 (%2) and bank %3: that takes you to %4."  // t: "Keep all six (%1): hot dice. Roll all six again, only %2% of those rolls farkle."
    // t: "Keep %1 (%2) and bank %3. With %4 die left, %5% of rolls farkle, and that would cost you %6."
    // t: "Keep %1 (%2) and bank %3. With %4 dice left, %5% of rolls farkle, and that would cost you %6."
    // t: "Keep %1 (%2) and roll the other %3. Only %4% of those rolls farkle, and you have just %5 to lose."
    readonly property int goal: 10000
    property int over: -1
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    property var hintIdx: []                  // positions of the dice the hint says to keep
    property bool hintBank: false             // the hint says bank after keeping them
    property string hintText: ""
    property int hints: 0
    function clearHint() { hintIdx = []; hintBank = false; hintText = ""; hintT.stop() }
    function showHint() {
        if (hintText !== "") { hintT.restart(); return }
        if (over >= 0 || who !== 0 || !rolled) { hintText = over >= 0 ? root.t("No hint: the game is over.") : who !== 0 ? root.t("No hint: wait for your turn.") : root.t("No hint: roll the dice first."); hintT.restart(); return }
        var L = liveIdx()
        var r = HD.farkle({ vals: L.map(function(i) { return dice[i] }), idx: L, turnPts: turnPts, score: scores[0], goal: goal })
        if (!r) { hintText = root.t("No hint: nothing in this roll scores."); hintT.restart(); return }
        hintIdx = r.idx; hintBank = r.bank; hintText = root.t(r.reason); hints++; hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: fk.clearHint() }
    Timer { interval: 500; running: root.page.indexOf("#hint") > 0; onTriggered: { if (!fk.rolled && fk.who === 0) fk.roll(); fk.showHint() } }
    function score(vals) {                    // points for a set where every die must count, else 0
        if (!vals.length) return 0
        var c = [0, 0, 0, 0, 0, 0, 0]; vals.forEach(function(v) { c[v]++ })
        if (vals.length === 6) { if ([1, 2, 3, 4, 5, 6].every(function(v) { return c[v] === 1 })) return 1500
                                 if (c.filter(function(x) { return x === 2 }).length === 3) return 750 }
        var pts = 0
        for (var v = 1; v <= 6; v++) {
            var k = c[v]
            if (k >= 3) { pts += (v === 1 ? 1000 : v * 100) * Math.pow(2, k - 3); k = 0 }
            if (v === 1) pts += k * 100; else if (v === 5) pts += k * 50; else if (k) return 0
        }
        return pts
    }
    function bestPick(vals) {                 // best scoring subset (indices) of the rolled dice
        var best = { pts: 0, idx: [] }, n = vals.length
        for (var m = 1; m < (1 << n); m++) { var sub = [], idx = []
            for (var i = 0; i < n; i++) if (m & (1 << i)) { sub.push(vals[i]); idx.push(i) }
            var p = score(sub); if (p > best.pts || (p === best.pts && p > 0 && idx.length < best.idx.length)) best = { pts: p, idx: idx } }
        return best
    }
    function liveIdx() { var o = []; for (var i = 0; i < 6; i++) if (live[i]) o.push(i); return o }
    function heldVals() { var o = []; for (var i = 0; i < 6; i++) if (held[i]) o.push(dice[i]); return o }
    readonly property int heldPts: score(heldVals())
    function roll() {
        if (over >= 0) return
        clearHint()
        if (rolled) { if (!heldPts) { msg = "Set aside scoring dice first"; return } lock() }
        var d = dice.slice(), L = liveIdx(); if (!L.length) { live = [true, true, true, true, true, true]; L = [0, 1, 2, 3, 4, 5]; msg = "Hot dice! All six again" }
        L.forEach(function(i) { d[i] = 1 + Math.floor(Math.random() * 6) }); dice = d; held = [false, false, false, false, false, false]; rolled = true
        var b = bestPick(L.map(function(i) { return d[i] }))
        if (!b.pts) { msg = (who ? "Tablet" : "You") + " farkled! Lost " + turnPts; turnPts = 0; rolled = false; passT.start() }
        else if (who === 0 && msg.indexOf("Hot") < 0) msg = ""
    }
    function lock() { turnPts += heldPts; var l = live.slice(); for (var i = 0; i < 6; i++) if (held[i]) l[i] = false; live = l; held = [false, false, false, false, false, false]; rolled = false }
    function bank() {
        clearHint()
        if (rolled) { if (!heldPts) return; lock() }
        var s = scores.slice(); s[who] += turnPts; scores = s; msg = (who ? "Tablet banks " : "You bank ") + turnPts; turnPts = 0
        if (s[who] >= goal) { over = who; msg = who ? "Tablet wins" : "You win!"; return }
        passT.start()
    }
    Timer { id: passT; interval: 1400; onTriggered: { fk.who = 1 - fk.who; fk.live = [true, true, true, true, true, true]; fk.held = [false, false, false, false, false, false]; fk.rolled = false; fk.turnPts = 0
                                                      if (fk.who === 1) botT.start(); else fk.msg = fk.msg + " · your turn" } }
    Timer { id: botT; interval: 900; onTriggered: {
        if (fk.who !== 1 || fk.over >= 0 || passT.running) return
        if (!fk.rolled) { fk.roll(); if (fk.rolled) botT.start(); return }
        var L = fk.liveIdx(), b = fk.bestPick(L.map(function(i) { return fk.dice[i] })), h = [false, false, false, false, false, false]
        b.idx.forEach(function(k) { h[L[k]] = true }); fk.held = h
        var after = fk.turnPts + b.pts, leftDice = L.length - b.idx.length
        var stop = (fk.scores[1] + after >= fk.goal) || (leftDice > 0 && leftDice <= 2 && after >= 300) || after >= (fk.scores[0] - fk.scores[1] > 2000 ? 1000 : 550)
        fk.msg = "Tablet keeps " + b.pts
        if (stop && leftDice !== 0) fk.bank(); else { fk.roll(); if (fk.rolled) botT.start() } } }
    AppHeader { id: hd; title: root.t("Farkle"); note: root.t("TO 10,000") + (fk.over === 0 && fk.hints > 0 ? " · " + (fk.hints === 1 ? root.t("1 HINT") : root.t("%1 HINTS", fk.hints)) : "") }
    Row { id: sc; anchors.top: hd.bottom; anchors.topMargin: 10
        Repeater { model: [[root.t("YOU"), root.blue], [root.t("TABLET"), root.accent]]
            Column { width: 429
                Caps { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0] + (fk.who === index && fk.over < 0 ? " ●" : ""); color: modelData[1] }
                Serif { anchors.horizontalCenter: parent.horizontalCenter; text: fk.scores[index].toLocaleString(Qt.locale("en_US"), "f", 0); font.pixelSize: root.fs(80); font.weight: Font.DemiBold; color: modelData[1] }
                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 360; height: 14; radius: 7; color: "#eee"
                    Rectangle { width: parent.width * Math.min(1, fk.scores[index] / fk.goal); height: parent.height; radius: 7; color: modelData[1] } } } } }
    Grid { id: dz; anchors.top: sc.bottom; anchors.topMargin: 50; anchors.horizontalCenter: parent.horizontalCenter; columns: 3; spacing: 40
        Repeater { model: 6
            Die { width: 200; height: 200; v: fk.dice[index]; held: fk.held[index]; opacity: !fk.live[index] ? 0.25 : 1
                  Rectangle { visible: fk.hintIdx.indexOf(index) >= 0; anchors.fill: parent; anchors.margins: -10; radius: 34; color: "transparent"; border.width: 6; border.color: "black" }
                  MouseArea { anchors.fill: parent; onClicked: if (fk.who === 0 && fk.rolled && fk.live[index]) { fk.clearHint(); var h = fk.held.slice(); h[index] = !h[index]; fk.held = h } } } } }
    Column { anchors.top: dz.bottom; anchors.topMargin: 40; width: 858; spacing: 10
        Serif { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(56); font.weight: Font.DemiBold
                text: root.t("Turn: %1", fk.turnPts + (fk.rolled ? fk.heldPts : 0)); color: fk.heldPts ? root.green : "black" }
        Serif { anchors.horizontalCenter: parent.horizontalCenter; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: root.fs(fk.hintText !== "" ? 30 : 36)
                color: fk.hintText !== "" ? root.accent : fk.over === 0 ? root.green : fk.msg.indexOf("farkled") >= 0 ? root.accent : "#555"
                text: fk.hintText || (fk.msg ? root.t(fk.msg) : "") || (fk.rolled ? (fk.held.some(function(x) { return x }) && !fk.heldPts ? root.t("Those dice don't all score") : root.t("Tap scoring dice to keep them")) : "") }
        Caps { width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: "#555"; font.pixelSize: root.fs(20); font.letterSpacing: 1.5; lineHeight: 1.3
               text: root.t("1 = 100 · 5 = 50 · THREE OF A KIND = 100× (1s 1000) · EACH EXTRA DIE DOUBLES · STRAIGHT 1500 · THREE PAIRS 750") } }
    Row { anchors.bottom: parent.bottom; spacing: 18
        Btn { width: fk.hintsOn ? 273 : 420; size: fk.hintsOn ? 30 : 32; label: fk.over >= 0 ? root.t("New game") : fk.rolled ? root.t("Keep & roll") : root.t("Roll"); filled: fk.who === 0 && (fk.over >= 0 || !fk.rolled || fk.heldPts > 0); dim: fk.who !== 0 && fk.over < 0
              onClicked: { if (fk.over >= 0) { fk.scores = [0, 0]; fk.over = -1; fk.who = 0; fk.turnPts = 0; fk.hints = 0; fk.rolled = false; fk.live = [true, true, true, true, true, true]; fk.msg = "Roll the dice" } else if (fk.who === 0 && !passT.running) fk.roll() }
              Rectangle { visible: fk.hintIdx.length > 0 && !fk.hintBank; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { width: fk.hintsOn ? 273 : 420; size: fk.hintsOn ? 30 : 32; label: root.t("Bank %1", fk.turnPts + (fk.rolled ? fk.heldPts : 0)); dim: fk.who !== 0 || (fk.turnPts + fk.heldPts) === 0
              onClicked: if (fk.who === 0 && fk.over < 0 && !passT.running && (fk.turnPts + fk.heldPts) > 0 && (!fk.rolled || fk.heldPts)) fk.bank()
              Rectangle { visible: fk.hintIdx.length > 0 && fk.hintBank; anchors.fill: parent; anchors.margins: -7; radius: 20; color: "transparent"; border.width: 6; border.color: root.accent } }
        Btn { visible: fk.hintsOn; width: 273; size: 30; label: root.t("Hint"); dim: fk.who !== 0 || fk.over >= 0 || !fk.rolled; onClicked: fk.showHint() } }
}

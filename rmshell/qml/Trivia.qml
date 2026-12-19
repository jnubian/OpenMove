import QtQuick
import "TriviaLib.js" as T
Item {
    id: tv
    property string screen: "menu"          // menu | loading | play | end
    property string cat: "Mixed"
    property bool online: true
    property var qs: []
    property int qi: 0
    property int picked: -1
    property int score: 0
    property int streak: 0
    property int roundBest: 0
    property int hints: 0                   // 50/50s used this round
    property var struck: []                 // option indices struck out on this question
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    // t: "Offline bank"
    // t: "Online · Open Trivia DB"
    property string source: ""
    property int token: 0
    property var st: ({ rounds: 0, correct: 0, asked: 0, bestRound: 0, bestStreak: 0 })
    readonly property var q: qs.length > qi ? qs[qi] : null
    readonly property bool answered: picked >= 0

    function save() { sys.writeData("trivia", JSON.stringify(st)) }
    function load() { try { var o = JSON.parse(sys.readData("trivia") || "null"); if (o) st = o } catch (e) {} }
    function begin(list, src) {
        qs = list; source = src; qi = 0; picked = -1; score = 0; streak = 0; roundBest = 0; hints = 0; struck = []; screen = "play"
    }
    function start() {
        var my = ++token
        if (!online) { begin(T.offline(cat, 10, Math.random), "Offline bank"); return }
        screen = "loading"
        var x = new XMLHttpRequest(), done = false
        function fallback() { if (my !== token || done) return; done = true; if (screen === "loading") begin(T.offline(cat, 10, Math.random), "Offline bank") }
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || my !== token || done) return
            var list = null
            if (x.status === 200) { try { list = T.fromApi(JSON.parse(x.responseText), Math.random) } catch (e) {} }
            if (list) { done = true; begin(list, "Online · Open Trivia DB") } else fallback()
        }
        var url = "https://opentdb.com/api.php?amount=10&type=multiple" + (T.apiCat[cat] ? "&category=" + T.apiCat[cat] : "")
        x.open("GET", url); x.send()
        timeout.fb = fallback; timeout.restart()
    }
    function pick(i) {
        if (answered || !q || struck.indexOf(i) >= 0) return
        picked = i
        var s = JSON.parse(JSON.stringify(st)); s.asked++
        if (i === q.ans) { score++; streak++; if (streak > roundBest) roundBest = streak; s.correct++; if (streak > s.bestStreak) s.bestStreak = streak }
        else streak = 0
        st = s; save()
    }
    function next() {
        if (qi >= qs.length - 1) {
            var s = JSON.parse(JSON.stringify(st)); s.rounds++; if (score > s.bestRound) s.bestRound = score
            st = s; save(); screen = "end"
        } else { qi++; picked = -1; struck = [] }
    }
    function fifty() {
        if (answered || !q || struck.length) return
        struck = T.fifty(q, Math.random); hints++
    }
    Timer { id: timeout; interval: 7000; property var fb: null; onTriggered: if (fb) fb() }
    Component.onCompleted: { load(); if (startPage.indexOf("#hint") >= 0) { online = false; start(); Qt.callLater(fifty) } }

    AppHeader { id: hd; title: root.t("Trivia"); note: tv.screen === "play" ? root.t("Q %1/%2 · SCORE %3", tv.qi + 1, tv.qs.length, tv.score) : tv.screen === "end" && tv.hints > 0 ? (tv.hints === 1 ? root.t("BEST %1/10 · 1 HINT", tv.st.bestRound) : root.t("BEST %1/10 · %2 HINTS", tv.st.bestRound, tv.hints)) : root.t("BEST %1/10", tv.st.bestRound) }

    // ---- menu ----
    Item { visible: tv.screen === "menu" || tv.screen === "end" || tv.screen === "loading"; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: 1300
        Serif { id: big; visible: tv.screen === "end"; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(72); font.weight: Font.DemiBold
                color: tv.score >= 7 ? root.green : tv.score >= 4 ? "black" : root.accent
                text: tv.score + " / " + tv.qs.length
                Serif { anchors.top: parent.bottom; width: 858; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.fs(36); color: "#555"
                        text: tv.hints > 0 ? (tv.hints === 1 ? root.t("%1 · best streak %2 · 1 50/50", tv.score === tv.qs.length ? root.t("Perfect round!") : tv.score >= 7 ? root.t("Great knowledge") : tv.score >= 4 ? root.t("Not bad") : root.t("Keep learning"), tv.roundBest)
                                                               : root.t("%1 · best streak %2 · %3 50/50s", tv.score === tv.qs.length ? root.t("Perfect round!") : tv.score >= 7 ? root.t("Great knowledge") : tv.score >= 4 ? root.t("Not bad") : root.t("Keep learning"), tv.roundBest, tv.hints))
                                            : root.t("%1 · best streak %2", tv.score === tv.qs.length ? root.t("Perfect round!") : tv.score >= 7 ? root.t("Great knowledge") : tv.score >= 4 ? root.t("Not bad") : root.t("Keep learning"), tv.roundBest) } }
        Column { y: tv.screen === "end" ? 170 : 20; spacing: 14; x: 0
            Caps { text: root.t("CATEGORY"); color: "#777" }
            Flow { width: 858; spacing: 12
                Repeater { model: T.cats
                    Btn { width: 278; height: 90; size: 30; label: root.t(modelData); filled: tv.cat === modelData; onClicked: tv.cat = modelData } } }
            Caps { text: root.t("QUESTIONS FROM"); color: "#777" }
            Row { spacing: 12
                Btn { width: 423; height: 90; size: 28; label: root.t("Online (fresh)"); filled: tv.online; onClicked: tv.online = true }
                Btn { width: 423; height: 90; size: 28; label: root.t("Offline bank (%1)", T.bank.length); filled: !tv.online; onClicked: tv.online = false } }
            Btn { width: 858; height: 110; size: 38; label: tv.screen === "loading" ? root.t("Fetching questions…") : tv.screen === "end" ? root.t("Play another round") : root.t("Start round"); filled: true; onClicked: if (tv.screen !== "loading") tv.start() }
            Item { width: 1; height: 20 }
            Caps { text: root.t("YOUR RECORD"); color: "#777" }
            Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(38); lineHeight: 1.2
                    text: root.t("Rounds played: %1", tv.st.rounds) + "\n" + root.t("Best round: %1 / 10", tv.st.bestRound) + "\n" + root.t("Best streak: %1", tv.st.bestStreak) + "\n" + root.t("Answered correctly: %1 of %2", tv.st.correct, tv.st.asked) }
            Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#777"; text: root.t("Online rounds use the Open Trivia Database; if the tablet is offline the built-in bank is used automatically.") }
        }
    }

    // ---- play ----
    Item { visible: tv.screen === "play"; anchors.top: hd.bottom; anchors.topMargin: 10; width: 858; height: 1300
        Row { id: info; spacing: 24; x: 0
            Caps { text: tv.q ? root.t(tv.q.cat).toUpperCase() : ""; color: root.blue }
            Caps { text: root.t("STREAK %1", tv.streak); color: tv.streak >= 3 ? root.amber : "#777" } }
        Serif { id: qt; anchors.top: info.bottom; anchors.topMargin: 14; x: 0; width: 858; height: 250; wrapMode: Text.WordWrap; font.pixelSize: root.fs(46); font.weight: Font.DemiBold; lineHeight: 1.1
                verticalAlignment: Text.AlignVCenter; fontSizeMode: Text.Fit; minimumPixelSize: 30; text: tv.q ? tv.q.q : "" }
        Column { anchors.top: qt.bottom; anchors.topMargin: 14; spacing: 14
            Repeater { model: tv.q ? tv.q.opts : []
                Rectangle {
                    readonly property bool isAns: tv.answered && index === tv.q.ans
                    readonly property bool isBad: tv.answered && index === tv.picked && index !== tv.q.ans
                    readonly property bool gone: tv.struck.indexOf(index) >= 0
                    width: 858; x: 0; height: 128; radius: 14
                    color: isAns ? "#d6eedc" : isBad ? "#f7d0d2" : gone ? "#eee" : "white"
                    border.width: isAns || isBad ? 5 : 3; border.color: isAns ? root.green : isBad ? root.accent : gone ? "#bbb" : "black"
                    Text { x: 24; anchors.verticalCenter: parent.verticalCenter; text: String.fromCharCode(65 + index); font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.Bold; color: "#777" }
                    Text { x: 100; width: parent.width - 140; anchors.verticalCenter: parent.verticalCenter; text: modelData; wrapMode: Text.WordWrap; maximumLineCount: 2; color: parent.gone ? "#aaa" : "black"; font.strikeout: parent.gone
                           font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; elide: Text.ElideRight; fontSizeMode: Text.Fit; minimumPixelSize: 26; height: 110; verticalAlignment: Text.AlignVCenter }
                    Text { anchors.right: parent.right; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; font.family: "Noto Sans"; font.pixelSize: 44; font.weight: Font.Bold
                           text: parent.isAns ? "✓" : parent.isBad ? "✗" : ""; color: parent.isAns ? root.green : root.accent }
                    MouseArea { anchors.fill: parent; onClicked: tv.pick(index) } } } }
    }
    Row { visible: tv.screen === "play"; anchors.bottom: parent.bottom; spacing: 14
        Btn { width: tv.hintsOn ? 200 : 264; height: 100; size: 28; label: root.t("Quit round"); onClicked: tv.screen = "menu" }
        Btn { width: 200; height: 100; size: 28; label: "50/50"; visible: tv.hintsOn; dim: tv.answered || tv.struck.length > 0; onClicked: tv.fifty() }
        Btn { width: tv.hintsOn ? 430 : 580; height: 100; size: 36; label: tv.qi >= tv.qs.length - 1 ? root.t("Finish ›") : root.t("Next question ›"); filled: tv.answered; dim: !tv.answered; onClicked: if (tv.answered) tv.next() } }
    Serif { visible: tv.screen === "play"; anchors.bottom: parent.bottom; anchors.bottomMargin: 112; x: 0; font.pixelSize: root.fs(26); color: tv.struck.length && !tv.answered ? root.accent : "#666"
          text: tv.struck.length && !tv.answered ? root.t("50/50: two wrong answers are struck out") : root.t(tv.source) }
}

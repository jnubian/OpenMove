import QtQuick
import "WordHints.js" as HT
Item {
    id: hm
    readonly property var words: ["ANCHOR", "BALLOON", "BICYCLE", "BLANKET", "BUTTERFLY", "CANDLE", "CASTLE", "CHIMNEY", "COMPASS", "DIAMOND", "DOLPHIN", "DRAGON",
        "ENGINE", "FEATHER", "FOREST", "GALAXY", "GARDEN", "GLACIER", "GUITAR", "HAMMER", "HARBOUR", "HORIZON", "ISLAND", "JACKET", "JUNGLE", "KETTLE", "KINGDOM",
        "LANTERN", "LIBRARY", "LIGHTHOUSE", "MAGNET", "MARBLE", "MEADOW", "MIRROR", "MONSOON", "MOUNTAIN", "NEEDLE", "ORCHARD", "OXYGEN", "PADDLE", "PARROT",
        "PENGUIN", "PEPPER", "PILLOW", "PLANET", "POCKET", "PUZZLE", "PYRAMID", "QUARTZ", "RAINBOW", "RIVER", "ROCKET", "SADDLE", "SCARECROW", "SHADOW", "SILVER",
        "SNOWFLAKE", "SPIDER", "SQUIRREL", "STATION", "SUBMARINE", "SUNRISE", "TELESCOPE", "THUNDER", "TORNADO", "TRUMPET", "TUNNEL", "UMBRELLA", "VELVET",
        "VOLCANO", "WAFFLE", "WALRUS", "WINDMILL", "WIZARD", "YOGHURT", "ZEPPELIN", "BICYCLE", "CANAL", "TULIP", "CHEESE", "WOODEN", "CLOGS", "HERRING",
        "STROOPWAFEL", "DYKE", "POLDER", "ACORN", "ALMANAC", "ASTRONAUT", "AVALANCHE", "BAKERY", "BANJO", "BLIZZARD", "CACTUS", "CAMERA", "CARAVAN", "CATHEDRAL",
        "CINNAMON", "CROCODILE", "CRYSTAL", "DESERT", "ECLIPSE", "ELEPHANT", "EMERALD", "FIREWORK", "FLAMINGO", "FOSSIL", "GIRAFFE", "GONDOLA", "HEDGEHOG",
        "HURRICANE", "IGLOO", "JIGSAW", "KANGAROO", "KEYBOARD", "LABYRINTH", "LEMONADE", "LOBSTER", "MAMMOTH", "METEOR", "MOSAIC", "NOTEBOOK", "OCTOPUS",
        "PANCAKE", "PASSPORT", "PELICAN", "PORCUPINE", "RACCOON", "SANDCASTLE", "SAXOPHONE", "SKELETON", "SPAGHETTI", "STARFISH", "SYMPHONY", "TAMBOURINE",
        "TOMATO", "TRACTOR", "TREASURE", "TYPEWRITER", "UNICORN", "VIOLIN", "WATERFALL", "WHISTLE", "XYLOPHONE", "ZIGZAG"]
    property string word: ""
    property var guessed: []
    property int wins: 0
    property int losses: 0
    property int hints: 0                      // hints used on this word (hints are free: no guess is spent)
    property string hintLetter: ""             // revealed letter while its mark shows
    property string hintMsg: ""
    readonly property bool hintsOn: root.setting("games.hints", true) !== false
    readonly property int wrong: guessed.filter(function(l) { return word.indexOf(l) < 0 }).length
    readonly property bool won: word !== "" && word.split("").every(function(l) { return guessed.indexOf(l) >= 0 })
    readonly property bool lost: wrong >= 7
    function newWord() { word = words[Math.floor(Math.random() * words.length)]; guessed = []; hints = 0; clearHint() }
    function clearHint() { hintLetter = ""; hintMsg = ""; hintT.stop() }
    function hint() {
        if (won || lost) return
        var l = HT.hangmanLetter(word, guessed)
        if (l === "") { hintMsg = root.t("No hint: one letter is left, you can finish it"); hintT.restart(); return }
        hints++; guess(l)
        hintLetter = l; hintMsg = root.t("Revealed %1. A hint costs no guess", l); hintT.restart()
    }
    Timer { id: hintT; interval: 8000; onTriggered: hm.clearHint() }
    function guess(l) {
        if (won || lost || guessed.indexOf(l) >= 0) return
        if (l !== hintLetter) clearHint()
        guessed = guessed.concat([l])
        if (won) wins++; else if (lost) losses++
        if (won || lost) sys.writeData("hangman", JSON.stringify({ wins: wins, losses: losses }))
    }
    Component.onCompleted: { try { var o = JSON.parse(sys.readData("hangman") || "{}"); wins = o.wins || 0; losses = o.losses || 0 } catch (e) {}
        newWord(); if (startPage.indexOf("#hint") >= 0) Qt.callLater(hint) }
    AppHeader { id: hd; title: root.t("Hangman"); note: hm.won && hm.hints > 0 ? (hm.hints === 1 ? root.t("%1 W · %2 L · 1 HINT", hm.wins, hm.losses) : root.t("%1 W · %2 L · %3 HINTS", hm.wins, hm.losses, hm.hints)) : root.t("%1 W · %2 L", hm.wins, hm.losses) }
    Canvas {
        id: gallows; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; width: 520; height: 560
        property int w: hm.wrong
        onWChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset(); c.lineCap = "round"; c.lineWidth = 10; c.strokeStyle = "black"
            c.beginPath(); c.moveTo(40, 540); c.lineTo(300, 540); c.moveTo(110, 540); c.lineTo(110, 30); c.lineTo(360, 30); c.lineTo(360, 90)
            c.moveTo(110, 110); c.lineTo(190, 30); c.stroke()
            c.strokeStyle = root.accent; c.lineWidth = 9
            if (w > 0) { c.beginPath(); c.arc(360, 145, 55, 0, 2 * Math.PI); c.stroke() }
            if (w > 1) { c.beginPath(); c.moveTo(360, 200); c.lineTo(360, 360); c.stroke() }
            if (w > 2) { c.beginPath(); c.moveTo(360, 240); c.lineTo(280, 310); c.stroke() }
            if (w > 3) { c.beginPath(); c.moveTo(360, 240); c.lineTo(440, 310); c.stroke() }
            if (w > 4) { c.beginPath(); c.moveTo(360, 360); c.lineTo(295, 460); c.stroke() }
            if (w > 5) { c.beginPath(); c.moveTo(360, 360); c.lineTo(425, 460); c.stroke() }
            if (w > 6) { c.lineWidth = 6; c.beginPath(); c.moveTo(335, 125); c.lineTo(350, 140); c.moveTo(350, 125); c.lineTo(335, 140)
                         c.moveTo(370, 125); c.lineTo(385, 140); c.moveTo(385, 125); c.lineTo(370, 140); c.stroke() }
        }
    }
    PenCells {                                 // write a letter anywhere on the gallows to guess it
        mode: "letter"; cellW: 858; cellH: 700; originY: hd.y + hd.height; classSize: 600; testChar: "e"
        onWritten: (c, ch) => hm.guess(ch.toUpperCase())
    }
    Row {
        id: wordRow; anchors.top: gallows.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
        Repeater { model: hm.word.split("")
            Item { width: wcol.width; height: wcol.height
              Rectangle { anchors.fill: parent; anchors.margins: -4; radius: 8; color: "transparent"; visible: hm.hintLetter === modelData; border.width: 6; border.color: root.accent }
              Column { id: wcol; spacing: 4
                Text { width: Math.min(70, 820 / hm.word.length - 10); horizontalAlignment: Text.AlignHCenter; font.family: root.serif; font.pixelSize: root.fs(64); font.weight: Font.DemiBold
                       text: hm.guessed.indexOf(modelData) >= 0 || hm.lost ? modelData : " "; color: hm.guessed.indexOf(modelData) >= 0 ? "black" : root.accent }
                Rectangle { width: Math.min(70, 820 / hm.word.length - 10); height: 5; color: "black" } } } } }
    Serif { id: res; anchors.top: wordRow.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: root.fs(44); font.weight: Font.DemiBold
            color: hm.won ? "#178a3c" : hm.lost ? root.accent : "#777"; text: hm.hintMsg !== "" ? hm.hintMsg : hm.won ? (hm.hints > 0 ? (hm.hints === 1 ? root.t("Saved! With 1 hint") : root.t("Saved! With %1 hints", hm.hints)) : root.t("Saved!")) : hm.lost ? root.t("Hanged") : root.t("%1 guesses left", 7 - hm.wrong) }
    Grid {
        anchors.bottom: newBtn.top; anchors.bottomMargin: 18; columns: 7; spacing: 10
        Repeater { model: "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")
            Btn { width: 114; height: 84; size: 34; label: modelData
                  readonly property bool used: hm.guessed.indexOf(modelData) >= 0
                  dim: used; filled: used && hm.word.indexOf(modelData) >= 0; onClicked: hm.guess(modelData)
                  border.width: hm.hintLetter === modelData ? 8 : 3; border.color: hm.hintLetter === modelData ? root.accent : dim ? "#bbb" : "black" } } }
    Btn { visible: hm.hintsOn; anchors.bottom: parent.bottom; anchors.left: parent.left; width: 270; label: root.t("Hint"); dim: hm.won || hm.lost; onClicked: hm.hint() }
    Btn { id: newBtn; anchors.bottom: parent.bottom; anchors.right: parent.right; width: hm.hintsOn ? 574 : 858; label: root.t("New word"); filled: hm.won || hm.lost; onClicked: hm.newWord() }
}

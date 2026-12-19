import QtQuick
// Settings › Apps & games: start page, hidden apps, game options.
Item {
    id: sa
    width: 858; height: 1450
    property string tab: "start"                 // start | hidden | chess | games
    property int ti: 0                           // category shown in the hidden-apps list
    property int pg: 0
    property var hiddenList: root.setting("apps.hidden", [])
    property bool armChips: false
    property int chips: 1000
    readonly property int perPage: 16
    readonly property var items: {
        var out = []
        root.appTabs[ti][1].forEach(function (sec) { sec[1].forEach(function (a) { if (a[1] !== "app:Settings") out.push(a) }) })
        return out
    }
    readonly property int pages: Math.max(1, Math.ceil(items.length / perPage))
    function isHidden(id) { return hiddenList.indexOf(id) >= 0 }
    function toggle(id) {
        var l = hiddenList.slice(), i = l.indexOf(id)
        if (i >= 0) l.splice(i, 1); else l.push(id)
        hiddenList = l; root.setSetting("apps.hidden", l)
    }
    function loadChips() { try { var o = JSON.parse(sys.readData("casino") || "{}"); if (o.chips !== undefined) chips = o.chips } catch (e) {} }
    Component.onCompleted: loadChips()
    Timer { id: disarm; interval: 3000; onTriggered: sa.armChips = false }

    Row {
        id: tabs; spacing: 10
        Repeater {
            model: [["start", root.t("Start page")], ["hidden", root.t("Hidden apps")], ["chess", root.t("Chess")], ["games", root.t("Cards & puzzles")]]
            Btn { width: 207; height: 76; size: 22; label: modelData[1]; filled: sa.tab === modelData[0]
                  onClicked: { sa.tab = modelData[0]; sa.pg = 0 } }
        }
    }

    // ── start page ──
    Column {
        visible: sa.tab === "start"
        y: tabs.height + 28; width: 858; spacing: 24
        SetChoice { label: root.t("OPEN AT START"); path: "apps.startPage"; dflt: "home"
                    options: [["home", root.t("Home")], ["apps", root.t("All apps")], ["notes", root.t("Notes")], ["news", root.t("News")]] }
        SetChoice { label: root.t("OR"); path: "apps.startPage"; dflt: "home"
                    options: [["weather", root.t("Weather")], ["calendar", root.t("Calendar")], ["app:ChessGame", root.t("Chess")], ["app:Chat", root.t("Chat (AI)")]]
                    note: root.t("The page opened when the tablet starts and the app launches. The Home button still goes to the home screen.") }
    }

    // ── hidden apps ──
    Item {
        visible: sa.tab === "hidden"
        y: tabs.height + 20; width: 858; height: sa.height - y
        Serif { id: hnote; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#555"
                text: root.t("Tap an app to hide it from the All apps screen. This only changes the All apps screen.") }
        Row {
            id: cats; y: hnote.height + 14; spacing: 6
            Repeater {
                model: root.appTabs
                Btn { width: 136; height: 76; size: 24; label: root.t(modelData[0]); filled: sa.ti === index
                      onClicked: { sa.ti = index; sa.pg = 0 } }
            }
        }
        Grid {
            id: grid; y: cats.y + cats.height + 14; columns: 2; columnSpacing: 12; rowSpacing: 8
            Repeater {
                model: sa.items.slice(sa.pg * sa.perPage, (sa.pg + 1) * sa.perPage)
                Rectangle {
                    readonly property bool off: sa.isHidden(modelData[1])
                    width: 423; height: 80; radius: 14; border.width: 3; border.color: off ? "#bbb" : "black"
                    color: off ? "#eee" : "white"
                    Text { x: 18; width: parent.width - 150; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                           text: root.t(modelData[0]); font.family: root.serif; font.pixelSize: root.fs(34); color: parent.off ? "#999" : "black"
                           font.strikeout: parent.off }
                    Caps { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                           text: parent.off ? root.t("Hidden") : root.t("Shown"); font.pixelSize: root.fs(18); color: parent.off ? root.accent : root.green }
                    MouseArea { anchors.fill: parent; onClicked: sa.toggle(modelData[1]) }
                }
            }
        }
        Row {
            anchors.bottom: parent.bottom; spacing: 12
            Btn { width: 200; height: 80; size: 26; label: root.t("‹ Prev"); dim: sa.pg === 0; onClicked: if (sa.pg > 0) sa.pg-- }
            Btn { width: 200; height: 80; size: 26; label: root.t("Next ›"); dim: sa.pg >= sa.pages - 1; onClicked: if (sa.pg < sa.pages - 1) sa.pg++ }
            Btn { width: 234; height: 80; size: 24; label: root.t("Show all"); dim: sa.hiddenList.length === 0
                  onClicked: { sa.hiddenList = []; root.setSetting("apps.hidden", []) } }
            Caps { anchors.verticalCenter: parent.verticalCenter; text: (sa.pg + 1) + "/" + sa.pages; color: "#777" }
        }
    }

    // ── chess options ──
    Column {
        visible: sa.tab === "chess"
        y: tabs.height + 22; width: 858; spacing: 20
        SetChoice { label: root.t("PLAY AS"); path: "games.chess.side"; dflt: "white"
                    options: [["white", root.t("White")], ["black", root.t("Black")], ["random", root.t("Random")]]
                    note: root.t("Used for each new chess game. Black means the computer moves first.") }
        SetChoice { label: root.t("CHESS BOARD"); path: "games.chess.theme"; dflt: "green"
                    options: [["green", root.t("Green")], ["brown", root.t("Wood")], ["grey", root.t("Grey")]] }
        SetToggle { label: root.t("CHESS MOVE DOTS"); path: "games.chess.hints"; dflt: true
                    note: root.t("Show where the selected piece can go.") }
        SetChoice { label: root.t("CHESS THINKING TIME"); path: "games.chess.thinkTime"; dflt: 1
                    options: [[0.5, root.t("Faster")], [1, root.t("Normal")], [2, root.t("Longer")]]
                    note: root.t("Scales how long the computer thinks at every level.") }
    }

    // ── game options ──
    Column {
        visible: sa.tab === "games"
        y: tabs.height + 22; width: 858; spacing: 20
        SetToggle { label: root.t("CONFIRM BEFORE A NEW GAME"); path: "games.confirmNew"; dflt: false
                    note: root.t("Solitaire games and chess ask “Sure?” if a game is in progress.") }
        SetToggle { label: root.t("LIVE PUZZLE TIMERS"); path: "games.liveTimer"; dflt: true
                    note: root.t("Mines, Slide Puzzle and Maze count seconds on screen. Off saves refreshes; the final time still shows.") }
        SetToggle { label: root.t("USE THE PEN IN GAMES"); path: "games.pen"; dflt: true
                    note: root.t("Write digits and letters, or draw crosses and fills, straight into puzzle grids with the pen (Killer Sudoku, Calcudoku, Futoshiki, Kakuro, Skyscrapers, Nonograms, Hitori, Star Battle, Light Up, Tents, Cryptogram, Hangman, Five Letters, Word Ladder). Fingers still tap.") }
        SetToggle { label: root.t("HINT BUTTON IN GAMES"); path: "games.hints"; dflt: true
                    note: root.t("A Hint button in puzzles, card and board games marks one good next move. Off hides it.") }
        SetToggle { label: root.t("SUDOKU: HIGHLIGHT SAME NUMBERS"); path: "games.sudoku.highlight"; dflt: true
                    note: root.t("Highlight same numbers") }
        SetToggle { label: root.t("SUDOKU: SHOW MISTAKES"); path: "games.sudoku.mistakes"; dflt: false
                    note: root.t("Show mistakes right away") }
        SetToggle { label: root.t("SUDOKU: WRITE NUMBERS WITH THE PEN"); path: "games.sudoku.pen"; dflt: true
                    note: root.t("Write a number in a cell with the pen; scribble over it to clear. Fingers still tap.") }
        SetChoice { label: root.t("SUDOKU DIFFICULTY"); path: "games.sudoku.level"; dflt: "medium"
                    options: [["easy", root.t("Easy")], ["medium", root.t("Medium")], ["hard", root.t("Hard")]]
                    note: root.t("Difficulty for a new sudoku") }
        SetChoice { label: root.t("KLONDIKE DRAWS"); path: "games.klondikeDraw"; dflt: 1
                    options: [[1, root.t("1 card")], [3, root.t("3 cards")]] }
        SetToggle { label: root.t("KLONDIKE AUTO-HOME"); path: "games.autoHome"; dflt: false
                    note: root.t("After each move, send every card that fits to the foundations.") }
        Item {
            width: 858; height: 80
            Column { width: 640; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Caps { text: root.t("CASINO CHIPS"); font.pixelSize: root.fs(19) }
                Serif { font.pixelSize: root.fs(22); color: "#666"; text: root.t("Balance %1. Reset gives 1000 chips again.", sa.chips) } }
            Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 190; height: 76; size: 26
                  label: sa.armChips ? root.t("Sure?") : root.t("Reset"); filled: sa.armChips
                  onClicked: {
                      if (!sa.armChips) { sa.armChips = true; disarm.restart(); return }
                      sa.armChips = false; sys.writeData("casino", JSON.stringify({ chips: 1000 })); sa.chips = 1000
                  } }
        }
    }
}

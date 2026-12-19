import QtQuick
import Rmshell 1.0
import "Crossword.js" as CW
import "CrosswordBank.js" as CB
// Crossword: American-style grids (Mini 5×5, Medium 9×9, Large 13×13), one per day per size, plus new puzzles
// and .puz files copied to <home>/crosswords/. Logic is in Crossword.js; the grids come from CrosswordBank.js.
Item {
    id: cw
    readonly property string folder: "/home/root/rmshell/crosswords"
    property string view: "menu"                 // menu | play | clues
    property var store: ({ games: {}, order: [], solved: 0, daily: {}, scope: "word", mistakes: false, current: "" })
    property var g: null                         // prepared puzzle (CW.prepare)
    property var puz: null                       // the saved form of the puzzle
    property string key: ""
    property string size: "medium"
    property string title: ""
    property string entry: ""                    // one character per square: letter, "." empty, "#" black
    property string rev: ""                      // "r" for squares revealed with help
    property string flags: ""                    // "x" for squares marked wrong by Check
    property int sel: 0
    property string dir: "A"                     // "A" across, "D" down
    property int elapsed: 0
    property bool done: false
    property string scope: "word"                // what Check and Reveal act on: letter | word | puzzle
    property bool mistakes: false                // show every wrong letter in red
    property int saves: 0                        // bumped on every save, so the menu re-reads the store
    property string msg: ""
    property int sizeIdx: 1                      // index in CW.SIZE_ORDER for "New puzzle"
    property var files: []
    property int filePage: 0
    property int cluePage: 0
    property var bankData: null
    property bool busy: false
    property string pzText: ""
    property string pzName: ""
    readonly property int n: g ? g.w : 0
    readonly property int freeH: Math.min(676, Math.floor(kb.y - 262 - 190))
    readonly property int cellSz: g ? Math.max(20, Math.min(96, Math.floor(676 / g.w), Math.floor(freeH / g.w))) : 52
    readonly property int gridX: g ? Math.floor((858 - g.w * cellSz) / 2) : 0
    readonly property int gridY: 262 + (g ? Math.floor((freeH - g.w * cellSz) / 2) : 0)
    readonly property var curSlot: g ? CW.slotAt(g, sel, dir) : null
    readonly property var curCells: curSlot ? curSlot.cells : []
    readonly property var pageItems: g ? g.slots.slice(cluePage * 10, cluePage * 10 + 10) : []
    readonly property var filePageItems: files.slice(filePage * 5, filePage * 5 + 5)
    readonly property string minText: root.t("%1 MIN", Math.floor(elapsed / 60))
    readonly property string timeText: Math.floor(elapsed / 60) + ":" + (elapsed % 60 < 10 ? "0" : "") + (elapsed % 60)

    function bank() { if (!bankData) bankData = JSON.parse(CB.DATA); return bankData }
    function sizeOf(w) { return w === 5 ? "mini" : w === 9 ? "medium" : w === 13 ? "large" : "other" }
    // t: "Custom grid"   (sizeName() stays English: it is stored in game titles; shown via root.t)
    // t: "Today · %1"  // t: "New · %1"
    function titleText(t) {
        var m = /^(Today|New) · (.*)$/.exec(t || "")
        return m ? root.t(m[1] + " · %1", root.t(m[2])) : (t || "")
    }
    function sizeName(sz) { return CW.SIZES[sz] ? CW.SIZES[sz].name : (sz === "other" ? "Custom grid" : sz) }
    function saveAll() { sys.writeData("crossword", JSON.stringify(store)); saves++ }
    // Keystrokes only schedule a save; everything else writes straight away.
    function scheduleSave() { saveT.restart() }
    Timer { id: saveT; interval: 2500; onTriggered: cw.saveGame() }
    function saveGame() {
        saveT.stop()
        if (!key) return
        store.games[key] = { title: title, size: size, puz: puz, entry: entry, rev: rev, sel: sel, dir: dir,
                             elapsed: elapsed, done: done }
        store.current = key
        saveAll()
    }
    function openGame(k) {
        var rec = store.games[k]
        if (!rec) return false
        puz = rec.puz; key = k; title = rec.title; size = rec.size
        g = CW.prepare(puz)
        entry = rec.entry; rev = rec.rev || CW.emptyFlags(g.N); flags = CW.emptyFlags(g.N)
        sel = rec.sel; dir = rec.dir; elapsed = rec.elapsed || 0; done = !!rec.done
        msg = done ? root.t("Solved in %1", timeText) : ""
        view = "play"
        store.current = k
        saveAll()
        return true
    }
    // Keeps the 10 most recent games; the solved ones stay only while they are among them.
    function startGame(k, p, sz, ttl) {
        var gg = CW.prepare(p), first = 0
        while (first < gg.N && gg.black[first]) first++
        store.games[k] = { title: ttl, size: sz, puz: p, entry: CW.emptyEntry(gg), rev: CW.emptyFlags(gg.N), sel: first,
                           dir: "A", elapsed: 0, done: false }
        store.order = store.order.filter(function (x) { return x !== k }).concat([k])
        while (store.order.length > 10) { delete store.games[store.order[0]]; store.order = store.order.slice(1) }
        openGame(k)
    }
    function playDaily(sz) {
        var d = new Date(), y = d.getFullYear(), m = d.getMonth() + 1, dd = d.getDate()
        var k = CW.dailyKey(y, m, dd, sz)
        if (store.games[k]) { openGame(k); return }
        var list = bank()[sz]
        var entry = list[CW.dailySeed(y, m, dd, sz) % list.length]
        startGame(k, CW.fromBank(entry, sizeName(sz)), sz, "Today · " + sizeName(sz))
    }
    function playNew() {
        var sz = CW.SIZE_ORDER[sizeIdx], list = bank()[sz]
        var entry = list[Math.floor(Math.random() * list.length)]
        startGame("new-" + Date.now(), CW.fromBank(entry, sizeName(sz)), sz, "New · " + sizeName(sz))
    }
    function refreshFiles() { files = fs.listDir(folder, ["*.puz"]); filePage = 0 }
    function openFile(name) {
        msg = ""
        pzName = name; pzText = ""
        pzReader.start("base64", [folder + "/" + name], "")
    }
    function isSolvedDaily(sz) {
        var d = new Date()
        var k = CW.dailyKey(d.getFullYear(), d.getMonth() + 1, d.getDate(), sz)
        return !!(store.daily[k] || (store.games[k] && store.games[k].done))
    }

    // ── playing ──────────────────────────────────────────────────────────────
    function afterChange() {
        if (!done && CW.isSolved(g, entry)) {
            done = true
            var isDaily = key.indexOf("daily-") === 0
            if (!(isDaily && store.daily[key])) store.solved = (store.solved || 0) + 1
            if (isDaily) store.daily[key] = true
            msg = rev.indexOf("r") >= 0 ? root.t("Solved in %1, with some help!", timeText) : root.t("Solved in %1!", timeText)
            saveGame(); return
        }
        scheduleSave()
    }
    function tapCell(i) {
        if (!g || done || g.black[i]) return
        if (i === sel) dir = dir === "A" ? "D" : "A"
        else sel = i
        msg = ""
    }
    function typeLetter(ch) {
        if (!g || done) return
        var L = ch.toUpperCase()
        if (!/^[A-Z]$/.test(L)) return
        entry = CW.setChar(entry, sel, L)
        flags = CW.setChar(flags, sel, ".")
        var nx = CW.stepInSlot(g, sel, dir, 1)
        if (nx >= 0) sel = nx
        afterChange()
    }
    function backspace() {
        if (!g || done) return
        if (entry[sel] !== "." && rev[sel] !== "r") {
            entry = CW.setChar(entry, sel, ".")
            flags = CW.setChar(flags, sel, ".")
        } else {
            var pv = CW.stepInSlot(g, sel, dir, -1)
            if (pv >= 0) {
                sel = pv
                if (rev[pv] !== "r") { entry = CW.setChar(entry, pv, "."); flags = CW.setChar(flags, pv, ".") }
            }
        }
        scheduleSave()
    }
    // Enter: jump to the start (or first gap) of the next word in the same direction.
    function nextWord() {
        if (!g) return
        var idx = g.slots.indexOf(curSlot), len = g.slots.length
        for (var k = 1; k <= len; k++) {
            var s2 = g.slots[(idx + k) % len]
            if (s2.dir !== dir) continue
            var e = CW.firstEmpty(g, entry, s2)
            sel = e >= 0 ? e : s2.cells[0]
            break
        }
        msg = ""
    }
    // Arrow keys: across moves along the row, down along the column, skipping black squares.
    function arrow(name) {
        if (!g || done) return
        var step = name === "left" ? -1 : name === "right" ? 1 : name === "up" ? -n : name === "down" ? n : 0
        if (!step) return
        dir = Math.abs(step) === 1 ? "A" : "D"
        var prev = sel, j = sel + step
        while (j >= 0 && j < g.N) {
            if (Math.abs(step) === 1 && Math.floor(j / n) !== Math.floor(prev / n)) break
            if (!g.black[j]) { sel = j; break }
            prev = j; j += step
        }
    }
    function scopeName() { return scope === "letter" ? "this square" : scope === "word" ? "this word" : "the puzzle" }
    function scopeMsg(letter, word, puzzle) { return scope === "letter" ? letter : scope === "word" ? word : puzzle }
    function nextScope() { scope = scope === "letter" ? "word" : scope === "word" ? "puzzle" : "letter"; store.scope = scope; saveAll() }
    function toggleMistakes() { mistakes = !mistakes; store.mistakes = mistakes; saveAll() }
    function doCheck() {
        if (!g || done) return
        var cells = CW.scopeCells(g, sel, dir, scope)
        var wrong = CW.wrongCells(g, entry, cells)
        var f = flags
        for (var k = 0; k < cells.length; k++) f = CW.setChar(f, cells[k], ".")
        for (k = 0; k < wrong.length; k++) f = CW.setChar(f, wrong[k], "x")
        flags = f
        var empty = 0
        for (k = 0; k < cells.length; k++) if (entry[cells[k]] === ".") empty++
        if (wrong.length) msg = wrong.length === 1 ? scopeMsg(root.t("1 square is wrong in this square"), root.t("1 square is wrong in this word"), root.t("1 square is wrong in the puzzle")) : scopeMsg(root.t("%1 squares are wrong in this square", wrong.length), root.t("%1 squares are wrong in this word", wrong.length), root.t("%1 squares are wrong in the puzzle", wrong.length))
        else if (empty) msg = scopeMsg(root.t("No mistakes so far in this square"), root.t("No mistakes so far in this word"), root.t("No mistakes so far in the puzzle"))
        else msg = scopeMsg(root.t("All correct in this square!"), root.t("All correct in this word!"), root.t("All correct in the puzzle!"))
    }
    function doReveal() {
        if (!g || done) return
        var cells = CW.scopeCells(g, sel, dir, scope)
        var r = CW.revealCells(g, entry, rev, cells)
        entry = r.entry; rev = r.rev
        var f = flags
        for (var k = 0; k < cells.length; k++) f = CW.setChar(f, cells[k], ".")
        flags = f
        msg = scopeMsg(root.t("Revealed this square"), root.t("Revealed this word"), root.t("Revealed the puzzle"))
        afterChange()
    }

    // Keyboard routes: letters arrive as text, one character at a time; the field stays at "_".
    Timer { interval: 1000; repeat: true; running: cw.view === "play" && !cw.done && cw.key !== ""
            onTriggered: { cw.elapsed++; if (cw.elapsed % 15 === 0) cw.saveGame() } }
    Binding { target: root; property: "appKeepAwake"; value: cw.view === "play" && !cw.done }
    Connections {
        target: root
        function onHardKey(name) {
            if (cw.view !== "play") return
            if (name === "left" || name === "right" || name === "up" || name === "down") cw.arrow(name)
        }
    }
    LineProcess { id: fs }
    LineProcess {
        id: pzReader
        onLine: (t) => { cw.pzText += t }
        onFinished: (code) => {
            if (code !== 0) { cw.msg = root.t("Could not read %1", cw.pzName); return }
            try {
                var p = CW.parsePuz(CW.base64Bytes(cw.pzText))
                var sz = cw.sizeOf(p.w)
                var key = "file-" + cw.pzName, old = cw.store.games[key]
                if (old && old.puz && old.puz.w === p.w && old.puz.h === p.h) { cw.openGame(key); return }   // keep progress
                cw.startGame(key, p, sz, p.title || cw.pzName.replace(/\.puz$/i, ""))
            } catch (e) { cw.msg = root.t(e.message) }
        }
    }

    Component.onCompleted: {
        try {
            var o = JSON.parse(sys.readData("crossword") || "{}")
            if (o.games) store = { games: o.games, order: o.order || [], solved: o.solved || 0, daily: o.daily || {},
                                   scope: o.scope || "word", mistakes: !!o.mistakes, current: o.current || "" }
        } catch (e) {}
        scope = store.scope || "word"
        mistakes = !!store.mistakes
        refreshFiles()
    }

    Component.onDestruction: cw.saveGame()

    AppHeader {
        id: hd
        title: root.t("Crossword")
        note: cw.view === "play" ? root.t(cw.sizeName(cw.size)).toUpperCase() + " · " + cw.minText
                                 : (cw.view === "clues" ? root.t("CLUE LIST") : root.t("PUZZLES"))
    }

    // ── menu ─────────────────────────────────────────────────────────────────
    Column {
        visible: cw.view === "menu"
        x: 0; y: 140; width: 858; spacing: 10
        Caps { text: root.t("TODAY'S PUZZLE"); color: "#555" }
        Item { width: 1; height: 2 }
        Repeater {
            model: CW.SIZE_ORDER
            delegate: Btn {
                required property string modelData
                width: 858; height: 92; size: 30
                label: root.t(CW.SIZES[modelData].name) + (cw.saves >= 0 && cw.isSolvedDaily(modelData) ? "   " + root.t("✓ solved") : "")
                filled: cw.saves >= 0 && cw.isSolvedDaily(modelData)
                onClicked: cw.playDaily(modelData)
            }
        }
        Item { width: 1; height: 8 }
        Caps { text: root.t("NEW PUZZLE"); color: "#555" }
        Item { width: 1; height: 2 }
        Row {
            spacing: 16
            Btn { width: 290; height: 92; size: 30; label: root.t("Size: %1", root.t(CW.SIZES[CW.SIZE_ORDER[cw.sizeIdx]].name).split(" ")[0])
                  onClicked: cw.sizeIdx = (cw.sizeIdx + 1) % CW.SIZE_ORDER.length }
            Btn { width: 552; height: 92; size: 30; label: root.t("New puzzle"); filled: true; onClicked: cw.playNew() }
        }
        Item { width: 1; height: 8 }
        Btn {
            visible: cw.saves >= 0 && cw.store.current !== "" && !!cw.store.games[cw.store.current] && !cw.store.games[cw.store.current].done
            width: 858; height: 92; size: 30
            label: root.t("Continue: %1", cw.store.games[cw.store.current] ? cw.titleText(cw.store.games[cw.store.current].title) : "")
            onClicked: cw.openGame(cw.store.current)
        }
        Item { width: 1; height: 8 }
        Caps { text: root.t("PUZZLES YOU COPIED TO THE TABLET"); color: "#555" }
        Text {
            width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24); color: "#444"
            text: root.t("Put .puz files in %1 and open this app again.", cw.folder)
        }
        Item { width: 1; height: 2 }
        Repeater {
            model: cw.filePageItems
            delegate: Btn {
                required property string modelData
                width: 858; height: 92; size: 28; label: modelData.replace(/\.puz$/i, "")
                onClicked: cw.openFile(modelData)
            }
        }
        Text {
            visible: cw.files.length === 0
            width: 858; font.family: root.sans; font.pixelSize: root.fs(26); color: "#777"
            text: root.t("No .puz files yet.")
        }
        Row {
            spacing: 16; visible: cw.files.length > 5
            Btn { width: 290; height: 84; size: 28; label: root.t("‹ Prev"); dim: cw.filePage === 0; onClicked: cw.filePage = Math.max(0, cw.filePage - 1) }
            Text { width: 252; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   font.family: root.sans; font.pixelSize: root.fs(28); text: (cw.filePage + 1) + " / " + Math.ceil(cw.files.length / 5) }
            Btn { width: 290; height: 84; size: 28; label: root.t("Next ›"); dim: (cw.filePage + 1) * 5 >= cw.files.length
                  onClicked: cw.filePage = Math.min(Math.ceil(cw.files.length / 5) - 1, cw.filePage + 1) }
        }
        Text {
            width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#c0392b"
            text: cw.msg; visible: cw.msg !== ""
        }
        Item { width: 1; height: 8 }
        Caps { text: root.t("SOLVED SO FAR: %1", cw.store.solved || 0); color: "#777" }
    }

    // ── grid ─────────────────────────────────────────────────────────────────
    Rectangle {
        visible: cw.view === "play" && cw.g !== null
        x: 0; y: 124; width: 858; height: 124; color: "#f2f2f2"
        Caps { id: slotTag; x: 24; y: 14; text: cw.curSlot ? root.t(cw.sizeName(cw.size)).toUpperCase() + "  ·  " + root.t(CW.slotLabel(cw.curSlot)).toUpperCase() : "" ; color: "#555"; font.pixelSize: root.fs(17) }
        Text {
            x: 24; y: 42; width: 810; height: 52; elide: Text.ElideRight
            font.family: root.serif; font.pixelSize: root.fs(38)
            text: cw.curSlot ? cw.curSlot.clue : ""
        }
        Text {
            x: 24; y: 92; width: 810; font.family: root.sans; font.pixelSize: root.fs(22); color: "#333"; elide: Text.ElideRight
            text: cw.msg
        }
    }

    Repeater {
        model: cw.view === "play" && cw.g ? cw.g.N : 0
        delegate: Rectangle {
            id: sq
            required property int index
            readonly property int i: index
            readonly property bool black: cw.g ? cw.g.black[i] : false
            readonly property bool picked: i === cw.sel
            readonly property bool inWord: cw.curCells.indexOf(i) >= 0
            readonly property string ch: cw.entry[i]
            readonly property bool wrong: ch !== "." && ch !== "#" && (cw.flags[i] === "x" || (cw.mistakes && ch !== cw.g.solution[i]))
            x: cw.gridX + (i % cw.n) * cw.cellSz
            y: cw.gridY + Math.floor(i / cw.n) * cw.cellSz
            width: cw.cellSz; height: cw.cellSz
            color: black ? "black" : picked ? "black" : inWord ? "#dedede" : "white"
            border.color: "black"; border.width: black ? 0 : 2
            Text {
                visible: !sq.black && cw.g && cw.g.numOf[sq.i] > 0
                x: 5; y: 2; font.family: root.sans; font.pixelSize: root.fs(Math.max(14, Math.floor(cw.cellSz * 0.22)))
                color: sq.picked ? "white" : "#222"; text: cw.g ? cw.g.numOf[sq.i] : ""
            }
            Text {
                anchors.centerIn: parent
                visible: sq.ch !== "." && sq.ch !== "#"
                font.family: root.sans; font.weight: Font.DemiBold
                font.pixelSize: root.fs(Math.floor(cw.cellSz * 0.6))
                color: sq.picked ? "white" : sq.wrong ? root.accent : (cw.rev[sq.i] === "r" ? root.blue : "black")
                text: sq.ch
            }
            MouseArea { anchors.fill: parent; onClicked: cw.tapCell(sq.i) }
        }
    }

    Row {
        visible: cw.view === "play" && cw.g !== null
        x: 0; y: Math.min(952, kb.y - 206); spacing: 8
        Btn { width: 204; height: 84; size: 28; label: root.t("Check"); onClicked: cw.doCheck() }
        Btn { width: 204; height: 84; size: 28; label: root.t("Reveal"); onClicked: cw.doReveal() }
        Btn { width: 204; height: 84; size: 26; label: cw.scope === "letter" ? root.t("Scope: letter") : cw.scope === "word" ? root.t("Scope: word") : root.t("Scope: puzzle"); onClicked: cw.nextScope() }
        Btn { width: 204; height: 84; size: 28; label: root.t("Clues"); onClicked: { cw.cluePage = Math.floor(Math.max(0, cw.g.slots.indexOf(cw.curSlot)) / 10); cw.view = "clues" } }
    }
    Row {
        visible: cw.view === "play" && cw.g !== null
        x: 0; y: Math.min(1046, kb.y - 104); spacing: 8
        Btn { width: 421; height: 84; size: 28; label: cw.mistakes ? root.t("Show mistakes: on") : root.t("Show mistakes: off"); filled: cw.mistakes; onClicked: cw.toggleMistakes() }
        Btn { width: 429; height: 84; size: 28; label: root.t("‹ Puzzles"); onClicked: { cw.view = "menu"; cw.refreshFiles(); cw.saveGame() } }
    }

    // ── clue list ────────────────────────────────────────────────────────────
    Column {
        visible: cw.view === "clues"
        x: 0; y: 130; width: 858; spacing: 6
        Repeater {
            model: cw.pageItems
            delegate: Rectangle {
                required property var modelData
                width: 858; height: 92; color: "white"; border.color: "black"; border.width: 2; radius: 10
                Text {
                    x: 20; y: 10; width: 818; height: 72; wrapMode: Text.WordWrap; elide: Text.ElideRight
                    font.family: root.sans; font.pixelSize: root.fs(25); color: "black"
                    text: root.t(CW.slotLabel(modelData)) + ":  " + modelData.clue
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        var e = CW.firstEmpty(cw.g, cw.entry, modelData)
                        cw.sel = e >= 0 ? e : modelData.cells[0]
                        cw.dir = modelData.dir
                        cw.msg = ""
                        cw.view = "play"
                    }
                }
            }
        }
        Item { width: 1; height: 14 }
        Row {
            spacing: 16
            Btn { width: 290; height: 84; size: 28; label: root.t("‹ Prev"); dim: cw.cluePage === 0; onClicked: cw.cluePage = Math.max(0, cw.cluePage - 1) }
            Text { width: 252; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   font.family: root.sans; font.pixelSize: root.fs(28); text: cw.g ? (cw.cluePage + 1) + " / " + Math.max(1, Math.ceil(cw.g.slots.length / 10)) : "" }
            Btn { width: 290; height: 84; size: 28; label: root.t("Next ›"); dim: cw.g ? (cw.cluePage + 1) * 10 >= cw.g.slots.length : true
                  onClicked: cw.cluePage = Math.min(Math.ceil(cw.g.slots.length / 10) - 1, cw.cluePage + 1) }
        }
        Item { width: 1; height: 16 }
        Btn { width: 858; height: 84; size: 28; label: root.t("‹ Back to the grid"); onClicked: cw.view = "play" }
    }

    Keyboard {
        id: kb
        anchors.bottom: parent.bottom
        visible: cw.view === "play" && !cw.done && cw.g !== null
        text: "_"
        onTextChanged: {
            if (cw.busy || text === "_") return
            cw.busy = true
            if (text.length === 0) cw.backspace()
            else {
                var ch = text.charAt(text.length - 1)
                if (/^[A-Za-z]$/.test(ch)) cw.typeLetter(ch)
            }
            text = "_"
            cw.busy = false
        }
        onEnter: cw.nextWord()
        onHide: {}
    }
}

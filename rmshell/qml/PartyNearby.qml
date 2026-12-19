import QtQuick
import Rmshell 1.0
import "PartyLib.js" as P
import "PartyWerewolf.js" as W
import "PartyWords.js" as T
import "PartySudoku.js" as PS
import "Sudoku.js" as S
import "PartyQuiz.js" as Q
// Party nearby: tablets on the same Wi-Fi play one game together. The host tablet keeps the real game state
// and sends each tablet only what it may see (roles, racks, the Seer's answer). Other tablets send their moves.
Item {
    id: pn
    property string stage: "hub"          // hub | name | browse | lobby | ww | words | sudoku | quiz
    property string nextStage: "hub"      // where the name screen goes after saving
    property string notice: ""
    property string meName: root.setting("party.name", "") || ""
    property var roster: []               // [{id, name}], host first
    property var peers: []
    property int peerPage: 0
    property string game: ""              // ww | words | sudoku | quiz while a game runs
    property string quizMode: "answer"
    property var refs: ({})                  // host only: the referee's game states
    readonly property string meId: lan.isHost ? "host" : lan.myId
    readonly property bool isHost: lan.isHost
    // what this tablet shows
    property var ww: null                 // werewolf public view
    property var wv: null                 // words public view
    property var sv: null                 // sudoku public view
    property var qv: null                 // quiz public view
    property var myRole: null             // werewolf: my secret role
    property var myMates: []              // werewolf: wolves know each other
    property string myPeek: ""            // werewolf: what the Seer learned
    property bool showRole: false
    property int myActed: -1              // werewolf: day number I already acted on
    property int myVoted: -1
    property var myRack: []               // words: my private letters
    property var pendingTiles: []         // words: tiles I placed but did not play yet
    property var usedRack: []             // words: rack slots in use by pending tiles
    property int selRack: -1
    property var dict: null               // word list, loaded once
    property bool dictReady: false

    LanLink {
        id: lan
        game: "party"
        info: "Party table"
        onMessage: (from, data) => {
            if (lan.isHost) pn.hostMove(from, data)
            else pn.handleMsg(data)
        }
        onJoined: (id, name) => pn.refreshRoster()
        onLeft: (id) => { pn.refreshRoster(); pn.playerLeft(id) }
        onPeersChanged: { pn.peers = lan.peers; pn.peerPage = Math.min(pn.peerPage, Math.max(0, Math.ceil(pn.peers.length / 5) - 1)) }
        onDisconnected: (why) => { pn.notice = why; pn.stage = "hub"; pn.game = "" }
    }

    property bool dictLoading: false
    // Loaded on demand, only when the host starts Tessera.
    function loadDict() {
        if (dictReady || dictLoading) return
        dictLoading = true
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            pn.dictLoading = false
            if (x.status === 0 || x.status === 200) {
                pn.dict = T.dictFromText(x.responseText)
                pn.dictReady = true
            }
        }
        x.open("GET", Qt.resolvedUrl("words/enable1.txt"))
        x.send()
    }

    Component.onCompleted: {
        if (meName === "") { nextStage = "hub"; stage = "name" }
    }

    // ---- messaging -------------------------------------------------------------------------------

    // Host: send to everyone (including this tablet).
    function broadcast(m) { lan.send(m); handleMsg(m) }
    // Host: send to one player (the host itself is handled locally).
    function toPlayer(id, m) { if (id === "host") handleMsg(m); else lan.sendTo(id, m) }
    // Any tablet: a move for the referee. The host handles its own moves directly.
    function submit(m) { if (lan.isHost) hostMove("host", m); else lan.send(m) }

    function refreshRoster() {
        if (!lan.isHost) return
        roster = P.roster(meName, lan.clients)
        lan.send({ k: "roster", list: roster })
    }

    // Client side (and the host, for its own screen).
    function handleMsg(m) {
        if (!m || typeof m !== "object") return
        switch (m.k) {
        case "roster": roster = m.list; break
        case "lobby": game = ""; stage = "lobby"; break
        case "start": game = m.game; stage = m.game; notice = ""; break
        case "ww": ww = m.view; break
        case "words": wv = m.view; break
        case "sudoku": sv = m.view; break
        case "quiz": qv = m.view; break
        case "role": myRole = m.role; myMates = m.mates || []; myPeek = ""; showRole = false; myActed = -1; myVoted = -1; break
        case "peek": myPeek = m.text; break
        case "rack": myRack = m.rack; pendingTiles = []; usedRack = []; selRack = -1; break
        case "err": notice = m.text; if (m.reset === "act") myActed = -1; if (m.reset === "vote") myVoted = -1; break
        }
    }

    // ---- referee (host) --------------------------------------------------------------------------

    function hostMove(from, m) {
        if (!m || typeof m !== "object") return
        if (m.k === "reveal" || m.k === "next" || m.k === "force") { if (from !== "host") return }
        if (m.k === "act" || m.k === "vote" || m.k === "force") { if (refs.ww) wwMove(from, m); return }
        if (m.k === "play" || m.k === "pass") { if (refs.words) wordsMove(from, m); return }
        if (m.k === "fill") { if (refs.sudoku) sudokuMove(from, m); return }
        if (m.k === "buzz" || m.k === "ans" || m.k === "reveal" || m.k === "next") { if (refs.quiz) quizMove(from, m); return }
    }

    function startGame(name) {
        if (!lan.isHost) return
        var ids = roster.map(function (r) { return r.id })
        if (name === "ww" && ids.length < 4) { notice = "Moonfall needs at least 4 players."; return }
        if (name === "words" && ids.length < 2) { notice = "Tessera needs at least 2 players."; return }
        if (name === "words" && !dictReady) { loadDict(); notice = "The word list is still loading. Try again in a moment."; return }
        refs = {}
        broadcast({ k: "start", game: name })
        if (name === "ww") startWerewolf(ids)
        else if (name === "words") startWords(ids)
        else if (name === "sudoku") startSudoku()
        else if (name === "quiz") startQuiz(ids)
    }

    function backToLobby() {
        if (!lan.isHost) return
        refs = {}
        broadcast({ k: "lobby" })
    }

    function closeTable() { lan.stop(); refs = {}; game = ""; stage = "hub"; notice = "" }

    // ---- Moonfall (werewolf) ---------------------------------------------------------------------

    function startWerewolf(ids) {
        var g = W.create(ids, Math.random)
        refs.ww = g
        ids.forEach(function (id) {
            var sec = W.secretFor(g, id)
            var mates = g.order.filter(function (x) { return x !== id && g.players[x].role === "wolf" })
            toPlayer(id, { k: "role", role: sec.role, mates: g.players[id].role === "wolf" ? mates : [] })
        })
        publishWw()
    }

    function wwMove(from, m) {
        var g = refs.ww, r
        if (m.k === "act") r = W.nightAct(g, from, m.act, m.target)
        else if (m.k === "vote") r = W.vote(g, from, m.target)
        else if (m.k === "force" && from === "host") {
            if (g.phase === "night") { announceNight(W.resolveNight(g)) }
            else if (g.phase === "day") W.resolveDay(g)
            publishWw(); return
        }
        if (!r || !r.ok) { toPlayer(from, { k: "err", text: r ? r.error : "", reset: m.k === "act" ? "act" : "vote" }); return }
        if (g.phase === "night" && W.pendingNight(g).length === 0) announceNight(W.resolveNight(g))
        else if (g.phase === "day" && W.pendingVotes(g).length === 0) W.resolveDay(g)
        publishWw()
    }

    // The Seer's answer is private. The announcement is for everyone.
    function announceNight(res) {
        if (res.peek) {
            var g = refs.ww
            toPlayer(res.peek.seer, { k: "peek", text: P.nameOf(roster, res.peek.target) + (res.peek.wolf ? " is a WOLF." : " is not a wolf.") })
        }
    }

    function publishWw() {
        var v = W.publicView(refs.ww)
        v.waiting = refs.ww.phase === "night" ? W.pendingNight(refs.ww).length : W.pendingVotes(refs.ww).length
        broadcast({ k: "ww", view: v })
    }

    function wwNames(ids) { return ids.map(function (id) { return P.nameOf(roster, id) }).join(", ") }

    function wwAnnounce() {
        if (!ww) return ""
        var out = []
        if (ww.lastNight) {
            var n = ww.lastNight
            if (!n.victim) out.push(root.t("Night %1: nobody was taken in the night.", ww.day))
            else if (n.saved) out.push(root.t("Night %1: the wolves attacked, but the healer kept them safe.", ww.day))
            else out.push(root.t("%1 was taken in the night. They were %2.", P.nameOf(roster, n.victim), roleWord(n.victim)))
        }
        if (ww.lastDay && ww.phase === "night") {
            var d = ww.lastDay
            out.push(d.out ? root.t("%1 was voted out. They were %2.", P.nameOf(roster, d.out), roleWord(d.out)) : root.t("The vote was tied. Nobody leaves the village."))
        }
        if (ww.winner) out.push(ww.winner === "wolves" ? root.t("The wolves have taken the village. Wolves win!") : root.t("No wolves are left. The villagers win!"))
        return out.join("\n")
    }
    function roleWord(id) {
        var p = ww.players.filter(function (x) { return x.id === id })[0]
        return p && p.role ? root.t(W.ROLES[p.role]).toLowerCase() : root.t("a mystery")
    }
    function roleText(r) {
        return ({ villager: root.t("Find the wolves. Vote one out each day."),
            wolf: root.t("Each night, pick a villager to take. Keep your pack secret."),
            seer: root.t("Each night, look at one player and learn if they are a wolf."),
            healer: root.t("Each night, protect one player from the wolves.") })[r] || ""
    }
    function wwTargets() {
        if (!ww || ww.winner) return []
        var out = []
        var alive = ww.players.filter(function (p) { return p.alive })
        var me = ww.players.filter(function (p) { return p.id === meId })[0]
        if (!me || !me.alive) return []
        var night = ww.phase === "night"
        var wantsAct = night && myRole && ["wolf", "seer", "healer"].indexOf(myRole) >= 0 && myActed !== ww.day
        var wantsVote = !night && myRole && myVoted !== ww.day
        if (!wantsAct && !wantsVote) return []
        alive.forEach(function (p) {
            if (p.id === meId) return
            if (wantsAct && myRole === "wolf" && myMates.indexOf(p.id) >= 0) return
            out.push(p.id)
        })
        return out
    }
    function wwChoose(target) {
        if (!ww) return
        if (ww.phase === "night") { myActed = ww.day; submit({ k: "act", act: { wolf: "kill", seer: "peek", healer: "heal" }[myRole], target: target }) }
        else { myVoted = ww.day; submit({ k: "vote", target: target }) }
    }

    // ---- Tessera (words) -------------------------------------------------------------------------

    function startWords(ids) {
        var g = T.create(ids, Math.random)
        refs.words = g
        ids.forEach(function (id) { toPlayer(id, { k: "rack", rack: g.rack[id].slice() }) })
        publishWords()
    }
    function publishWords() { broadcast({ k: "words", view: T.publicView(refs.words) }) }

    function playerLeft(id) {
        if (!lan.isHost || !refs.words || refs.words.over) return
        if (refs.words.turn === id) wordsMove(id, { k: "pass" })
    }

    function wordsMove(from, m) {
        var g = refs.words, r
        if (m.k === "play") {
            if (!dictReady) { toPlayer(from, { k: "err", text: "The word list is still loading." }); return }
            r = T.play(g, from, m.tiles, dict)
        } else r = T.pass(g, from)
        if (!r.ok) { toPlayer(from, { k: "err", text: r.error }); return }
        g.order.forEach(function (id) { toPlayer(id, { k: "rack", rack: g.rack[id].slice() }) })
        publishWords()
    }

    function wordsNote() {
        if (!wv) return ""
        if (wv.over) return wv.winner === "tie" ? root.t("The game is over. It is a tie!") : root.t("The game is over. %1 wins!", P.nameOf(roster, wv.winner))
        if (wv.turn === meId) return root.t("Your turn. Tap a letter, then an empty square. Press Play when done.")
        return root.t("%1 is playing.", P.nameOf(roster, wv.turn))
    }
    function tileAt(r, c) {
        for (var i = 0; i < pendingTiles.length; i++) if (pendingTiles[i].r === r && pendingTiles[i].c === c) return i
        return -1
    }
    function boardTap(r, c) {
        if (!wv || wv.over || wv.turn !== meId) { notice = "Wait for your turn."; return }
        var pi = tileAt(r, c)
        if (pi >= 0) {                                     // take a placed tile back
            var t = pendingTiles.slice(); var rem = t.splice(pi, 1)[0]
            var u = usedRack.slice(); u[rem.ri] = false
            pendingTiles = t; usedRack = u; return
        }
        if (wv.board[r * T.SIZE + c]) return
        if (selRack < 0) { notice = "Tap one of your letters first."; return }
        var letter = myRack[selRack]
        pendingTiles = pendingTiles.concat([{ r: r, c: c, l: letter, ri: selRack }])
        var uu = usedRack.slice(); uu[selRack] = true
        usedRack = uu; selRack = -1; notice = ""
    }
    function rackTap(i) {
        if (!wv || wv.over || wv.turn !== meId) { notice = "Wait for your turn."; return }
        if (usedRack[i]) {                                 // give a letter back from the board
            var t = pendingTiles.filter(function (x) { return x.ri !== i })
            var u = usedRack.slice(); u[i] = false
            pendingTiles = t; usedRack = u; return
        }
        selRack = selRack === i ? -1 : i
    }
    function playTiles() {
        if (!pendingTiles.length) { notice = "Place a letter on the board first."; return }
        var tiles = pendingTiles.map(function (t) { return { r: t.r, c: t.c, l: t.l } })
        submit({ k: "play", tiles: tiles })
    }
    function recall() { pendingTiles = []; usedRack = []; selRack = -1 }

    // ---- Co-op sudoku ----------------------------------------------------------------------------

    property int sudokuSel: -1
    function startSudoku() {
        var made = S.generate(40, Math.random)
        refs.sudoku = PS.create(made.puz, made.sol, roster.map(function (r) { return r.id }))
        sudokuSel = -1
        publishSudoku()
    }
    function publishSudoku() { broadcast({ k: "sudoku", view: PS.publicView(refs.sudoku) }) }
    function sudokuMove(from, m) {
        var r = PS.fill(refs.sudoku, from, m.i, m.v)
        if (!r.ok && r.error) { toPlayer(from, { k: "err", text: r.error }); return }
        publishSudoku()
        if (PS.done(refs.sudoku)) toPlayer(from, { k: "err", text: "Solved! Well done, everyone." })
    }
    function sudokuPick(i) {
        if (!sv || sv.puz[i] || sv.grid[i]) return
        sudokuSel = i
    }
    function sudokuPut(v) {
        if (sudokuSel < 0 || !sv) return
        submit({ k: "fill", i: sudokuSel, v: v })
        sudokuSel = -1
    }

    // ---- Quiz night ------------------------------------------------------------------------------

    function startQuiz(ids) {
        refs.quiz = Q.create(ids, quizMode, 10, Math.random)
        publishQuiz()
    }
    function publishQuiz() { broadcast({ k: "quiz", view: Q.publicView(refs.quiz) }) }
    function quizMove(from, m) {
        var st = refs.quiz, r
        if (m.k === "buzz") r = Q.buzz(st, from)
        else if (m.k === "ans") {
            r = Q.answer(st, from, m.c)
            if (r.ok && ((st.mode === "answer" && Object.keys(st.answers).length === st.ids.length) ||
                         (st.mode === "buzz" && st.buzzed && st.answers[st.buzzed] !== undefined))) Q.reveal(st)
        } else if (m.k === "reveal" && from === "host") Q.reveal(st)
        else if (m.k === "next" && from === "host") { if (st.phase === "revealed") Q.next(st) }
        if (r && !r.ok) { toPlayer(from, { k: "err", text: r.error }); return }
        publishQuiz()
    }

    // ---- screens ---------------------------------------------------------------------------------

    AppHeader {
        id: hd
        title: root.t("Party nearby")
        note: pn.stage === "hub" ? "" : pn.stage === "lobby" ? (pn.isHost ? root.t("HOST") : root.t("AT THE TABLE")) : pn.stage === "name" ? "" : pn.stage === "browse" ? root.t("FIND A TABLE") : ""
    }

    Text {
        id: note
        anchors.top: hd.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
        width: 800; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold; color: pn.notice.indexOf("Solved") === 0 ? root.green : "black"
        // notice stays English (it also arrives from other tablets, and "Solved" picks the colour); translated here.
        // t: "Moonfall needs at least 4 players."  // t: "Tessera needs at least 2 players."
        // t: "The word list is still loading. Try again in a moment."  // t: "The word list is still loading."
        // t: "Could not open a table. Check the Wi-Fi."  // t: "Joining…"  // t: "Wait for your turn."
        // t: "Tap one of your letters first."  // t: "Place a letter on the board first."  // t: "Solved! Well done, everyone."
        // lan.cpp disconnect reasons:
        // t: "The host closed the game."  // t: "Couldn't connect: %1"  // t: "That game is full."
        // t: "That's a different game."  // t: "The host removed you from the game."
        text: root.t(pn.notice)
        visible: pn.notice !== ""
    }

    // Name entry
    Column {
        visible: pn.stage === "name"
        anchors.top: hd.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 26
        Text { width: 800; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40)
               text: root.t("What should the other tablets call you?") }
        Text { width: 800; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               text: root.t("Type a name, then press Enter. Each tablet is one player. Everyone must be on the same Wi-Fi.") }
    }
    Rectangle {
        visible: pn.stage === "name"
        anchors.top: hd.bottom; anchors.topMargin: 400; anchors.horizontalCenter: parent.horizontalCenter
        width: 800; height: 100; color: "white"; border.width: 2; border.color: "black"
        Text { anchors.fill: parent; anchors.margins: 16; verticalAlignment: Text.AlignVCenter; elide: Text.ElideLeft
               font.family: root.serif; font.pixelSize: root.fs(48); text: nameKb.text + "|" }
    }
    Keyboard {
        id: nameKb
        visible: pn.stage === "name"
        text: pn.meName
        onEnter: {
            var v = text.trim()
            if (v === "") return
            pn.meName = v
            root.setSetting("party.name", v)
            pn.stage = pn.nextStage
            if (pn.stage === "browse") { lan.browse() }
        }
        onHide: { if (pn.meName !== "") pn.stage = pn.nextStage; else pn.stage = "hub" }
    }

    // Hub
    Column {
        visible: pn.stage === "hub"
        anchors.top: hd.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 30
        Text { width: 800; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.DemiBold
               text: root.t("Play together on several tablets") }
        Text { width: 800; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28)
               text: root.t("Tablets on the same Wi-Fi find each other. One tablet hosts a table; the others join it.") }
        Btn { width: 800; height: 110; label: root.t("Host a table"); filled: true; size: 36
              onClicked: { if (!pn.meName) { pn.nextStage = "hub"; pn.stage = "name"; return }
                           if (!lan.host(pn.meName, 8)) { pn.notice = "Could not open a table. Check the Wi-Fi."; return }
                           pn.game = ""; pn.roster = P.roster(pn.meName, []); pn.stage = "lobby"; pn.notice = "" } }
        Btn { width: 800; height: 110; label: root.t("Join a table"); size: 36
              onClicked: { if (!pn.meName) { pn.nextStage = "browse"; pn.stage = "name"; return }
                           pn.peerPage = 0; pn.stage = "browse"; lan.browse() } }
        Text { width: 800; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"
               text: root.t("Your name: %1   (tap to change it below)", pn.meName || root.t("not set")) }
        Btn { width: 400; height: 80; label: root.t("Change name"); dim: true; size: 28
              onClicked: { pn.nextStage = "hub"; pn.stage = "name" } }
    }

    // Find a table
    Column {
        visible: pn.stage === "browse"
        anchors.top: hd.bottom; anchors.topMargin: 36; anchors.horizontalCenter: parent.horizontalCenter; spacing: 20
        Text { width: 800; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28)
               text: pn.peers.length ? root.t("Tap a table to join it.") : root.t("No tables found yet. Ask the host to press “Host a table”, then search again.") }
        Repeater {
            model: pn.peers.slice(pn.peerPage * 5, pn.peerPage * 5 + 5)
            Btn {
                width: 800; height: 96; size: 30
                label: modelData.players === 1 ? root.t("%1 · 1 player", modelData.name) : root.t("%1 · %2 players", modelData.name, modelData.players)
                onClicked: { pn.notice = "Joining…"; lan.join(modelData.host, modelData.port, pn.meName); pn.stage = "lobby" }
            }
        }
        Row {
            spacing: 20
            Btn { width: 260; label: root.t("‹ Prev"); dim: pn.peerPage === 0; size: 30; onClicked: pn.peerPage = Math.max(0, pn.peerPage - 1) }
            Btn { width: 260; label: root.t("Search again"); size: 30; onClicked: lan.browse() }
            Btn { width: 260; label: root.t("Next ›"); dim: (pn.peerPage + 1) * 5 >= pn.peers.length; size: 30
                  onClicked: if ((pn.peerPage + 1) * 5 < pn.peers.length) pn.peerPage += 1 }
        }
        Btn { width: 800; height: 90; label: root.t("‹ Back"); dim: true; size: 30; onClicked: pn.stage = "hub" }
    }

    // Lobby
    Flickable {
        id: lobby
        visible: pn.stage === "lobby"
        anchors.top: hd.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter
        width: 820; height: 1500; contentHeight: lobbyCol.height; clip: true
        Column {
            id: lobbyCol
            width: 820; spacing: 22
            Text { width: 820; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
                   text: pn.isHost ? root.t("Players at your table. Pick a game to start it.") : (lan.connected ? root.t("You have joined. Waiting for the host to pick a game.") : root.t("Joining the table…")) }
            Text { font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: "#777"; text: root.t("PLAYERS") }
            Repeater {
                model: pn.roster
                Text { width: 820; font.family: root.serif; font.pixelSize: root.fs(40); text: modelData.id === pn.meId ? root.t("• %1  (you)", modelData.name) : "• " + modelData.name }
            }
            Item { width: 1; height: 14 }
            Column {
                visible: pn.isHost; width: 820; spacing: 18
                Btn { width: 820; height: 120; label: root.t("Moonfall · hidden roles (4+ players)"); size: 30; onClicked: pn.startGame("ww") }
                Text { width: 820; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#555"
                       text: root.t("Villagers find the wolves by voting each day. The Seer looks at one player each night, the Healer protects one.") }
                Btn { width: 820; height: 120; label: root.t("Tessera · word tiles (2+ players)"); size: 30; onClicked: pn.startGame("words") }
                Text { width: 820; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#555"
                       text: root.t("A shared board and a private rack of letters for each tablet. Words are checked against a word list.") }
                Btn { width: 820; height: 120; label: root.t("Co-op sudoku (any number)"); size: 30; onClicked: pn.startGame("sudoku") }
                Text { width: 820; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#555"
                       text: root.t("Everyone fills in one puzzle together. Every correct square counts for the tablet that placed it.") }
                Btn { width: 820; height: 120; label: root.t("Quiz night (any number)"); size: 30; onClicked: pn.startGame("quiz") }
                Btn { width: 820; height: 90; dim: true; size: 28
                      label: pn.quizMode === "answer" ? root.t("Quiz style: everyone answers (tap to change)") : root.t("Quiz style: first to buzz answers (tap to change)")
                      onClicked: pn.quizMode = pn.quizMode === "answer" ? "buzz" : "answer" }
                Btn { width: 820; height: 100; label: root.t("Close the table"); dim: true; size: 30; onClicked: pn.closeTable() }
            }
            Column {
                visible: !pn.isHost; width: 820; spacing: 18
                Btn { width: 820; height: 100; label: root.t("Leave the table"); dim: true; size: 30; onClicked: pn.closeTable() }
            }
        }
    }

    // Moonfall screen
    Flickable {
        id: wwView
        visible: pn.stage === "ww" && pn.ww !== null
        anchors.top: hd.bottom; anchors.topMargin: 20; anchors.horizontalCenter: parent.horizontalCenter
        width: 820; height: 1500; contentHeight: wwCol.height; clip: true
        Column {
            id: wwCol
            width: 820; spacing: 20
            Text { width: 820; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
                   text: pn.ww ? (pn.ww.phase === "night" ? root.t("Night %1", pn.ww.day) : root.t("Day %1", pn.ww.day)) : "" }
            Text { width: 820; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(28); text: pn.wwAnnounce() }
            Text { visible: pn.ww && !pn.ww.winner; width: 820; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#444"
                   text: !pn.ww ? "" : pn.ww.phase === "night" ? (pn.ww.waiting ? (pn.ww.waiting === 1 ? root.t("Waiting for 1 secret choice in the dark…") : root.t("Waiting for %1 secret choices in the dark…", pn.ww.waiting)) : root.t("Everyone has chosen.")) : (pn.ww.waiting ? root.t("Vote for who should leave: %1 still to vote.", pn.ww.waiting) : root.t("Votes are in.")) }
            // my card
            Rectangle {
                visible: pn.myRole !== null
                width: 820; height: cardCol.height + 36; radius: 14; border.width: 3; border.color: "black"
                Column {
                    id: cardCol; x: 18; y: 18; width: 784; spacing: 14
                    Caps { text: root.t("YOUR CARD") }
                    Text { visible: !pn.showRole; font.family: root.sans; font.pixelSize: root.fs(28); text: root.t("Only you should look at this.") }
                    Btn { visible: !pn.showRole; width: 360; height: 90; size: 30; label: root.t("Show my card"); onClicked: pn.showRole = true }
                    Text { visible: pn.showRole; width: 784; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.DemiBold
                           text: pn.myRole ? root.t("You are a %1.", root.t(W.ROLES[pn.myRole])) : "" }
                    Text { visible: pn.showRole; width: 784; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); text: pn.roleText(pn.myRole) }
                    Text { visible: pn.showRole && pn.myMates.length > 0; width: 784; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: root.accent
                           text: root.t("The other wolves: %1", pn.wwNames(pn.myMates)) }
                    Text { visible: pn.showRole && pn.myPeek !== ""; width: 784; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: root.blue
                           // t: "%1 is a WOLF."  // t: "%1 is not a wolf."
                           text: root.t("You looked: %1", root.t(pn.myPeek)) }
                    Btn { visible: pn.showRole; width: 360; height: 90; size: 30; dim: true; label: root.t("Hide my card"); onClicked: pn.showRole = false }
                }
            }
            // choices
            Text { visible: pn.wwTargets().length > 0; width: 820; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Bold
                   text: pn.ww && pn.ww.phase === "night" ? root.t("Choose someone:") : root.t("Vote for someone to leave:") }
            Repeater {
                model: pn.ww ? pn.wwTargets() : []
                Btn { width: 820; height: 96; size: 32; label: P.nameOf(pn.roster, modelData); onClicked: pn.wwChoose(modelData) }
            }
            Text { font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: "#777"; text: root.t("AT THE TABLE") }
            Repeater {
                model: pn.ww ? pn.ww.players : []
                Text { width: 820; font.family: root.sans; font.pixelSize: root.fs(30); color: modelData.alive ? "black" : "#888"
                       text: modelData.alive ? P.nameOf(pn.roster, modelData.id) : root.t("%1  — out, was a %2", P.nameOf(pn.roster, modelData.id), root.t(W.ROLES[modelData.role]).toLowerCase()) }
            }
            Btn { visible: pn.isHost && pn.ww && !pn.ww.winner; width: 820; height: 96; size: 30; dim: true
                  label: pn.ww && pn.ww.phase === "night" ? root.t("Dawn now (the rest choose nothing)") : root.t("Count the votes now")
                  onClicked: submit({ k: "force" }) }
            Btn { visible: pn.isHost && pn.ww && pn.ww.winner; width: 820; height: 100; label: root.t("Back to the lobby"); onClicked: pn.backToLobby() }
            Btn { visible: pn.ww && pn.ww.winner && !pn.isHost; width: 820; height: 100; dim: true; label: root.t("Stay at the table"); onClicked: pn.stage = "lobby" }
        }
    }

    // Tessera screen
    Item {
        id: wordsView
        visible: pn.stage === "words" && pn.wv !== null
        anchors.top: hd.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; height: 1500
        Text { id: wScore; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold
               text: pn.wv ? pn.wv.order.map(function (id) { return P.nameOf(pn.roster, id) + " " + pn.wv.scores[id] }).join("   ·   ") + "   ·   " + root.t("bag %1", pn.wv.bagLeft) : "" }
        Text { id: wNote; anchors.top: wScore.bottom; anchors.topMargin: 8; width: 800; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
               font.family: root.sans; font.pixelSize: root.fs(26); color: pn.wv && pn.wv.turn === pn.meId ? root.blue : "black"; text: pn.wordsNote() }
        Item {
            id: wBoard
            anchors.top: wNote.bottom; anchors.topMargin: 12; x: 24; width: 810; height: 810
            Repeater {
                model: 225
                Rectangle {
                    id: cell
                    readonly property int r: Math.floor(index / 15)
                    readonly property int c: index % 15
                    readonly property string placed: pn.wv ? pn.wv.board[index] : ""
                    readonly property int pend: pn.pendingTiles.length ? pn.tileAt(r, c) : -1
                    readonly property string mine: pend >= 0 ? pn.pendingTiles[pend].l : ""
                    readonly property var pm: T.premium(r, c)
                    x: c * 54; y: r * 54; width: 53; height: 53
                    color: (placed || mine) ? "white" : (pm.w === 3 ? "#f5d6d2" : pm.w === 2 ? "#fbf0d0" : pm.l === 2 ? "#d6eedc" : "#f6f6f6")
                    border.width: (placed || mine) ? 3 : 1; border.color: (placed || mine) ? "black" : "#bbb"
                    Text {
                        anchors.centerIn: parent; font.weight: Font.Bold
                        text: placed ? placed.toUpperCase() : mine ? mine.toUpperCase() : (cell.r === 7 && cell.c === 7 ? "★" : (cell.pm.w === 3 ? "3×" : cell.pm.w === 2 ? "2×" : cell.pm.l === 2 ? "L2" : ""))
                        font.pixelSize: root.fs(placed || mine ? 34 : 18); color: placed || mine ? "black" : "#777"
                        font.family: placed || mine ? root.sans : "DejaVu Sans"
                    }
                    MouseArea { anchors.fill: parent; onClicked: pn.boardTap(cell.r, cell.c) }
                }
            }
        }
        Row {
            id: rackRow
            anchors.top: wBoard.bottom; anchors.topMargin: 22; anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
            Repeater {
                model: pn.myRack.length
                Rectangle {
                    readonly property bool used: pn.usedRack[index] === true
                    width: 100; height: 100; radius: 12
                    color: used ? "#eee" : "white"; border.width: pn.selRack === index ? 6 : 3; border.color: used ? "#aaa" : "black"
                    Text { anchors.centerIn: parent; font.family: root.sans; font.pixelSize: root.fs(52); font.weight: Font.Bold
                           color: parent.used ? "#aaa" : "black"; text: pn.myRack[index].toUpperCase() }
                    MouseArea { anchors.fill: parent; onClicked: pn.rackTap(index) }
                }
            }
        }
        Row {
            anchors.top: rackRow.bottom; anchors.topMargin: 26; anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Btn { width: 260; height: 96; label: root.t("Play"); filled: true; size: 34; onClicked: pn.playTiles() }
            Btn { width: 220; height: 96; label: root.t("Recall"); size: 30; onClicked: pn.recall() }
            Btn { width: 220; height: 96; label: root.t("Pass"); dim: true; size: 30; onClicked: pn.submit({ k: "pass" }) }
        }
        Text { anchors.top: rackRow.bottom; anchors.topMargin: 150; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
               font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"
               text: pn.wv && pn.wv.lastPlay && pn.wv.lastPlay.words ? (pn.wv.lastPlay.passed ? root.t("The last player passed.") : root.t("Last play: %1 for %2", pn.wv.lastPlay.words.join(", ").toUpperCase(), pn.wv.lastPlay.score)) : "" }
        Btn { visible: pn.isHost && pn.wv && pn.wv.over; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: 820; height: 96; label: root.t("Back to the lobby"); onClicked: pn.backToLobby() }
    }

    // Co-op sudoku screen
    Item {
        id: sudokuView
        visible: pn.stage === "sudoku" && pn.sv !== null
        anchors.top: hd.bottom; anchors.topMargin: 6; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; height: 1500
        Text { id: sScore; width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold
               text: pn.sv ? (pn.sv.done ? root.t("Solved!") + " " : "") + pn.sv.order.map(function (id) { return P.nameOf(pn.roster, id) + " " + pn.sv.scores[id] }).join("   ·   ") : "" }
        Text { id: sNote; anchors.top: sScore.bottom; anchors.topMargin: 6; width: 800; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
               font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"
               text: pn.sudokuSel >= 0 ? root.t("Square %1, %2: tap a number below.", Math.floor(pn.sudokuSel / 9) + 1, pn.sudokuSel % 9 + 1) : root.t("Tap an empty square, then a number. Blue numbers are yours.") }
        Grid {
            id: sGrid
            anchors.top: sNote.bottom; anchors.topMargin: 14; x: 24; columns: 9; spacing: 0
            Repeater {
                model: 81
                Rectangle {
                    readonly property bool given: pn.sv ? pn.sv.puz[index] !== 0 : false
                    readonly property int val: pn.sv ? pn.sv.grid[index] : 0
                    readonly property bool mineCell: pn.sv ? (pn.sv.owner[index] === pn.meId) : false
                    width: 90; height: 90
                    color: index === pn.sudokuSel ? "#fbe8bf" : "white"
                    border.width: 1; border.color: "#888"
                    Text { anchors.centerIn: parent; font.family: root.sans; font.pixelSize: root.fs(52); font.weight: parent.given ? Font.Bold : Font.Normal
                           color: parent.given ? "black" : (parent.mineCell ? root.blue : "#222"); text: parent.val ? parent.val : "" }
                    MouseArea { anchors.fill: parent; onClicked: pn.sudokuPick(index) }
                }
            }
        }
        Item {
            x: sGrid.x; y: sGrid.y; width: 810; height: 810
            Repeater { model: 4
                Rectangle { x: index * 270 - (index === 3 ? 3 : (index === 0 ? 0 : 1)); y: 0; width: 3; height: 810; color: "black" } }
            Repeater { model: 4
                Rectangle { y: index * 270 - (index === 3 ? 3 : (index === 0 ? 0 : 1)); x: 0; width: 810; height: 3; color: "black" } }
        }
        Grid {
            anchors.top: sGrid.bottom; anchors.topMargin: 18; anchors.horizontalCenter: parent.horizontalCenter; columns: 5; spacing: 12
            Repeater {
                model: 9
                Btn { width: 150; height: 96; size: 44; label: String(index + 1); onClicked: pn.sudokuPut(index + 1) }
            }
            Btn { width: 150; height: 96; size: 30; dim: true; label: root.t("Back"); onClicked: pn.stage = "lobby" }
        }
    }

    // Quiz screen
    Flickable {
        id: quizView
        visible: pn.stage === "quiz" && pn.qv !== null
        anchors.top: hd.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter
        width: 820; height: 1500; contentHeight: quizCol.height; clip: true
        Column {
            id: quizCol
            width: 820; spacing: 22
            Text { width: 820; font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold; font.letterSpacing: 3; color: "#777"
                   text: pn.qv ? (pn.qv.over ? root.t("QUIZ OVER") : pn.qv.mode === "buzz" ? root.t("QUESTION %1 OF %2 · BUZZ IN", pn.qv.n + 1, pn.qv.total) : root.t("QUESTION %1 OF %2", pn.qv.n + 1, pn.qv.total)) : "" }
            Text { width: 820; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.DemiBold
                   text: pn.qv && pn.qv.question ? pn.qv.question.q : (pn.qv && pn.qv.over ? root.t("Thanks for playing!") : "") }
            Text { width: 820; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#444"
                   text: !pn.qv ? "" : pn.qv.phase === "revealed" && pn.qv.last ? root.t("Right answer: %1.", pn.qv.question.opts[pn.qv.last.answer]) + " " + pn.qvGainText()
                         : pn.qv.mode === "buzz" && pn.qv.buzzed ? root.t("%1 buzzed in first.", P.nameOf(pn.roster, pn.qv.buzzed)) : "" }
            Repeater {
                model: pn.qv && pn.qv.question && !pn.qv.over ? pn.qv.question.opts : []
                Btn {
                    width: 820; height: 100; size: 32
                    label: String.fromCharCode(65 + index) + ".  " + modelData
                    filled: pn.qv.phase === "revealed" && pn.qv.last && pn.qv.last.answer === index
                    dim: pn.qv.phase === "revealed" && !(pn.qv.last && pn.qv.last.answer === index)
                    onClicked: {
                        if (pn.qv.phase !== "asking") return
                        if (pn.qv.mode === "buzz" && pn.qv.buzzed !== pn.meId) return
                        pn.submit({ k: "ans", c: index })
                    }
                }
            }
            Btn { visible: pn.qv && !pn.qv.over && pn.qv.mode === "buzz" && pn.qv.phase === "asking" && !pn.qv.buzzed
                  width: 820; height: 130; filled: true; size: 42; label: root.t("BUZZ IN"); onClicked: pn.submit({ k: "buzz" }) }
            Text { visible: pn.qv && pn.qv.phase === "asking"; width: 820; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"
                   text: pn.qv ? root.t("Answered so far: %1 of %2", pn.qv.answered.length, pn.roster.length) : "" }
            Text { font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 3; color: "#777"; text: root.t("SCOREBOARD") }
            Repeater {
                model: pn.qv ? Object.keys(pn.qv.scores).map(function (id) { return { id: id, score: pn.qv.scores[id] } }).sort(function (a, b) { return b.score - a.score }) : []
                Text { width: 820; font.family: root.sans; font.pixelSize: root.fs(30); text: P.nameOf(pn.roster, modelData.id) + "   " + modelData.score }
            }
            Btn { visible: pn.isHost && pn.qv && pn.qv.phase === "asking" && !pn.qv.over; width: 820; height: 100; dim: true; size: 30; label: root.t("Reveal the answer now"); onClicked: pn.submit({ k: "reveal" }) }
            Btn { visible: pn.isHost && pn.qv && pn.qv.phase === "revealed" && !pn.qv.over; width: 820; height: 100; label: root.t("Next question"); filled: true; size: 32; onClicked: pn.submit({ k: "next" }) }
            Btn { visible: pn.isHost && pn.qv && pn.qv.over; width: 820; height: 100; label: root.t("Back to the lobby"); onClicked: pn.backToLobby() }
        }
    }

    function qvGainText() {
        if (!qv || !qv.last) return ""
        var gain = qv.last.gain, parts = []
        Object.keys(gain).forEach(function (id) { parts.push(P.nameOf(roster, id) + " " + (gain[id] > 0 ? "+" : "") + gain[id]) })
        return parts.length ? parts.join(", ") + "." : root.t("No points this time.")
    }
}

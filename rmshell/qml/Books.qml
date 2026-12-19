import QtQuick
import Rmshell 1.0
import "BooksLib.js" as B
import "DictLib.js" as DL
import "BookClubLib.js" as BC
Item {
    id: bk
    property string mode: "lib"          // lib | results | reader | words (saved words) | together (read together)
    // ── read together (LanLink: one tablet turns the pages, friends with the same book follow) ──
    property var hostsHere: []           // friends reading the current book: [{name, host, port}]
    property bool following: false
    onModeChanged: if (mode !== "together" && !lan.isHost && !following && !lan.connected) lan.stop()
    property string syncNote: ""
    LanLink {
        id: lan; game: BC.GAME
        onPeersChanged: bk.hostsHere = BC.peersFor(lan.peers, bk.cur ? bk.cur.title : "")
        onMessage: function(from, data) { bk.onSync(data) }
        onDisconnected: function(why) { bk.following = false; bk.syncNote = why ? root.t("Connection closed: %1.", why) : root.t("Connection closed.") }
    }
    // ── dictionary (WordNet, dict/<xy>.json loaded on demand) ──
    property var shards: ({})            // shard name -> headword table (or {} when it failed)
    property string lookWord: ""         // word on the definition card ("" = card hidden)
    property string lookHead: ""         // headword that was found (differs for inflections)
    property var lookSenses: []
    property string lookState: ""        // loading | found | none
    property bool lookMore: false        // showing every sense, two at a time
    property int lookPage: 0
    property bool lookOn: false          // tap a word to look it up (otherwise press and hold)
    property string flashMsg: ""
    property var saved: []               // [{w, senses, book, fc}]
    property int savedPage: 0
    property int lookTicket: 0
    readonly property int savedPages: Math.max(1, Math.ceil(saved.length / 5))
    readonly property var savedRows: saved.slice(savedPage * 5, savedPage * 5 + 5)
    property bool typing: false          // keyboard open for a search
    property var lib: []                 // downloaded books: {id,title,author,pages,page,v}
    property int libPage: 0
    property var results: []             // catalogue entries on screen
    property string rlabel: ""
    property string rstatus: ""          // "" | loading | empty | error | cached
    property int rpage: 0
    property int ticket: 0
    property string dl: ""               // "" | downloading | opening | error
    property var cur: null               // library entry being read
    property var pages: []
    property int pg: 0
    readonly property int pageChars: 1200
    readonly property int libPages: Math.max(1, Math.ceil(lib.length / 5))
    readonly property int rpages: Math.max(1, Math.ceil(results.length / 5))
    readonly property var libRows: lib.slice(libPage * 5, libPage * 5 + 5)
    readonly property var resRows: results.slice(rpage * 5, rpage * 5 + 5)

    Component.onCompleted: {
        var qi = String(root.page).indexOf("#search=")
        if (qi >= 0) Qt.callLater(function() { fetchList(B.searchUrl(String(root.page).slice(qi + 8)), "books_search", root.t("Search: %1", String(root.page).slice(qi + 8))) })
        try { var a = JSON.parse(sys.readData("books_lib") || "[]"); lib = Array.isArray(a) ? a : [] } catch (e) { lib = [] }
        try { var w = JSON.parse(sys.readData("books_words") || "[]"); saved = Array.isArray(w) ? w : [] } catch (e) { saved = [] }
    }

    // ── dictionary lookup ──
    function loadShard(name, done) {
        if (shards.hasOwnProperty(name)) { done(); return }
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            var t = {}
            if ((x.status === 200 || x.status === 0) && x.responseText) { try { t = JSON.parse(x.responseText) } catch (e) { t = {} } }
            var s = shards; s[name] = t; shards = s
            done()
        }
        x.open("GET", Qt.resolvedUrl("dict/" + name + ".json")); x.send()
    }
    function loadList(names, done) {
        if (!names.length) { done(); return }
        loadShard(names[0], function() { loadList(names.slice(1), done) })
    }
    function getEntry(w) { var t = shards[DL.shardOf(w)]; return t ? t[w] : undefined }
    // Load every shard a lookup can touch (the candidates, then the base forms they point to).
    function gather(w, done) {
        loadList(DL.shardsFor(w), function() {
            var extra = []
            DL.candidates(w).forEach(function(c) {
                var e = getEntry(c)
                if (typeof e === "string") { var s = DL.shardOf(e); if (!shards.hasOwnProperty(s) && extra.indexOf(s) < 0) extra.push(s) }
            })
            loadList(extra, done)
        })
    }
    function lookupWord(raw) {
        var w = DL.normalize(raw)
        if (!w) return
        var my = ++lookTicket
        lookWord = w; lookHead = w; lookSenses = []; lookState = "loading"; lookMore = false; lookPage = 0; flashMsg = ""
        gather(w, function() {
            if (my !== lookTicket) return
            var r = DL.lookup(w, getEntry)
            lookHead = r ? r.word : w
            lookSenses = r ? r.senses : []
            lookState = r ? "found" : "none"
        })
    }
    function lookAt(x, y) {
        var w = DL.wordAt(body.text, body.positionAt(x, y))
        if (w) lookupWord(w)
    }
    function closeCard() { lookWord = ""; lookTicket++; flashMsg = "" }
    function isSaved(w) { for (var i = 0; i < saved.length; i++) if (saved[i].w === w) return true; return false }
    function savedEntry(w) { for (var i = 0; i < saved.length; i++) if (saved[i].w === w) return saved[i]; return null }
    function saveWords() { sys.writeData("books_words", JSON.stringify(saved)) }
    function toggleSave() {
        if (!lookWord || lookState !== "found") return
        if (isSaved(lookWord)) { saved = saved.filter(function(e) { return e.w !== lookWord }); savedPage = Math.min(savedPage, Math.max(0, Math.ceil(saved.length / 5) - 1)); flashMsg = root.t("Removed from saved words") }
        else {
            var senses = lookSenses.slice(0, 8).map(function(s) { return [s[0], s[1], []] })
            saved = [{ w: lookWord, senses: senses, book: cur ? cur.title : "", fc: false }].concat(saved)
            flashMsg = root.t("Saved")
        }
        saveWords()
    }
    // Copies the word into the Flashcards app's own store ("u" cards, the same shape its editor writes).
    function addToFlashcards() {
        if (!lookWord || lookState !== "found") return
        var o = {}
        try { o = JSON.parse(sys.readData("flashcards") || "{}") || {} } catch (e) { o = {} }
        var cards = Array.isArray(o.u) ? o.u : []
        for (var i = 0; i < cards.length; i++) if (cards[i].f === lookWord) { flashMsg = root.t("Already in your flashcards"); return }
        var n = o.n || 1
        cards = cards.concat([{ k: "u" + n, f: lookWord, b: DL.flashBack(lookSenses) }])
        o.u = cards; o.n = n + 1
        sys.writeData("flashcards", JSON.stringify(o))
        var s = savedEntry(lookWord)
        if (s) { s.fc = true; saved = saved.slice(); saveWords() }
        flashMsg = root.t("Added to your flashcards")
    }
    function openSaved(e) {
        lookWord = e.w; lookHead = e.w; lookSenses = e.senses || []; lookState = "found"
        lookMore = false; lookPage = 0; flashMsg = ""; mode = "reader"
    }
    function cardText() {
        if (lookState === "loading") return root.t("Looking it up…")
        if (lookState === "none") return root.t("This word is not in the dictionary. Check the spelling, or it may be a name.")
        if (!lookSenses || !lookSenses.length) return ""
        if (!lookMore) {
            var s = lookSenses[0]
            return DL.posName(s[0]) + ": " + s[1] + (s[2] && s[2].length ? "\n“" + s[2][0] + "”" : "")
                 + (lookSenses.length > 1 ? "\n\n" + root.t("%1 meanings. Tap More to see them all.", lookSenses.length) : "")
        }
        return DL.sensePage(lookSenses, lookPage, 2).map(function(s) {
            return s.n + ". " + s.pos + ": " + s.def + (s.ex ? "\n   “" + s.ex + "”" : "")
        }).join("\n\n")
    }
    function saveLib() { sys.writeData("books_lib", JSON.stringify(lib)) }
    function libEntry(id) {
        for (var i = 0; i < lib.length; i++) if (lib[i].id === id) return lib[i];
        return null
    }
    function readCache(key) {
        try { var c = JSON.parse(sys.readData(key) || "null"); return c && c.items ? c : null } catch (e) { return null }
    }

    // ── catalogue (Gutenberg OPDS) ──
    function fetchList(url, key, label) {
        var my = ++ticket
        mode = "results"; rlabel = label; results = []; rpage = 0; rstatus = "loading"
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || my !== ticket) return
            var items = null
            if (x.status === 200) {
                try { items = B.summarizeOpds(x.responseText) } catch (e) { items = null }
            }
            if (items) {
                sys.writeData(key, JSON.stringify({ label: label, items: items }))
                results = items; rstatus = items.length ? "" : "empty"
            } else {
                var c = readCache(key)
                if (c) { results = c.items; rlabel = c.label; rstatus = "cached" } else rstatus = "error"
            }
        }
        x.open("GET", url); x.send()
    }
    function search() {
        var q = kb.text.trim()
        typing = false
        if (q) fetchList(B.searchUrl(q), "books_search", root.t("Search: %1", q))
    }
    function popular() { fetchList(B.POPULAR_URL, "books_popular", root.t("Most downloaded")) }

    // ── download and store a book as plain text ──
    function download(b) {
        if (dl === "downloading") return
        dl = "downloading"
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status !== 200) { dl = "error"; return }
            var text = B.clean(x.responseText)
            if (text.length < 500) { dl = "error"; return }
            sys.writeData("book_" + b.id, text)
            dl = "opening"
            Qt.callLater(function() {
                var entry = { id: b.id, title: b.title, author: b.author, pages: B.paginate(text, pageChars).length, page: 0, v: B.PAGEV }
                var rest = lib.filter(function(e) { return e.id !== b.id })
                rest.unshift(entry)
                lib = rest; saveLib(); dl = ""
                if (mode === "results") openBook(entry)
            })
        }
        x.open("GET", b.url); x.send()
    }
    function openBook(e) {
        dl = "opening"
        Qt.callLater(function() {
            var t = sys.readData("book_" + e.id)
            if (!t) { dl = "error"; return }
            var ps = B.paginate(t, pageChars), p = e.page || 0
            if (e.v !== B.PAGEV) {           // older pagination: map the saved page onto the new page count
                p = e.pages > 1 ? Math.round(p / (e.pages - 1) * (ps.length - 1)) : 0
                var ne = { id: e.id, title: e.title, author: e.author, pages: ps.length, page: p, v: B.PAGEV }
                lib = lib.map(function(x) { return x.id === e.id ? ne : x }); saveLib(); e = ne
            }
            cur = e; pages = ps
            pg = Math.max(0, Math.min(ps.length - 1, p))
            dl = ""; mode = "reader"
        })
    }
    Connections { target: root; function onPageTurn(d) { if (bk.mode === "reader") bk.turn(d) } }   // page turners and keyboards (Main.qml)
    function turn(d) {
        if (!cur) return
        pg = Math.max(0, Math.min(pages.length - 1, pg + d))
        var a = lib.slice()
        for (var i = 0; i < a.length; i++) if (a[i].id === cur.id) a[i] = { id: a[i].id, title: a[i].title, author: a[i].author, pages: a[i].pages, page: pg, v: a[i].v }
        lib = a; saveLib()
        if (lan.isHost) lan.send(BC.pageMessage(cur.title, pg, pages.length))
    }

    // ── read together ──
    function hostBook() {
        if (!cur) return
        lan.info = cur.title
        if (lan.host("Reading: " + cur.title, 8)) { following = false; syncNote = root.t("Hosting. Friends reading this book can join from here, and follow your page turns.") }
        else syncNote = root.t("Could not start. Check that the tablet is on Wi-Fi.")
    }
    function stopSharing() { lan.stop(); following = false; syncNote = "" }
    function browseBooks() { lan.browse(); hostsHere = BC.peersFor(lan.peers, cur ? cur.title : ""); syncNote = hostsHere.length ? "" : root.t("No friends reading this book nearby yet. Ask them to tap Host this book.") }
    function joinPeer(p) {
        if (!cur) return
        lan.info = cur.title
        lan.join(p.host, p.port, "Reader")
        following = true; syncNote = root.t("Joining %1…", p.name)
    }
    // Friends' tablets: follow the host's page, when they have this book with the same pagination.
    function onSync(data) {
        if (lan.isHost || !following) return
        var e = BC.findByTitle(lib, data ? data.title : "")
        if (!e) { syncNote = data ? root.t("The host is reading %1. It is not in your library.", data.title) : root.t("The host is reading a book. It is not in your library."); return }
        if (!cur || cur.id !== e.id) openBook(e)
        var target = BC.followTarget(data, cur.title, pages.length)
        if (target < 0) { syncNote = root.t("Your copy has a different length, so pages do not match."); return }
        turn(target - pg)
        syncNote = root.t("Following the host.")
    }
    function removeBook() {
        if (!cur) return
        sys.writeData("book_" + cur.id, "")
        lib = lib.filter(function(e) { return e.id !== cur.id })
        libPage = Math.min(libPage, Math.max(0, Math.ceil(lib.length / 5) - 1))
        saveLib(); cur = null; pages = []; mode = "lib"
    }

    AppHeader { id: hd; title: root.t("Books")
        note: bk.mode === "reader" && bk.cur ? root.t("PAGE %1 / %2", bk.pg + 1, bk.pages.length)
              : bk.mode === "results" ? "PROJECT GUTENBERG" : bk.mode === "together" ? root.t("READ TOGETHER") : bk.mode === "words" ? (bk.saved.length === 1 ? root.t("1 SAVED WORD") : root.t("%1 SAVED WORDS", bk.saved.length)) : (bk.lib.length === 1 ? root.t("1 BOOK OFFLINE") : root.t("%1 BOOKS OFFLINE", bk.lib.length)) }

    // ── library ──
    Item {
        anchors.fill: parent; visible: bk.mode === "lib" && !bk.typing
        Row {
            id: libBar; y: hd.height + 14; anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Btn { width: 418; height: 90; size: 30; label: root.t("Find a book"); onClicked: bk.typing = true }
            Btn { width: 418; height: 90; size: 30; label: root.t("Popular"); onClicked: bk.popular() }
        }
        Serif { visible: bk.lib.length === 0; anchors.top: libBar.bottom; anchors.topMargin: 60
                anchors.horizontalCenter: parent.horizontalCenter; width: 700; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; color: "#666"
                text: root.t("No books downloaded yet.\n\nTap Find a book or Popular, then tap a title to download it. Books you download are kept on the tablet for offline reading.") }
        Column {
            anchors.top: libBar.bottom; anchors.topMargin: 20; width: 858
            Repeater {
                model: bk.libRows
                Item {
                    width: 858; height: 124
                    readonly property var e: modelData
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Column { x: 40; anchors.verticalCenter: parent.verticalCenter; width: 600; spacing: 4
                        Serif { text: parent.parent.e.title; width: parent.width; elide: Text.ElideRight; font.pixelSize: root.fs(38); font.weight: Font.DemiBold }
                        Caps { text: parent.parent.e.author.toUpperCase(); color: "#555"; font.pixelSize: root.fs(18); font.letterSpacing: 2; width: parent.width; elide: Text.ElideRight } }
                    Caps { anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter; color: root.blue; font.pixelSize: root.fs(18)
                           text: root.t("p. %1 / %2", parent.e.page + 1, parent.e.pages) }
                    MouseArea { anchors.fill: parent; onClicked: bk.openBook(parent.e) }
                }
            }
        }
        Text { visible: bk.dl === "error"; anchors.bottom: libNav.top; anchors.bottomMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
               font.family: root.sans; font.pixelSize: root.fs(24); color: root.accent; text: root.t("Could not download that book. Check the connection and try again.") }
        Caps { id: libCount; anchors.bottom: libNav.top; anchors.bottomMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; color: "#777"; font.pixelSize: root.fs(18)
               visible: bk.dl !== "error"; text: root.t("PAGE %1 / %2", bk.libPage + 1, bk.libPages) }
        Row {
            id: libNav; anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
            Btn { width: 260; label: root.t("‹ Prev"); dim: bk.libPage === 0; onClicked: bk.libPage = Math.max(0, bk.libPage - 1) }
            Btn { width: 260; label: root.t("Next ›"); dim: bk.libPage >= bk.libPages - 1; onClicked: bk.libPage = Math.min(bk.libPages - 1, bk.libPage + 1) }
        }
    }

    // ── search entry ──
    Item {
        anchors.fill: parent; visible: bk.typing
        Serif { id: prompt; y: hd.height + 30; anchors.horizontalCenter: parent.horizontalCenter; width: 780
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: "#555"; font.pixelSize: root.fs(34)
                text: root.t("Type a title or author, then press Enter. Search covers English books on Project Gutenberg.") }
        Text { id: field; anchors.top: prompt.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 780; horizontalAlignment: Text.AlignHCenter
               font.family: root.serif; font.pixelSize: root.fs(56); elide: Text.ElideRight
               text: kb.text.length ? kb.text + "▏" : "…" ; color: kb.text.length ? "black" : "#aaa" }
    }
    Keyboard { id: kb; visible: bk.typing; onEnter: bk.search(); onHide: bk.typing = false }

    // ── results from the catalogue ──
    Item {
        anchors.fill: parent; visible: bk.mode === "results" && !bk.typing
        Btn { id: back; y: hd.height + 14; anchors.left: parent.left; anchors.leftMargin: 30; width: 230; height: 84; label: root.t("‹ Library"); onClicked: bk.mode = "lib" }
        Caps { anchors.left: back.right; anchors.leftMargin: 24; anchors.right: parent.right; anchors.rightMargin: 30; anchors.verticalCenter: back.verticalCenter
               elide: Text.ElideRight; color: "#666"; font.pixelSize: root.fs(20); text: bk.rlabel + (bk.rstatus === "cached" ? "  ·  " + root.t("OFFLINE, LAST RESULTS") : "") }
        Serif { visible: bk.rstatus === "loading" || bk.rstatus === "empty" || bk.rstatus === "error"; anchors.top: back.bottom; anchors.topMargin: 70
                anchors.horizontalCenter: parent.horizontalCenter; width: 720; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; color: "#666"
                text: bk.rstatus === "loading" ? root.t("Searching Project Gutenberg…") : bk.rstatus === "empty" ? root.t("Nothing found. Try another title or author.") : root.t("Could not reach Project Gutenberg, and nothing is cached yet.") }
        Column {
            anchors.top: back.bottom; anchors.topMargin: 20; width: 858
            Repeater {
                model: bk.resRows
                Item {
                    width: 858; height: 124
                    readonly property var b: modelData
                    readonly property var have: bk.libEntry(modelData.id)
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Column { x: 40; anchors.verticalCenter: parent.verticalCenter; width: 580; spacing: 4
                        Serif { text: parent.parent.b.title; width: parent.width; elide: Text.ElideRight; font.pixelSize: root.fs(36); font.weight: Font.DemiBold }
                        Caps { text: parent.parent.b.author.toUpperCase(); color: "#555"; font.pixelSize: root.fs(18); font.letterSpacing: 2; width: parent.width; elide: Text.ElideRight } }
                    Caps { anchors.right: parent.right; anchors.rightMargin: 40; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(18)
                           color: parent.have ? root.blue : "black"; text: parent.have ? root.t("IN LIBRARY ›") : root.t("DOWNLOAD ›") }
                    MouseArea { anchors.fill: parent; onClicked: parent.have ? bk.openBook(parent.have) : bk.download(parent.b) }
                }
            }
        }
        Text { visible: bk.dl !== ""; anchors.bottom: rNav.top; anchors.bottomMargin: 14; anchors.horizontalCenter: parent.horizontalCenter
               font.family: root.sans; font.pixelSize: root.fs(24); color: bk.dl === "error" ? root.accent : "#333"
               text: bk.dl === "error" ? root.t("Download failed. Check the connection and try again.") : bk.dl === "opening" ? root.t("Opening…") : root.t("Downloading… this can take a moment for long books.") }
        Row {
            id: rNav; anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
            Btn { width: 260; label: root.t("‹ Prev"); dim: bk.rpage === 0; onClicked: bk.rpage = Math.max(0, bk.rpage - 1) }
            Caps { width: 200; horizontalAlignment: Text.AlignHCenter; height: 84; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: root.fs(18)
                   text: (bk.rpage + 1) + " / " + bk.rpages }
            Btn { width: 260; label: root.t("Next ›"); dim: bk.rpage >= bk.rpages - 1; onClicked: bk.rpage = Math.min(bk.rpages - 1, bk.rpage + 1) }
        }
    }

    // ── reader ──
    Item {
        anchors.fill: parent; visible: bk.mode === "reader" && bk.cur !== null
        Btn { id: rback; y: hd.height + 14; anchors.left: parent.left; anchors.leftMargin: 30; width: 230; height: 84; label: root.t("‹ Library"); onClicked: bk.mode = "lib" }
        Btn { id: rrm; y: hd.height + 14; anchors.right: parent.right; anchors.rightMargin: 30; width: 200; height: 84; label: root.t("Remove"); dim: true; onClicked: bk.removeBook() }
        Column {
            anchors.left: rback.right; anchors.leftMargin: 24; anchors.right: rrm.left; anchors.rightMargin: 24
            anchors.verticalCenter: rback.verticalCenter
            Serif { width: parent.width; elide: Text.ElideRight; font.pixelSize: root.fs(34); font.weight: Font.DemiBold; text: bk.cur ? bk.cur.title : "" }
            Caps { width: parent.width; elide: Text.ElideRight; color: "#555"; font.pixelSize: root.fs(18); font.letterSpacing: 2; text: bk.cur ? bk.cur.author.toUpperCase() : "" }
        }
        Row {
            id: rtool; anchors.top: rback.bottom; anchors.topMargin: 14; anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Btn { width: 274; height: 76; size: 24; filled: bk.lookOn
                  label: bk.lookOn ? root.t("Look up: tap") : root.t("Look up: hold")
                  onClicked: bk.lookOn = !bk.lookOn }
            Btn { width: 274; height: 76; size: 24; label: root.t("Saved (%1)", bk.saved.length); onClicked: bk.mode = "words" }
            Btn { width: 274; height: 76; size: 24; label: root.t("Read together"); filled: bk.following || lan.isHost
                  onClicked: { bk.syncNote = ""; bk.mode = "together" } }
        }
        Text {
            id: body
            anchors.top: rtool.bottom; anchors.topMargin: 16; anchors.left: parent.left; anchors.leftMargin: 40
            anchors.right: parent.right; anchors.rightMargin: 40; anchors.bottom: rnav.top; anchors.bottomMargin: 18
            clip: true; wrapMode: Text.WordWrap; color: "black"
            font.family: root.serif; font.pixelSize: root.fs(30)
            lineHeightMode: Text.FixedHeight; lineHeight: 42
            text: bk.pages.length ? bk.pages[bk.pg] : ""
        }
        // Press and hold a word (or tap, in "tap a word" mode) to look it up.
        MouseArea {
            anchors.fill: body
            onPressAndHold: function(m) { if (!bk.lookOn) bk.lookAt(m.x, m.y) }
            onClicked: function(m) { if (bk.lookOn) bk.lookAt(m.x, m.y) }
        }
        // Definition card, over the bottom of the page.
        Rectangle {
            id: lookCard
            visible: bk.lookWord !== ""
            anchors.left: parent.left; anchors.leftMargin: 20; anchors.right: parent.right; anchors.rightMargin: 20
            anchors.bottom: rnav.top; anchors.bottomMargin: 12; height: 540
            color: "white"; border.color: "black"; border.width: 3; radius: 14
            Serif { id: lkWord; x: 26; y: 18; width: parent.width - 52; elide: Text.ElideRight
                    font.pixelSize: root.fs(44); font.weight: Font.DemiBold; text: bk.lookHead || bk.lookWord }
            MouseArea { anchors.fill: parent }   // swallow taps on the card itself
            Caps { id: lkPos; x: 26; anchors.top: lkWord.bottom; anchors.topMargin: 2; color: bk.flashMsg !== "" ? root.blue : "#666"; font.pixelSize: root.fs(18)
                   text: bk.flashMsg !== "" ? bk.flashMsg.toUpperCase()
                       : bk.lookState === "found" ? (bk.lookHead !== bk.lookWord ? root.t("FORM OF %1", bk.lookHead.toUpperCase()) + "  ·  " : "") + "WORDNET" + (bk.lookSenses.length ? " · " + (bk.lookSenses.length === 1 ? root.t("1 MEANING") : root.t("%1 MEANINGS", bk.lookSenses.length)) : "") : "" }
            Serif { id: lkText; x: 26; anchors.top: lkPos.bottom; anchors.topMargin: 14; width: parent.width - 52; height: 250
                    wrapMode: Text.WordWrap; clip: true; font.pixelSize: root.fs(30); lineHeightMode: Text.FixedHeight; lineHeight: 38
                    color: bk.lookState === "found" ? "black" : "#555"; text: bk.cardText() }
            Row {
                id: lkPages; visible: bk.lookMore && bk.lookSenses.length > 2
                anchors.bottom: lkButtons.top; anchors.bottomMargin: 12; anchors.horizontalCenter: parent.horizontalCenter; spacing: 16
                Btn { width: 200; height: 70; size: 24; label: root.t("‹ Prev"); dim: bk.lookPage === 0; onClicked: bk.lookPage = Math.max(0, bk.lookPage - 1) }
                Caps { width: 150; height: 70; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: "#666"; font.pixelSize: root.fs(20)
                       text: (bk.lookPage + 1) + " / " + DL.pageCount(bk.lookSenses, 2) }
                Btn { width: 200; height: 70; size: 24; label: root.t("Next ›"); dim: bk.lookPage >= DL.pageCount(bk.lookSenses, 2) - 1
                      onClicked: bk.lookPage = Math.min(DL.pageCount(bk.lookSenses, 2) - 1, bk.lookPage + 1) }
            }
            Row {
                id: lkButtons
                anchors.bottom: parent.bottom; anchors.bottomMargin: 16; anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
                Btn { width: 186; height: 80; size: 24; label: bk.lookMore ? root.t("Less") : root.t("More"); dim: bk.lookState !== "found" || bk.lookSenses.length < 2
                      onClicked: { bk.lookMore = !bk.lookMore; bk.lookPage = 0 } }
                Btn { width: 186; height: 80; size: 24; label: bk.isSaved(bk.lookWord) ? root.t("Saved") : root.t("Save word"); filled: bk.isSaved(bk.lookWord)
                      dim: bk.lookState !== "found"; onClicked: bk.toggleSave() }
                Btn { width: 186; height: 80; size: 24; label: root.t("Flashcard"); dim: bk.lookState !== "found"; onClicked: bk.addToFlashcards() }
                Btn { width: 186; height: 80; size: 24; label: root.t("Close"); onClicked: bk.closeCard() }
            }
        }
        Row {
            id: rnav; anchors.bottom: parent.bottom; anchors.bottomMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
            Btn { width: 140; height: 84; size: 28; label: "«10"; dim: bk.pg === 0; onClicked: bk.turn(-10) }
            Btn { width: 190; height: 84; size: 28; label: root.t("‹ Prev"); dim: bk.pg === 0; onClicked: bk.turn(-1) }
            Caps { width: 150; horizontalAlignment: Text.AlignHCenter; height: 84; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: root.fs(18)
                   text: bk.pages.length ? root.t("%1% READ", Math.round((bk.pg + 1) / bk.pages.length * 100)) : "" }
            Btn { width: 190; height: 84; size: 28; label: root.t("Next ›"); dim: bk.pg >= bk.pages.length - 1; onClicked: bk.turn(1) }
            Btn { width: 140; height: 84; size: 28; label: "10»"; dim: bk.pg >= bk.pages.length - 1; onClicked: bk.turn(10) }
        }
    }

    // ── read together ──
    Item {
        anchors.fill: parent; visible: bk.mode === "together" && bk.cur !== null
        Btn { id: tback; y: hd.height + 14; anchors.left: parent.left; anchors.leftMargin: 30; width: 230; height: 84; label: root.t("‹ Book")
              onClicked: bk.mode = "reader" }
        Serif { id: tintro; anchors.top: tback.bottom; anchors.topMargin: 30; anchors.left: parent.left; anchors.leftMargin: 40; anchors.right: parent.right; anchors.rightMargin: 40
                wrapMode: Text.WordWrap; font.pixelSize: root.fs(32); lineHeightMode: Text.FixedHeight; lineHeight: 42
                text: "<b>" + (bk.cur ? bk.cur.title : "") + "</b><br>" + root.t("Read this book with friends on tablets nearby. One tablet turns the pages; the others follow.") }
        Btn { id: thost; anchors.top: tintro.bottom; anchors.topMargin: 36; anchors.horizontalCenter: parent.horizontalCenter; width: 620; height: 96; size: 30
              filled: lan.isHost; label: lan.isHost ? root.t("Stop hosting") : root.t("I turn the pages (host)")
              onClicked: lan.isHost ? bk.stopSharing() : bk.hostBook() }
        Btn { id: tfind; anchors.top: thost.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; width: 620; height: 96; size: 30
              label: root.t("Find friends reading this"); dim: lan.isHost || lan.connected; onClicked: bk.browseBooks() }
        Column {
            id: tlist; anchors.top: tfind.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; width: 780
            Repeater {
                model: bk.hostsHere
                Item {
                    width: 780; height: 100
                    readonly property var p: modelData
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Serif { x: 10; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: root.fs(34); text: parent.p.name }
                    Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 200; height: 80; size: 28; label: root.t("Follow")
                          onClicked: bk.joinPeer(parent.p) }
                }
            }
        }
        Serif { anchors.top: tlist.bottom; anchors.topMargin: 24; anchors.horizontalCenter: parent.horizontalCenter; width: 780; horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap; color: root.blue; font.pixelSize: root.fs(30); text: bk.syncNote }
        Btn { anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; width: 320; height: 90; size: 28
              visible: bk.following || lan.connected || lan.isHost; label: lan.isHost ? root.t("Stop hosting") : root.t("Leave the group"); dim: true; onClicked: bk.stopSharing() }
        Serif { anchors.bottom: parent.bottom; anchors.bottomMargin: 150; anchors.horizontalCenter: parent.horizontalCenter; width: 760
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: "#666"; font.pixelSize: root.fs(26)
                text: root.t("Both tablets need the same book, with the same title and edition, and the same Wi-Fi. Pages turn on the host tablet; followers see the same page.") }
    }

    // ── saved words ──
    Item {
        anchors.fill: parent; visible: bk.mode === "words"
        Btn { id: wback; y: hd.height + 14; anchors.left: parent.left; anchors.leftMargin: 30; width: 230; height: 84; label: root.t("‹ Book")
              onClicked: bk.mode = "reader" }
        Serif { id: wtitle; anchors.top: wback.bottom; anchors.topMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; width: 780
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: "#555"; font.pixelSize: root.fs(32)
                text: bk.saved.length ? root.t("Words you looked up. Tap one to see its meaning again.") : root.t("No saved words yet.\n\nWhile reading, press and hold a word (or turn on Look up: tap a word), then tap Save word.") }
        Column {
            anchors.top: wtitle.bottom; anchors.topMargin: 24; width: 858
            Repeater {
                model: bk.savedRows
                Item {
                    width: 858; height: 124
                    readonly property var e: modelData
                    Rectangle { width: parent.width; height: 1; color: "#ccc" }
                    Column { x: 40; anchors.verticalCenter: parent.verticalCenter; width: 760; spacing: 4
                        Serif { text: parent.parent.e.w; width: parent.width; elide: Text.ElideRight; font.pixelSize: root.fs(38); font.weight: Font.DemiBold }
                        Caps { text: (parent.parent.e.senses && parent.parent.e.senses.length ? DL.headline(parent.parent.e.senses) : "")
                                     + (parent.parent.e.fc ? "  ·  " + root.t("IN FLASHCARDS") : "")
                               width: parent.width; elide: Text.ElideRight; color: "#666"; font.pixelSize: root.fs(18) } }
                    MouseArea { anchors.fill: parent; onClicked: bk.openSaved(parent.e) }
                }
            }
        }
        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter; spacing: 22
            Btn { width: 260; label: root.t("‹ Prev"); dim: bk.savedPage === 0; onClicked: bk.savedPage = Math.max(0, bk.savedPage - 1) }
            Caps { width: 200; horizontalAlignment: Text.AlignHCenter; height: 84; verticalAlignment: Text.AlignVCenter; color: "#777"; font.pixelSize: root.fs(18)
                   text: (bk.savedPage + 1) + " / " + bk.savedPages }
            Btn { width: 260; label: root.t("Next ›"); dim: bk.savedPage >= bk.savedPages - 1; onClicked: bk.savedPage = Math.min(bk.savedPages - 1, bk.savedPage + 1) }
        }
    }
}

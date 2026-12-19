import QtQuick
import "DictLib.js" as DL
// EpubReader: read the EPUBs that live in the stock reMarkable library without
// leaving OpenMove. Listing, unzipping and text extraction happen in the
// epub-fetch daemon (the QML cannot unzip or walk directories); PDFs are handed
// to KOReader because the launcher has no PDF renderer.
Item {
    id: er
    readonly property int pageW: root.width - 96
    readonly property int pageH: root.height - 96
    property string mode: "lib"          // lib | read | pdf
    property var allDocs: []
    property var hiddenKeys: []        // rows hidden by tapping Hide (kept across restarts)
    function saveHidden() { sys.writeData("epub_hidden", JSON.stringify(hiddenKeys)) }
    function loadHidden() {
        try { var a = JSON.parse(sys.readData("epub_hidden") || "[]"); hiddenKeys = Array.isArray(a) ? a : [] } catch (e) { hiddenKeys = [] }
    }
    readonly property var docs: allDocs.filter(function (d) { return hiddenKeys.indexOf(d.nkey) < 0 })
    property int libPage: 0
    readonly property int perPage: 10
    readonly property int libPages: Math.max(1, Math.ceil(docs.length / perPage))
    property string title: ""
    property var pages: []
    property int pageNo: 0
    property int reqSeq: 0
    property int pendingSeq: 0
    property string pendingTitle: ""
    property string statusMsg: ""
    property string pdfName: ""

    property string bookCover: ""      // cover of the opened book, shown full size first
    property bool coverPage: false    // typography
    property string rawText: ""
    property int fontSize: 26
    property int margin: 0
    property int alignIx: 0              // 0 left, 1 justify, 2 right
    property bool controlsOn: true      // tap the page to hide/show every button
    property real lineH: 1.05           // line spacing
    property bool boldText: false       // heavier strokes read better on e-ink
    // per-book memory: font, size, margins, spacing, bold, alignment and page
    property string bookPath: ""
    property var bookStates: ({})
    property bool applying: false
    property bool landscape: false
    onLandscapeChanged: repaginate()
    property int pendingPage: 0
    // dictionary
    property var shards: ({})
    property bool dictOn: false
    property string lookWord: ""
    property string lookHead: ""
    property var lookSenses: []
    property string lookState: ""
    property int lookPage: 0
    property int lookTicket: 0
    readonly property int lookPages: Math.max(1, Math.ceil((lookSenses || []).length / 2))
    property int fontIx: 0
    readonly property var fontChoices: {
        var all = ["", "FreeSerif", "Bookerly", "Literata", "Lora", "Atkinson Hyperlegible", "EB Garamond", "JetBrains Mono", "CommitMono", "JMH Typewriter", "Amazon Ember", "IBM Plex Sans", "Lexend", "Libre Baskerville", "Playfair Display", "Source Serif 4", "Inter"]
        var out = []
        for (var i = 0; i < all.length; i++) if (all[i] === "" || (typeof fonts !== "undefined" && fonts.families.indexOf(all[i]) >= 0)) out.push(all[i])
        return out
    }
    readonly property string fontName: fontIx < fontChoices.length && fontChoices[fontIx] !== "" ? fontChoices[fontIx] : root.serif
    function cycleFont() { fontIx = (fontIx + 1) % Math.max(1, fontChoices.length) }
    function setSize(n) { fontSize = Math.max(16, Math.min(48, n)); repaginate() }
    function setMargin(n) { margin = Math.max(0, Math.min(320, n)); repaginate() }
    function repaginate() {
        if (!rawText.length) return
        var anchor = 0
        for (var i = 0; i < pageNo && i < pages.length; i++) anchor += pages[i].length + 1
        pages = paginate(rawText)
        var acc = 0, np = 0
        for (var j = 0; j < pages.length; j++) { if (acc + pages[j].length >= anchor) { np = j; break } acc += pages[j].length + 1 }
        pageNo = Math.min(np, pages.length - 1)
    }
    function stepPage(d) {
        var n = landscape ? 2 : 1
        pageNo = Math.max(0, Math.min(pages.length - 1, pageNo + d * n))
    }

    function requestLib(keepHidden) {
        if (!keepHidden) { hiddenKeys = []; saveHidden() }
        reqSeq++
        sys.writeData("epub-ctl", "lib\n" + reqSeq)
        statusMsg = root.t("Reading the library...")
    }
    function openDoc(d) {
        if (d.type === "pdf") { pdfName = d.name; mode = "pdf"; return }
        bookCover = d.cover || ""
        coverPage = bookCover !== ""
        bookPath = d.path
        applyBookState()
        reqSeq++
        pendingSeq = reqSeq
        pendingTitle = d.name
        title = d.name
        pages = []
        pageNo = 0
        statusMsg = root.t("Extracting...")
        sys.writeData("epub-ctl", "open " + d.path + "\n" + reqSeq)
        mode = "read"
    }
    function parseLib(l) {
        var out = []
        l.split("\n").forEach(function (row) {
            if (!row) return
            var p = row.split("|")
            if (p.length >= 3 && p[0] === "epub") out.push({ type: p[0], name: p[1], path: p[2], pages: parseInt(p[3]) || 0, cover: p[4] || "" })
        })
        // collapse duplicates (the same book synced under slightly different names)
        function normName(n) {
            return n.toLowerCase().replace(/\([^)]*\)/g, " ").replace(/\b9[0-9]{12}\b/g, " ")
                    .replace(/[^a-z0-9]+/g, " ").trim()
        }
        var seen = {}, uni = []
        for (var i = 0; i < out.length; i++) {
            var e = out[i], key = normName(e.name)
            if (seen[key] !== undefined) { uni[seen[key]].copies++; continue }
            e.copies = 1
            e.nkey = key
            seen[key] = uni.length
            uni.push(e)
        }
        allDocs = uni
        statusMsg = ""
    }
    function loadStates() {
        try { var s = JSON.parse(sys.readData("epub_state") || "{}"); bookStates = s && typeof s === "object" ? s : {} } catch (e) { bookStates = {} }
    }
    function persist() {
        if (applying || !bookPath) return
        var m = bookStates
        m[bookPath] = { font: fontIx, size: fontSize, margin: margin, lineH: lineH, bold: boldText, align: alignIx, page: pageNo }
        bookStates = m
        sys.writeData("epub_state", JSON.stringify(bookStates))
    }
    onPageNoChanged: persist()
    onLineHChanged: persist()
    onBoldTextChanged: persist()
    onAlignIxChanged: persist()
    onFontSizeChanged: persist()
    onMarginChanged: persist()
    onFontIxChanged: persist()
    function applyBookState() {
        applying = true
        var s = bookStates[bookPath]
        fontIx = s && s.font !== undefined ? s.font : 0
        fontSize = s && s.size ? s.size : 26
        margin = s && s.margin !== undefined ? s.margin : 0
        lineH = s && s.lineH ? s.lineH : 1.05
        boldText = s ? !!s.bold : false
        alignIx = s ? (s.align || 0) : 0
        pendingPage = s && s.page ? s.page : 0
        applying = false
    }
    // ---- dictionary lookup (WordNet shards, as in the Books app) ----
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
        lookWord = w; lookHead = w; lookSenses = []; lookState = "loading"; lookPage = 0
        gather(w, function() {
            if (my !== lookTicket) return
            var r = DL.lookup(w, getEntry)
            lookHead = r ? r.word : w
            lookSenses = r ? r.senses : []
            lookState = r ? "found" : "none"
        })
    }
    function lookAt(x, y) {
        var t = rtxt, xx = x
        if (landscape) { if (x >= rstage.width / 2) { t = rtxt2; xx = x - rstage.width / 2 } }
        var tx = xx - margin
        if (tx < 0 || tx > t.width || !t.text) return
        var w = DL.wordAt(t.text, t.positionAt(tx, y - 84))
        if (w) lookupWord(w)
    }
    function closeCard() { lookWord = ""; lookTicket++ }
    function paginate(txt) {
        var out = []
        var sw = landscape ? pageH : pageW
        var colW = (landscape ? sw / 2 : sw) - 2 * margin
        var th = (landscape ? pageW : pageH) - 84 - 156
        var per = Math.max(200, Math.round(colW / (fontSize * 0.55)) * Math.max(1, Math.round(th / (fontSize * 1.35))))
        var s = txt
        while (s.length > per) {
            var cut = s.lastIndexOf("\n", per)
            if (cut < per * 0.5) cut = s.lastIndexOf(" ", per)
            if (cut < per * 0.5) cut = per
            out.push(s.substring(0, cut))
            s = s.substring(cut + 1)
        }
        if (s.length) out.push(s)
        return out
    }
    function poll() {
        if (mode === "lib") {
            var l = sys.readData("epub-lib")
            if (l && l.length && docs.length === 0) parseLib(l)
            return
        }
        if (mode !== "read" || pendingSeq === 0) return
        var r = sys.readData("epub-result") || ""
        var lines = r.split("\n")
        if (parseInt(lines[0]) !== pendingSeq) return
        title = lines[1] || pendingTitle
        var n = parseInt(lines[2]) || 0
        var txt = ""
        for (var i = 1; i <= n; i++) txt += (sys.readData("epub-r" + i) || "") + "\n"
        rawText = txt
        pages = paginate(txt)
        pageNo = Math.min(pendingPage, Math.max(0, pages.length - 1))
        pendingSeq = 0
        statusMsg = ""
    }
    Component.onCompleted: { loadStates(); loadHidden(); requestLib(true) }
    Timer { interval: 1500; repeat: true; running: true; onTriggered: er.poll() }

    // header
    Btn { id: bk; x: 16; y: 8; width: 200; height: 64; size: 26; label: mode === "lib" ? root.backLabel("apps") : root.t("‹ Library")
          visible: er.mode !== "read"
          onClicked: if (mode === "lib") root.go(root.backTo("apps")); else { mode = "lib"; pendingSeq = 0 } }
    Text { id: ttl; x: 232; y: 4; width: 420; elide: Text.ElideRight; text: mode === "lib" ? root.t("Stock Library") : title
           visible: er.mode !== "read"
           font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.Bold }
    Caps { id: sub; x: 232; y: 50; text: statusMsg !== "" ? statusMsg : root.t("%1 DOCUMENTS", docs.length) + " · EPUB"
           visible: er.mode !== "read"
           color: root.blue; font.weight: Font.Bold }

    // library list
    Column {
        visible: mode === "lib"
        x: 0; y: 84; width: 858; spacing: 4
        Repeater {
            model: er.docs.slice(er.libPage * er.perPage, (er.libPage + 1) * er.perPage)
            Rectangle {
                width: 858; height: 104; radius: 12; border.width: 2; border.color: "#d0d0d0"; color: "white"
                MouseArea { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.right: hideBtn.left; onClicked: er.openDoc(modelData) }
                Image {
                    x: 12; y: 8; width: 56; height: 88
                    source: modelData.cover !== "" ? "file://" + modelData.cover : ""
                    fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true
                }
                Serif { x: 84; y: 10; width: 660; elide: Text.ElideRight; text: modelData.name; font.pixelSize: root.fs(30); font.weight: Font.DemiBold }
                Caps { x: 84; y: 62; text: "EPUB" + (modelData.pages > 0 ? " · " + root.t("%1 PAGES", modelData.pages) : "") + (modelData.copies > 1 ? " · ×" + modelData.copies : "") + " · " + root.t("TAP TO READ"); color: "#777" }
                Text { anchors.right: hideBtn.left; anchors.rightMargin: 20; anchors.verticalCenter: parent.verticalCenter
                       text: "\u203a"; font.family: root.sans; font.pixelSize: root.fs(50) }
                Btn { id: hideBtn; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
                      width: 100; height: 64; size: 24; label: root.t("Hide")
                      onClicked: { er.hiddenKeys = er.hiddenKeys.concat([modelData.nkey]); er.saveHidden() } }
            }
        }
    }
    Row {
        visible: mode === "lib"
        y: 1500; spacing: 14
        Btn { width: 170; height: 84; size: 30; label: "\u2039"; dim: er.libPage <= 0; onClicked: if (er.libPage > 0) er.libPage-- }
        Text { anchors.verticalCenter: parent.verticalCenter; width: 150; horizontalAlignment: Text.AlignHCenter
               text: (er.libPage + 1) + " / " + er.libPages; font.family: root.sans; font.pixelSize: root.fs(30) }
        Btn { width: 170; height: 84; size: 30; label: "\u203a"; dim: er.libPage >= er.libPages - 1; onClicked: if (er.libPage < er.libPages - 1) er.libPage++ }
        Btn { width: 190; height: 84; size: 30; label: root.t("Refresh"); onClicked: er.requestLib() }
    }

    // ---- reader (portrait, or rotated landscape with two pages) ----
    Item {
        id: rstage
        visible: mode === "read"
        width: er.landscape ? er.pageH : er.pageW
        height: er.landscape ? er.pageW : er.pageH
        rotation: er.landscape ? 90 : 0
        transformOrigin: Item.TopLeft
        x: er.landscape ? er.pageW : 0

        Btn { id: rbk; x: 16; y: 8; width: 190; height: 60; size: 24; label: root.t("‹ Library")
              visible: er.controlsOn
              onClicked: { er.mode = "lib"; er.pendingSeq = 0 } }
        Text { id: rttl; x: 220; y: 2; width: rstage.width - 240; elide: Text.ElideRight; text: er.title
               visible: er.controlsOn
               font.family: root.sans; font.pixelSize: root.fs(32); font.weight: Font.Bold }

        // full-screen cover before the text
        Item {
            visible: er.coverPage
            x: 0; y: 84; width: rstage.width; height: rstage.height - 84
            Image {
                anchors.fill: parent
                source: er.bookCover !== "" ? "file://" + er.bookCover : ""
                fillMode: Image.PreserveAspectFit; asynchronous: true; cache: true
            }
            Rectangle {
                anchors.bottom: parent.bottom; width: parent.width; height: 88; color: "white"; opacity: 0.92
                Serif { x: 16; width: rstage.width - 200; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                        text: er.title; font.pixelSize: root.fs(32); font.weight: Font.Bold }
                Caps { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter
                       text: root.t("TAP TO READ"); color: "#777" }
            }
            MouseArea { anchors.fill: parent; onClicked: er.coverPage = false }
        }

        // the text: one column, or two side by side in landscape
        Text {
            id: rtxt
            visible: !er.coverPage
            x: er.margin; y: 84; width: (er.landscape ? rstage.width / 2 : rstage.width) - 2 * er.margin
            height: rstage.height - 84 - 156
            text: er.pages.length ? er.pages[er.pageNo] : ""
            font.family: er.fontName; font.pixelSize: root.fs(er.fontSize); font.weight: er.boldText ? Font.Bold : Font.Normal
            lineHeight: er.lineH; lineHeightMode: Text.ProportionalHeight
            horizontalAlignment: er.alignIx === 1 ? Text.AlignJustify : er.alignIx === 2 ? Text.AlignRight : Text.AlignLeft
            wrapMode: Text.WordWrap
            clip: true
        }
        Text {
            id: rtxt2
            visible: !er.coverPage && er.landscape
            x: rstage.width / 2 + er.margin; y: 84; width: rstage.width / 2 - 2 * er.margin
            height: rstage.height - 84 - 156
            text: er.pages.length > er.pageNo + 1 ? er.pages[er.pageNo + 1] : ""
            font.family: er.fontName; font.pixelSize: root.fs(er.fontSize); font.weight: er.boldText ? Font.Bold : Font.Normal
            lineHeight: er.lineH; lineHeightMode: Text.ProportionalHeight
            horizontalAlignment: er.alignIx === 1 ? Text.AlignJustify : er.alignIx === 2 ? Text.AlignRight : Text.AlignLeft
            wrapMode: Text.WordWrap
            clip: true
        }

        // swipe to turn, tap to hide or look a word up
        MouseArea {
            visible: !er.coverPage
            x: 0; y: 84; width: rstage.width; height: rstage.height - 84 - 156
            property real sx: 0
            property real sy: 0
            onPressed: function (m) { sx = m.x; sy = m.y }
            onReleased: function (m) {
                var dx = m.x - sx, dy = m.y - sy
                if (Math.abs(dx) > 60 && Math.abs(dx) > Math.abs(dy)) er.stepPage(dx < 0 ? 1 : -1)
                else if (Math.abs(dx) < 20 && Math.abs(dy) < 20) {
                    if (er.dictOn) er.lookAt(m.x, m.y)
                    else er.controlsOn = !er.controlsOn
                }
            }
        }

        // typography controls
        Row {
            visible: er.controlsOn && !er.coverPage
            y: rstage.height - 156; spacing: 10
            Btn { width: 130; height: 64; size: 24; label: er.fontName; onClicked: er.cycleFont() }
            Btn { width: 56; height: 64; size: 22; label: "A\u2212"; dim: er.fontSize <= 16; onClicked: er.setSize(er.fontSize - 1) }
            Btn { width: 56; height: 64; size: 22; label: "A+"; dim: er.fontSize >= 48; onClicked: er.setSize(er.fontSize + 1) }
            Btn { width: 56; height: 64; size: 22; label: "\u2195\u2212"; dim: er.lineH <= 0.9; onClicked: er.lineH = Math.max(0.9, er.lineH - 0.05) }
            Btn { width: 56; height: 64; size: 22; label: "\u2195+"; dim: er.lineH >= 1.4; onClicked: er.lineH = Math.min(1.4, er.lineH + 0.05) }
            Btn { width: 56; height: 64; size: 22; label: "\u2194\u2212"; dim: er.margin <= 0; onClicked: er.setMargin(er.margin - 20) }
            Btn { width: 56; height: 64; size: 22; label: "\u2194+"; dim: er.margin >= 320; onClicked: er.setMargin(er.margin + 20) }
            Btn { width: 56; height: 64; size: 24; label: "B"; filled: er.boldText; onClicked: er.boldText = !er.boldText }
            Btn { width: 110; height: 64; size: 22; label: er.alignIx === 1 ? root.t("Justify") : er.alignIx === 2 ? root.t("Right") : root.t("Left"); filled: er.alignIx !== 0; onClicked: er.alignIx = (er.alignIx + 1) % 3 }
        }

        // page nav
        Row {
            visible: er.controlsOn && !er.coverPage
            x: (rstage.width - width) / 2; y: rstage.height - 76; spacing: 12
            Btn { width: 120; height: 70; size: 28; label: "\u2039"; dim: er.pageNo <= 0; onClicked: er.stepPage(-1) }
            Text { anchors.verticalCenter: parent.verticalCenter; width: 130; horizontalAlignment: Text.AlignHCenter
                   text: er.landscape ? (er.pageNo + 1) + "-" + Math.min(er.pageNo + 2, Math.max(1, er.pages.length)) + " / " + Math.max(1, er.pages.length)
                                      : (er.pageNo + 1) + " / " + Math.max(1, er.pages.length)
                   font.family: root.sans; font.pixelSize: root.fs(28) }
            Btn { width: 120; height: 70; size: 28; label: "\u203a"; dim: er.pageNo >= er.pages.length - 1; onClicked: er.stepPage(1) }
            Btn { width: 84; height: 70; size: 22; label: root.t("Dict"); filled: er.dictOn; onClicked: er.dictOn = !er.dictOn }
            Btn { width: 120; height: 70; size: 22; label: er.landscape ? root.t("Portrait") : root.t("Landscape"); onClicked: er.landscape = !er.landscape }
            Btn { width: 84; height: 70; size: 22; label: root.t("Hide"); onClicked: er.controlsOn = false }
        }

        // definition card
        Rectangle {
            visible: er.lookWord !== ""
            x: 16; y: rstage.height - 620; width: rstage.width - 32; height: 460
            color: "white"; border.color: "black"; border.width: 3; radius: 16
            Column {
                x: 24; y: 18; width: parent.width - 48; spacing: 10
                Row {
                    width: parent.width
                    Serif { width: parent.width - 140; elide: Text.ElideRight; text: er.lookHead; font.pixelSize: root.fs(44); font.weight: Font.Bold }
                    Btn { width: 130; height: 60; size: 24; label: root.t("Close"); onClicked: er.closeCard() }
                }
                Caps { text: er.lookState === "found" ? root.t("DEFINITION") : er.lookState === "loading" ? root.t("LOOKING UP...") : root.t("NOT IN THE DICTIONARY"); color: "#777" }
                Repeater {
                    model: DL.sensePage(er.lookSenses, er.lookPage, 2)
                    Text {
                        width: parent.width; wrapMode: Text.WordWrap
                        font.family: root.serif; font.pixelSize: root.fs(26)
                        text: modelData.n + ". " + modelData.pos + ": " + modelData.def + (modelData.ex ? "\n\u201c" + modelData.ex + "\u201d" : "")
                    }
                }
                Row {
                    spacing: 14
                    Btn { width: 120; height: 64; size: 24; label: "\u2039"; dim: er.lookPage <= 0; onClicked: if (er.lookPage > 0) er.lookPage-- }
                    Text { anchors.verticalCenter: parent.verticalCenter; width: 100; horizontalAlignment: Text.AlignHCenter
                           text: (er.lookPage + 1) + " / " + er.lookPages; font.family: root.sans; font.pixelSize: root.fs(24) }
                    Btn { width: 120; height: 64; size: 24; label: "\u203a"; dim: er.lookPage >= er.lookPages - 1; onClicked: if (er.lookPage < er.lookPages - 1) er.lookPage++ }
                }
            }
        }
    }
}

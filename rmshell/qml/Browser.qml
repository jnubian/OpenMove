import QtQuick
import "BrowserLib.js" as B
// Browser: a text-first reader for the web. Pages become plain blocks (headings, paragraphs, lists, links, forms),
// shown one page at a time. No JavaScript, images off by default. The "Full page" engine (cdp, rmshell/cdp.cpp) shows the
// real page, JavaScript and all, as pictures from headless Chromium. See docs/apps.md.
Item {
    id: br
    // ── state ──
    property var store: ({ bookmarks: [], history: [] })
    property var nav: B.newNav()
    property var doc: null                       // the page on screen (null: start page)
    property string view: "start"                // start | page | bookmarks | history | settings
    property bool failed: false                  // the page on screen is an error message
    property string status: ""                   // "" | loading
    property string shownUrl: ""
    property string pending: "push"              // what the page being loaded does to the history: push | reload | back | fwd
    property int wantPg: 0
    property var cache: ({})
    property var cacheKeys: []
    property bool demo: false
    property double t0: 0
    property string demoAddr: ""
    property bool portalActive: false
    property string notice: ""
    property bool typing: false
    property string target: "addr"               // what the keyboard edits: addr | field
    property var editB: null
    property bool showPw: false
    property var sheet: null                     // lng-pressed link { url }
    property var picker: null                    // open select { b }
    property bool menuOpen: false
    property var formVals: ({})                  // formVals[form][fi]
    property var imgFiles: ({})                  // src -> { path, w, h }
    property var pages: [{ start: 0, end: 1, block: 0 }]
    property int pg: 0
    property int anchorBlock: -1
    property int lpg: 0                          // list page (start, bookmarks, history)
    property bool fullMode: false                // the page on screen comes from the Full page engine (Chromium)
    property int fullFrame0: 0                   // cdp.frame when this Full page visit began: older frames are of another page
    property string fullMsg: ""                  // Chromium could not start / crashed
    property bool fullSheet: false               // the "Install Full-page browsing" sheet
    property string fullWant: ""                 // address to open in Full page once it is installed
    property string instText: ""                 // install progress / result
    property var tapAfter: null                  // test hook: tap this {x, y} once the first Full page frame is there
    readonly property int fontSize: Math.max(22, Math.min(46, root.setting("browser.fontSize", 31)))
    readonly property bool reader: root.setting("browser.reader", true)
    readonly property bool images: demo ? true : root.setting("browser.images", false)
    readonly property string engine: root.setting("browser.search", "duckduckgo")
    readonly property int pageH: body.height
    readonly property bool onPage: view === "page" && doc !== null
    readonly property bool onFull: view === "page" && fullMode
    readonly property bool useFull: root.setting("browser.engine", "text") === "full"
    readonly property bool fullShown: onFull ? true : onPage ? false : useFull          // what the Text | Full switch shows
    readonly property bool needsJs: onPage && !fullMode && doc.needsJs === true
    readonly property bool listView: view === "start" || view === "bookmarks" || view === "history"
    readonly property var listItems: view === "history" ? store.history : store.bookmarks
    readonly property int perPage: Math.max(3, Math.floor((body.height - (view === "start" ? 130 : 20)) / 96))
    readonly property int listPages: Math.max(1, Math.ceil(listItems.length / perPage))
    readonly property bool isMarked: (onFull || (doc !== null && !failed)) && B.hasBookmark(store.bookmarks, shownUrl)
    readonly property string addrText: demoAddr !== "" && view === "page" ? demoAddr : B.shortUrl(shownUrl)

    Component.onCompleted: {
        var s = sys.readData("browser")
        store = s ? B.parseStore(s) : B.emptyStore()
        var p = String(root.page), h = p.indexOf("#") >= 0 ? p.split("#")[1] : ""
        if (h === "demo") { demo = true; demoAddr = "example.org/articles/quiet-screens"; var u = Qt.resolvedUrl("browser/demo.html"); browser.loadFile(u, String(u), reader, true, "html") }
        else if (h === "search") { demo = true; demoAddr = "e ink display"; browser.loadFile(Qt.resolvedUrl("browser/search.html"), B.searchUrl("duckduckgo", "e ink display"), reader, false, "search") }
        else if (h === "portal") { demo = true; demoAddr = "wifi.grandexample-hotel.com/login"; browser.loadFile(Qt.resolvedUrl("browser/portal.html"), "http://portal.example/login", reader, false, "html") }
        else if (h.indexOf("go=") === 0) { demo = true; t0 = Date.now(); go(decodeURIComponent(h.slice(3))) }      // test hook: load a real page, no data saved
        else if (h === "probe") { demo = true; t0 = Date.now(); browser.checkPortal(true) }      // test hook: log the Wi-Fi login check result
        else if (h.indexOf("full=") === 0) { demo = true; t0 = Date.now(); Qt.callLater(function () { openFull(decodeURIComponent(h.slice(5))) }) }      // test hook: open a real page in Full page
        else if (h.indexOf("fulltap=") === 0) {                                                                                 // ... and tap at x,y once it has loaded
            demo = true; t0 = Date.now()
            var q = decodeURIComponent(h.slice(8)).split(","), ty = parseInt(q.pop()), tx = parseInt(q.pop())
            tapAfter = { x: tx, y: ty }; Qt.callLater(function () { openFull(q.join(",")) })
        }
        else if (h === "fullsheet") { demo = true; fullSheet = true }
        else if (h === "typing") { demo = true; startAddr() }
        else if (h === "menu") { demo = true; menuOpen = true }
        else if (h === "settings") { demo = true; view = "settings" }
        else if (root.browserGoto === "portal") { root.browserGoto = ""; openPortal() }
        else if (root.browserGoto !== "") { var g = root.browserGoto; root.browserGoto = ""; go(g) }
        if (!demo) browser.checkPortal(false)
    }
    Component.onDestruction: { browser.stop(); cdp.stop() }

    function clone(o) { var r = {}; for (var k in o) r[k] = o[k]; return r }
    function save() { if (!demo) sys.writeData("browser", B.serializeStore(store)) }
    function esc(t) { return String(t).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }

    // ── loading ──
    function cacheKey(url) { return url + (reader ? "|R" : "|W") }
    function putCache(d) {
        var k = cacheKey(d.url), c = cache, ks = cacheKeys.filter(function (x) { return x !== k })
        c[k] = d; ks.push(k)
        while (ks.length > 8) { delete c[ks.shift()] }
        cache = c; cacheKeys = ks
    }
    function open(url, how, eng) {
        const small = /^(gopher|gemini):/i.test(url)          // the small web is text only: never the full-page engine
        if (!small && how === "push" && (eng || (useFull && cdp.installed ? "full" : "text")) === "full") { openFull(url); return }
        if (fullMode) { fullMode = false; cdp.stop() }
        typing = false; menuOpen = false; sheet = null; picker = null
        pending = how; status = "loading"; shownUrl = url
        browser.load(url, reader, images)
    }
    // ── Full page engine ──
    // "Desktop site": these hosts get desktop Chrome and a full-width layout (Discord only shows its login QR code there)
    function hostOf(u) { var m = /^[a-z]+:\/\/([^\/:?#]+)/i.exec(u || ""); return m ? m[1].toLowerCase().replace(/^www\./, "") : "" }
    function desktopSites() { var l = root.setting("browser.desktopSites", null); return l instanceof Array ? l : ["discord.com"] }
    function desktopFor(u) { var h = hostOf(u); return h !== "" && desktopSites().some(function (d) { return h === d || h.slice(-d.length - 1) === "." + d }) }
    function toggleDesktop() {
        var h = hostOf(cdp.url || shownUrl); if (!h) return
        var l = desktopSites().filter(function (d) { return d !== h && h.slice(-d.length - 1) !== "." + d })
        if (!cdp.desktop) l.push(h)
        root.setSetting("browser.desktopSites", l)
        cdp.desktop = !cdp.desktop
        cdp.reload()
    }
    function openFull(url) {
        typing = false; menuOpen = false; sheet = null; picker = null
        if (!cdp.installed) { fullWant = url; fullSheet = true; return }
        browser.stop()
        cdp.setKeepProfile(root.setting("browser.fullKeepProfile", false))
        if (!fullMode) fullFrame0 = cdp.frame
        fullMode = true; fullMsg = ""; failed = false; view = "page"; status = "loading"; shownUrl = url
        cdp.setViewport(858, body.height)
        cdp.desktop = desktopFor(url)
        cdp.navigate(url)
    }
    function leaveFull() {                       // back to the text page we came from, or the start page
        fullMode = false; fullMsg = ""; status = ""; cdp.stop()
        var c = B.navCur(nav)
        if (doc && c) { view = "page"; shownUrl = c.url } else { doc = null; view = "start"; shownUrl = "" }
    }
    function setEngine(e) {
        if (e === "full" && !cdp.installed) { fullWant = view === "page" ? shownUrl : ""; fullSheet = true; return }
        root.setSetting("browser.engine", e)
        if (view === "page" && shownUrl !== "" && !failed && (e === "full") !== fullMode) open(shownUrl, "push", e)
    }
    // messages from C++ (browser.cpp pageFailed, cdp.cpp failed/installProgress/installFinished), shown through root.t:
    // t: "That address doesn't look right."
    // t: "Can't find %1. Check the address, and that Wi-Fi is on."
    // t: "The page took too long to answer (15 seconds)."
    // t: "%1 refused the connection."
    // t: "%1 closed the connection."
    // t: "A secure connection to %1 could not be made."
    // t: "The page keeps redirecting."
    // t: "The page tried to move to an insecure address, so it was stopped."
    // t: "That page doesn't exist (404)."
    // t: "This page needs a login this browser can't give."
    // t: "That page is not allowed (403)."
    // t: "No connection. Is Wi-Fi on?"
    // t: "Couldn't load the page (%1)."
    // t: "That page is too big to show."
    // t: "The site has a problem (error %1). Try again later."
    // t: "The site answered with error %1."
    // t: "That page doesn't exist (51)."
    // t: "The site answered with an error (%1)."
    // t: "This page needs a client certificate, which this browser doesn't have."
    // t: "The site sent an answer this browser doesn't understand."
    // t: "Can't read %1"
    // t: "Full-page browsing is not installed."
    // t: "chromium-run.sh is missing next to the launcher."
    // t: "Chromium did not start in time."
    // t: "The page crashed."
    // t: "No free network port."
    // t: "Could not start Chromium: %1"
    // t: "Chromium has no page to show."
    // t: "Looking for the download..."
    // t: "Downloading %1 of %2 MB"
    // t: "Downloading %1 MB"
    // t: "Unpacking, this takes a minute or two..."
    // t: "Unpacking, this takes a minute or two... %1 s"
    // t: "Full-page browsing is installed."
    // t: "Removing..."
    // t: "Full-page browsing is removed."
    // t: "No Full-page download found for this version of OpenMove. Install by hand: scripts/deploy.sh --chromium <file>."
    // t: "Could not reach GitHub: %1"
    // t: "Could not fetch the checksum: %1"
    // t: "The release has a broken checksum file."
    // t: "Cannot write to %1"
    // t: "Download failed: %1"
    // t: "The download is damaged (checksum mismatch). Nothing was installed. Try again."
    // t: "Could not unpack the download: %1"
    // t: "Chromium is still running, try again in a moment"
    function go(input) {
        var c = B.classify(input, engine)
        if (!c.url) { showError(input, root.t("That doesn't look like a web address or a search.")); return }
        open(c.url, "push")
    }
    function openLink(url, lng) { if (!url) return; if (lng) sheet = { url: url }; else open(url, "push") }
    function openPortal() {
        typing = false; menuOpen = false; portalActive = true; notice = ""
        pending = "push"; status = "loading"; shownUrl = browser.portalUrl !== "" ? browser.portalUrl : "http://connectivitycheck.gstatic.com/generate_204"
        browser.loadPortal(reader)
    }
    function reload() {
        if (fullMode && view === "page") { status = "loading"; cdp.reload(); return }
        if (shownUrl !== "") open(shownUrl, "reload")
    }
    function stopLoading() { browser.stop(); if (fullMode) cdp.stopLoading(); status = "" }
    function showError(url, msg) {
        status = ""; failed = true; view = "page"; shownUrl = url
        setDoc({ title: "", url: url, kind: "error", links: [], forms: [], images: [],
                 blocks: [{ type: "h2", text: root.t("Can't open this page") }, { type: "p", text: esc(root.t(msg)) }, { type: "p", text: "<i>" + esc(url) + "</i>" }] }, 0)
    }
    function setDoc(d, p) {
        formVals = {}
        var fv = {}
        for (var i = 0; i < (d.forms || []).length; i++) fv[i] = B.initialValues(d.forms[i])
        imgFiles = {}
        wantPg = p; doc = d; formVals = fv
        Qt.callLater(recalc)
    }
    function showDoc(d, how, p) {
        failed = false; status = ""; view = "page"; shownUrl = d.url
        if (how === "push") nav = B.navPush(nav, { url: d.url, title: d.title, pg: 0 })
        else nav = B.navSet(nav, { url: d.url, title: d.title })
        setDoc(d, p)
        putCache(d)
        if (!demo && how !== "back" && how !== "fwd") {
            store = { bookmarks: store.bookmarks, history: B.addRecent(store.history, { title: d.search ? B.shortUrl(d.url) : (d.title || d.url), url: d.url }) }
            save()
        }
        if (portalActive && how !== "back" && how !== "fwd") browser.checkPortal(true)
    }
    Connections {
        target: browser
        function onPageReady(d) { if (br.t0 > 0) console.log("[browser] page ready after " + (Date.now() - br.t0) + " ms, " + d.blocks.length + " blocks, " + d.chars + " chars"); br.showDoc(d, br.pending, 0) }
        function onPageFailed(url, msg) { br.showError(url, msg) }
        function onImageReady(src, path, w, h) {
            var m = br.clone(br.imgFiles); m[src] = { path: path, w: w, h: h }; br.imgFiles = m
            Qt.callLater(br.recalc)
        }
        function onPortalChanged() {
            if (br.t0 > 0) console.log("[browser] internet=" + browser.internet + " portalUrl=" + browser.portalUrl + " after " + (Date.now() - br.t0) + " ms")
            if (browser.internet === "online" && br.portalActive) { br.portalActive = false; br.notice = root.t("Connected to the internet") }
            else if (browser.internet === "portal") br.notice = ""
        }
    }
    Connections {
        target: cdp
        function onUrlChanged() { if (br.fullMode && cdp.url !== "" && cdp.url !== "about:blank") br.shownUrl = cdp.url }
        function onLoadingChanged() { if (br.fullMode) br.status = cdp.loading ? "loading" : "" }
        function onLoaded(url, title) {
            if (!br.fullMode) return
            if (br.t0 > 0) console.log("[browser] full page ready after " + (Date.now() - br.t0) + " ms: " + url)
            if (!br.demo) {
                br.store = { bookmarks: br.store.bookmarks, history: B.addRecent(br.store.history, { title: title || url, url: url }) }
                br.save()
            }
            if (br.tapAfter) { var t = br.tapAfter; br.tapAfter = null; cdp.tap(t.x, t.y) }
        }
        function onFailed(msg) { if (br.fullMode) { br.fullMsg = msg; br.status = "" } }
        function onFocusInfo(info) { if (br.fullMode && info.kind) br.startCdpField(info) }
        function onInstallProgress(t) { br.instText = t }
        function onInstallFinished(ok, msg) {
            br.instText = msg
            if (ok && br.fullWant !== "") { var u = br.fullWant; br.fullWant = ""; br.fullSheet = false; br.openFull(u) }
        }
    }
    Connections { target: body; function onHeightChanged() { cdp.setViewport(858, body.height) } }
    Connections { target: br; function onFontSizeChanged() { br.anchorBlock = br.pages[br.pg] ? br.pages[br.pg].block : -1; Qt.callLater(br.recalc) } }
    Connections { target: br; function onPageHChanged() { Qt.callLater(br.recalc) } }

    // ── history ──
    readonly property bool canBack: onFull || (view !== "start" && (view !== "page" || failed || nav.idx >= 0))
    readonly property bool canFwd: onFull ? cdp.canGoForward : view === "page" && !failed ? B.canFwd(nav) : (view === "start" && nav.idx === -1 && nav.stack.length > 0)
    function showEntry(e, how) {
        var d = cache[cacheKey(e.url)]
        if (d) showDoc(d, how, e.pg || 0)
        else { wantPg = e.pg || 0; open(e.url, how) }
    }
    function goBack() {
        if (view !== "page" && view !== "start") { view = doc ? "page" : "start"; return }
        if (status === "loading") { stopLoading(); return }
        if (onFull) { if (cdp.canGoBack) cdp.back(); else leaveFull(); return }
        if (failed) { failed = false; var c = B.navCur(nav); if (c) showEntry(c, "back"); else { doc = null; view = "start" } return }
        if (nav.idx > 0) { nav = B.navBack(nav); showEntry(B.navCur(nav), "back") }
        else if (nav.idx === 0) { nav = { stack: nav.stack, idx: -1 }; doc = null; view = "start"; shownUrl = "" }
    }
    function goFwd() {
        if (onFull) { if (cdp.canGoForward) cdp.forward(); return }
        if (view === "start" && nav.idx === -1 && nav.stack.length > 0) { nav = B.navFwd(nav); showEntry(B.navCur(nav), "fwd"); return }
        if (B.canFwd(nav)) { nav = B.navFwd(nav); showEntry(B.navCur(nav), "fwd") }
    }
    function menuPick(k) {
        menuOpen = false; lpg = 0
        if ((k === "start" || k === "bookmarks" || k === "history" || k === "settings") && status === "loading") stopLoading()
        if (k === "portal") { browser.checkPortal(true); openPortal() }
        else if (k === "desktop") toggleDesktop()
        else if (k === "engine") { if (view === "page" && shownUrl !== "") open(shownUrl, "push", fullMode ? "text" : "full") }
        else if (k === "start") { if (fullMode) { fullMode = false; fullMsg = ""; status = ""; cdp.stop() } nav = { stack: nav.stack, idx: -1 }; doc = null; failed = false; view = "start"; shownUrl = "" }
        else { if (fullMode) { fullMode = false; fullMsg = ""; status = ""; cdp.stop(); if (!doc) shownUrl = "" } view = k }
    }
    function toggleMark() {
        if (onFull) {
            store = { bookmarks: B.toggleBookmark(store.bookmarks, { title: cdp.title || shownUrl, url: shownUrl }), history: store.history }
            save(); return
        }
        if (!doc || failed) return
        store = { bookmarks: B.toggleBookmark(store.bookmarks, { title: doc.search ? B.shortUrl(doc.url) : (doc.title || doc.url), url: shownUrl }), history: store.history }
        save()
    }
    function setReader(v) { root.setSetting("browser.reader", v); if (doc && !failed && doc.kind === "html" && !demo) Qt.callLater(reload) }

    // ── typing ──
    function startAddr() { target = "addr"; editB = null; kb.text = view === "page" && !failed && B.queryOf(shownUrl) !== "" ? B.queryOf(shownUrl) : (view === "start" ? "" : shownUrl); kb.shift = false; kb.caps = false; typing = true }
    function editField(b) {
        target = "field"; editB = b; showPw = false
        var v = formVals[b.form] ? formVals[b.form][b.fi] : ""
        kb.text = v === undefined ? "" : String(v); kb.shift = false; kb.caps = false; typing = true
    }
    function startCdpField(info) {
        target = "cdp"; showPw = false
        editB = { label: info.label || root.t("Text field"), name: info.label, kind: info.type === "password" ? "password" : "text" }
        kb.text = info.value || ""; kb.shift = kb.text === ""; kb.caps = false; typing = true
    }
    function commitTyping(submit) {
        if (target === "addr") { var t = kb.text; typing = false; go(t) }
        else if (target === "cdp") { var v = kb.text; typing = false; cdp.setFocusedText(v, submit === true) }
        else { setField(editB.form, editB.fi, kb.text); typing = false }
    }
    function setField(form, fi, v) {
        var fv = clone(formVals), nf = clone(fv[form])
        nf[fi] = v; fv[form] = nf; formVals = fv
    }
    function toggleCheck(b) { var cur = formVals[b.form] ? formVals[b.form][b.fi] : false; setField(b.form, b.fi, !cur) }
    function pickRadio(b) {
        var fv = clone(formVals); fv[b.form] = B.pickRadio(doc.forms[b.form], formVals[b.form] || {}, b.fi); formVals = fv
    }
    function openPicker(b) { picker = b }
    function submitForm(formIdx, fi) {
        var enc = B.encodeForm(doc.forms[formIdx], formVals[formIdx] || {}, fi)
        typing = false
        if (enc.method === "post") { pending = "push"; status = "loading"; browser.submit(enc.url, enc.body, reader, images) }
        else open(enc.url, "push")
    }

    // ── pages ──
    function recalc() {
        if (!doc) { pages = [{ start: 0, end: 1, block: 0 }]; pg = 0; return }
        var lines = [], n = rep.count
        for (var i = 0; i < n; i++) {
            var it = rep.itemAt(i)
            if (!it || it.height <= 0) continue
            var ls = it.lineList()
            for (var k = 0; k < ls.length; k++) lines.push([it.y + ls[k][0], it.y + ls[k][1], i])
        }
        var p = B.pageBreaks(lines, pageH)
        pages = p
        if (anchorBlock >= 0) {
            var it2 = rep.itemAt(anchorBlock)
            pg = it2 ? B.pageAt(p, it2.y + (it2.lineList()[0] || [0])[0]) : 0
            anchorBlock = -1
        } else if (wantPg > 0) { pg = Math.min(wantPg, p.length - 1); wantPg = 0 }
        else pg = Math.min(pg, p.length - 1)
    }
    Connections { target: root; function onPageTurn(d) { br.turn(d) } }   // page turners and keyboards (Main.qml)
    function turn(d) {
        if (onFull) { root.touch(); cdp.scrollPage(d); return }
        if (onPage) { var np = Math.max(0, Math.min(pages.length - 1, pg + d)); if (np !== pg) { pg = np; nav = B.navSet(nav, { pg: np }) } }
        else if (listView) lpg = Math.max(0, Math.min(listPages - 1, lpg + d))
    }
    function tapPage(x, y, lng) {
        var cy = y + (pages[pg] ? pages[pg].start : 0)
        for (var i = 0; i < rep.count; i++) {
            var it = rep.itemAt(i)
            if (it && it.height > 0 && cy >= it.y && cy < it.y + it.height) { it.tap(x - it.x, cy - it.y, lng); return }
        }
    }
    function setFont(d) {
        var s = Math.max(22, Math.min(46, fontSize + d))
        root.setSetting("browser.fontSize", s)
    }

    // ── layout ──
    AppHeader { id: hd; title: root.t("Browser"); note: br.status === "loading" ? root.t("LOADING") : br.onFull ? root.t("FULL PAGE") : br.onPage && br.pages.length > 1 ? root.t("PAGE %1 / %2", br.pg + 1, br.pages.length) : "" }

    Rectangle {                                   // address bar
        id: addr; anchors.top: hd.bottom; anchors.topMargin: 4; width: 858; height: 84; radius: 16; border.width: 3
        border.color: br.typing && br.target === "addr" ? "black" : "#777"
        Text { x: 22; anchors.verticalCenter: parent.verticalCenter; width: 814; elide: Text.ElideMiddle; textFormat: Text.PlainText
               font.family: root.sans; font.pixelSize: root.fs(30)
               text: br.typing && br.target === "addr" ? kb.text + "▏" : br.addrText !== "" ? br.addrText : root.t("Search or type an address")
               color: br.typing && br.target === "addr" || br.addrText !== "" ? "black" : "#888" }
        MouseArea { anchors.fill: parent; onClicked: br.startAddr() }
    }
    Row {                                         // toolbar
        id: bar; anchors.top: addr.bottom; anchors.topMargin: 10; spacing: 10
        Repeater {
            model: [[root.t("‹ Back"), "back"], [root.t("Fwd ›"), "fwd"], [root.t("Reload"), "reload"], [root.t("Mark"), "mark"], [root.t("Reader"), "reader"], [root.t("Text"), "engine"], [root.t("Menu"), "menu"]]
            Btn {
                width: (858 - 60) / 7; height: 80; size: 21
                label: modelData[1] === "reload" ? (br.status === "loading" ? root.t("Stop") : root.t("Reload")) : modelData[1] === "mark" ? (br.isMarked ? root.t("Marked") : root.t("Mark"))
                     : modelData[1] === "engine" ? (br.fullShown ? root.t("Full") : root.t("Text")) : modelData[0]
                filled: modelData[1] === "engine" ? br.fullShown : modelData[1] === "reader" ? br.reader && !br.onFull : modelData[1] === "mark" ? br.isMarked : modelData[1] === "menu" ? br.menuOpen : false
                dim: modelData[1] === "back" ? !br.canBack && br.status !== "loading" : modelData[1] === "fwd" ? !br.canFwd
                   : modelData[1] === "reload" ? br.shownUrl === "" && br.status !== "loading" : modelData[1] === "mark" ? !(br.onPage || br.onFull) || br.failed : modelData[1] === "reader" ? br.onFull : false
                onClicked: {
                    var k = modelData[1]
                    if (k === "back") br.goBack()
                    else if (k === "fwd") br.goFwd()
                    else if (k === "reload") { if (br.status === "loading") br.stopLoading(); else br.reload() }
                    else if (k === "mark") br.toggleMark()
                    else if (k === "reader") br.setReader(!br.reader)
                    else if (k === "engine") br.setEngine(br.fullShown ? "text" : "full")
                    else br.menuOpen = !br.menuOpen
                }
            }
        }
    }
    Rectangle {                                   // notices: login needed / connected
        id: banner
        readonly property string txt: br.notice !== "" ? br.notice : (browser.portal && !br.portalActive && br.view !== "settings" ? root.t("Wi-Fi needs a login") : "")
        visible: txt !== ""; anchors.top: bar.bottom; anchors.topMargin: visible ? 10 : 0; width: 858; height: visible ? 76 : 0
        radius: 14; border.width: 3; border.color: br.notice !== "" ? root.green : root.accent
        Text { x: 22; anchors.verticalCenter: parent.verticalCenter; text: banner.txt; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold; color: br.notice !== "" ? root.green : "black" }
        Btn { visible: br.notice === ""; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 200; height: 60; size: 24; label: root.t("Log in"); filled: true; onClicked: br.openPortal() }
        Btn { visible: br.notice !== ""; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 120; height: 60; size: 24; label: root.t("OK"); onClicked: br.notice = "" }
    }
    Rectangle {                                   // this text page needs JavaScript: offer the Full page engine
        id: jsBanner
        visible: br.needsJs; anchors.top: banner.bottom; anchors.topMargin: visible ? 10 : 0; width: 858; height: visible ? 76 : 0
        radius: 14; border.width: 3; border.color: root.accent
        Text { x: 22; anchors.verticalCenter: parent.verticalCenter; text: br.portalActive ? root.t("This login page needs JavaScript") : root.t("This page needs JavaScript")
               font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold }
        Btn { anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 280; height: 60; size: 24; label: root.t("Open full page"); filled: true; onClicked: br.openFull(br.shownUrl) }
    }
    Caps {                                        // status line
        id: st; anchors.top: jsBanner.bottom; anchors.topMargin: 8; width: 858; height: 28; elide: Text.ElideRight; font.pixelSize: root.fs(18); color: "#666"
        text: br.status === "loading" ? root.t("LOADING %1 …", B.host(br.shownUrl).toUpperCase()) : br.onFull ? (cdp.title || "").toUpperCase() : br.onPage ? ((br.doc.title || "").toUpperCase()) : ""
    }

    // ── body ──
    Item {
        id: body; anchors.top: st.bottom; anchors.topMargin: 6; anchors.bottom: navRow.top; anchors.bottomMargin: 12; width: 858
        visible: !br.typing

        // a page
        Item {
            id: vp; visible: br.onPage && !br.fullMode; width: 858; clip: true
            height: br.pages[br.pg] ? Math.min(body.height, br.pages[br.pg].end - br.pages[br.pg].start) : body.height
            Column {
                id: col; width: 858; y: br.pages[br.pg] ? -br.pages[br.pg].start : 0
                onHeightChanged: Qt.callLater(br.recalc)
                Repeater {
                    id: rep; model: br.doc ? br.doc.blocks : []
                    BrowserBlock { b: modelData; owner: br; onHeightChanged: Qt.callLater(br.recalc) }
                }
            }
        }
        Serif { visible: br.status === "loading" && !br.onPage && !br.fullMode; y: 20; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(40); color: "#555"; text: root.t("Loading…") }
        MouseArea {                               // taps, lng presses and page swipes
            anchors.fill: parent; enabled: br.onPage && !br.fullMode
            property real x0: 0; property real y0: 0; property bool held: false
            onPressed: function (m) { x0 = m.x; y0 = m.y; held = false }
            onPressAndHold: function (m) { if (Math.abs(m.x - x0) < 20 && Math.abs(m.y - y0) < 20) { held = true; br.tapPage(m.x, m.y, true) } }
            onReleased: function (m) {
                if (held) return
                var dx = m.x - x0, dy = m.y - y0
                if (Math.abs(dx) > 110 && Math.abs(dx) > 2 * Math.abs(dy)) br.turn(dx < 0 ? 1 : -1)
                else if (Math.abs(dx) < 25 && Math.abs(dy) < 25) { root.touch(); br.tapPage(m.x, m.y, false) }
            }
        }

        // Full page: the newest frame from Chromium, one e-ink update per frame
        Item {
            id: fp; visible: br.onFull; anchors.fill: parent; clip: true
            readonly property bool haveFrame: cdp.frame > br.fullFrame0
            Image {
                visible: fp.haveFrame; width: 858; height: parent.height; cache: false; asynchronous: false; smooth: false
                fillMode: Image.PreserveAspectFit; horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
                source: fp.haveFrame ? "image://cdp/" + cdp.frame : ""
            }
            Serif { visible: !fp.haveFrame; y: 20; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(br.fullMsg !== "" ? 30 : 40); color: "#555"
                    text: br.fullMsg !== "" ? root.t(br.fullMsg) : cdp.state === "starting" ? root.t("Starting the browser…") : root.t("Loading…") }
            MouseArea {
                anchors.fill: parent
                property real x0: 0; property real y0: 0
                onPressed: function (m) { x0 = m.x; y0 = m.y }
                onReleased: function (m) {
                    var dx = m.x - x0, dy = m.y - y0
                    if (Math.abs(dx) > 110 && Math.abs(dx) > 2 * Math.abs(dy)) br.turn(dx < 0 ? 1 : -1)
                    else if (Math.abs(dy) > 110 && Math.abs(dy) > 2 * Math.abs(dx)) br.turn(dy < 0 ? 1 : -1)
                    else if (Math.abs(dx) < 25 && Math.abs(dy) < 25) { root.touch(); cdp.tap(Math.round(m.x), Math.round(m.y)) }
                }
            }
        }

        // start page, bookmarks, history
        Column {
            visible: br.listView; width: 858; spacing: 8
            Serif { visible: br.view === "start"; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(38); text: root.t("Search the web, or open a saved page.") }
            Serif { visible: br.view === "start"; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#666"; bottomPadding: 6
                    text: root.t("Tap the address bar above, then type words to search or a web address to open.") }
            // the small web: Gopher and Gemini, plain text that suits e-ink
            Caps { visible: br.view === "start"; width: 858; height: 36; text: root.t("THE SMALL WEB · GOPHER AND GEMINI"); color: "#777" }
            Grid {
                visible: br.view === "start"; columns: 2; spacing: 10; bottomPadding: 10
                Repeater {
                    model: [["Floodgap Gopher", "gopher://gopher.floodgap.com/"], [root.t("Wikipedia on Gopher"), "gopher://gopherpedia.com/"],
                            [root.t("Gemini project"), "gemini://geminiprotocol.net/"], [root.t("Search Gemini"), "gemini://kennedy.gemi.dev/"]]
                    Btn { width: 424; height: 76; size: 24; label: modelData[0]; onClicked: br.open(modelData[1], "push") }
                }
            }
            Caps { visible: br.view !== "start"; width: 858; height: 36; text: br.view === "history" ? root.t("RECENT PAGES") : root.t("BOOKMARKS"); color: "#777" }
            Serif { visible: br.listItems.length === 0; width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(30); color: "#666"
                    text: br.view === "history" ? root.t("Nothing visited yet.") : root.t("No bookmarks. Open a page and tap Mark.") }
            Repeater {
                model: br.listItems.slice(br.lpg * br.perPage, br.lpg * br.perPage + br.perPage)
                Rectangle {
                    width: 858; height: 88; radius: 14; border.width: 3
                    readonly property int gi: br.lpg * br.perPage + index
                    Text { x: 22; y: 8; width: parent.width - (br.view === "bookmarks" ? 120 : 44); elide: Text.ElideRight; textFormat: Text.PlainText
                           text: modelData.title; font.family: root.serif; font.pixelSize: root.fs(34); font.weight: Font.DemiBold }
                    Text { x: 22; y: 54; width: parent.width - (br.view === "bookmarks" ? 120 : 44); elide: Text.ElideRight; textFormat: Text.PlainText
                           text: B.host(modelData.url) + B.shortUrl(modelData.url).replace(/^[^\/]*/, "").slice(0, 60); font.family: root.sans; font.pixelSize: root.fs(20); color: "#666" }
                    MouseArea { anchors.fill: parent; anchors.rightMargin: br.view === "bookmarks" ? 90 : 0; onClicked: br.open(modelData.url, "push") }
                    Rectangle { visible: br.view === "bookmarks"; anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: 76; height: 76; radius: 14; border.width: 3; border.color: "#777"
                        Text { anchors.centerIn: parent; text: "×"; font.family: root.sans; font.pixelSize: root.fs(44); color: "#555" }
                        MouseArea { anchors.fill: parent; onClicked: { br.store = { bookmarks: B.removeAt(br.store.bookmarks, parent.parent.gi), history: br.store.history }; br.lpg = Math.min(br.lpg, br.listPages - 1); br.save() } } }
                }
            }
        }

        // settings
        Column {
            visible: br.view === "settings"; width: 858; spacing: 18
            SetChoice { label: root.t("SEARCH ENGINE"); path: "browser.search"; dflt: "duckduckgo"; options: [["duckduckgo", "DuckDuckGo"], ["wikipedia", "Wikipedia"]] }
            SetToggle { label: root.t("IMAGES"); path: "browser.images"; dflt: false; note: root.t("Loads up to 10 pictures per page in grey. Slower.") }
            SetToggle { label: root.t("READER MODE"); path: "browser.reader"; dflt: true; note: root.t("Only the article, without menus, footers and banners.") }
            SetChoice { label: root.t("ENGINE"); path: "browser.engine"; dflt: "text"; options: [["text", root.t("Text")], ["full", root.t("Full page")]] }
            SetToggle { label: root.t("WI-FI LOGIN CHECK"); path: "browser.portalCheck"; dflt: true; note: root.t("Asks connectivitycheck.gstatic.com when the network changes, to notice hotel or train Wi-Fi that needs a login.") }
            Column { spacing: 8; width: 858
                Caps { width: 858; height: 36; text: root.t("FULL-PAGE BROWSING"); color: "#777" }
                Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(24); color: "#555"
                        text: br.instText !== "" ? root.t(br.instText) : cdp.installed ? (cdp.installedVersion !== "" ? root.t("Installed (Chromium %1). Starts when you open a page in Full page.", cdp.installedVersion) : root.t("Installed. Starts when you open a page in Full page.")) : root.t("Not installed. Shows real web pages with JavaScript, using Chromium.") }
                Btn { width: 858; height: 80; size: 26; dim: cdp.installBusy
                      label: cdp.installBusy ? root.t("Working…") : cdp.installed ? root.t("Full-page browsing: Remove") : root.t("Full-page browsing: Install (about 220 MB download)")
                      onClicked: { if (cdp.installBusy) return; br.instText = ""; if (cdp.installed) cdp.removeInstall(); else cdp.install() } }
            }
            SetToggle { label: root.t("KEEP FULL-PAGE LOGINS"); path: "browser.fullKeepProfile"; dflt: false; note: root.t("Keep cookies and logins of Full page on the tablet. Off: forgotten when Chromium stops.") }
            Row { spacing: 10
                Btn { width: 424; height: 80; size: 26; label: root.t("Clear history"); onClicked: { br.store = { bookmarks: br.store.bookmarks, history: [] }; br.save() } }
                Btn { width: 424; height: 80; size: 26; label: root.t("Log in to Wi-Fi"); onClicked: br.openPortal() } }
        }
    }

    // ── typing: suggestions or the field being edited, and the keyboard ──
    Item {
        visible: br.typing; anchors.top: st.bottom; anchors.topMargin: 6; anchors.bottom: kbCol.top; anchors.bottomMargin: 10; width: 858
        Column {
            width: 858; spacing: 10; visible: br.target === "addr"
            Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28); color: "#666"; text: root.t("Type a web address or search words, then press the enter key.") }
            Repeater {
                model: {
                    var q = kb.text.trim().toLowerCase(), out = [], all = br.store.bookmarks.concat(br.store.history)
                    for (var i = 0; i < all.length && out.length < 5; i++) {
                        var e = all[i]
                        if ((q === "" || e.title.toLowerCase().indexOf(q) >= 0 || e.url.toLowerCase().indexOf(q) >= 0) && out.filter(function (o) { return o.url === e.url }).length === 0) out.push(e)
                    }
                    return out
                }
                Rectangle { width: 858; height: 84; radius: 14; border.width: 3; border.color: "#777"
                    Text { x: 20; y: 8; width: 818; elide: Text.ElideRight; textFormat: Text.PlainText; text: modelData.title; font.family: root.serif; font.pixelSize: root.fs(32); font.weight: Font.DemiBold }
                    Text { x: 20; y: 50; width: 818; elide: Text.ElideRight; textFormat: Text.PlainText; text: B.shortUrl(modelData.url); font.family: root.sans; font.pixelSize: root.fs(20); color: "#666" }
                    MouseArea { anchors.fill: parent; onClicked: br.open(modelData.url, "push") } }
            }
        }
        Column {
            width: 858; spacing: 12; visible: br.target === "field" || br.target === "cdp"
            Caps { width: 858; elide: Text.ElideRight; text: br.editB ? (br.editB.label || br.editB.name || "").toUpperCase() : ""; color: "#555" }
            Rectangle { width: 858; height: 90; radius: 14; border.width: 3
                Text { x: 20; anchors.verticalCenter: parent.verticalCenter; width: 818; elide: Text.ElideLeft; textFormat: Text.PlainText; font.family: root.sans; font.pixelSize: root.fs(32)
                       text: (br.editB && br.editB.kind === "password" && !br.showPw ? "•".repeat(kb.text.length) : kb.text) + "▏" } }
            Row { spacing: 10
                Btn { visible: br.editB !== null && br.editB.kind === "password"; width: 200; height: 80; size: 26; label: br.showPw ? root.t("Hide") : root.t("Show"); onClicked: br.showPw = !br.showPw }
                Btn { width: 200; height: 80; size: 26; label: root.t("Clear"); onClicked: kb.text = "" }
                Btn { width: 200; height: 80; size: 26; label: root.t("Done"); filled: true; onClicked: br.commitTyping(false) } }
        }
    }
    Column {
        id: kbCol; anchors.bottom: parent.bottom; width: 858; spacing: 10; visible: br.typing
        Row { visible: br.target === "addr"; spacing: 10
            Repeater { model: ["Clear", "www.", ".com", "/", ".org"]
                Btn { width: (858 - 40) / 5; height: 76; size: 26; label: modelData === "Clear" ? root.t("Clear") : modelData; onClicked: { if (modelData === "Clear") kb.text = ""; else kb.text += modelData } } } }
        Keyboard { id: kb; onEnter: br.commitTyping(true); onHide: br.typing = false }
    }

    // ── bottom row ──
    Row {
        id: navRow; anchors.bottom: parent.bottom; spacing: 12; visible: !br.typing && br.view !== "settings"
        Btn { width: 210; height: 84; label: root.t("‹ Prev"); dim: br.onFull ? cdp.scrollY <= 0 : br.onPage ? br.pg === 0 : br.lpg === 0; onClicked: br.turn(-1) }
        Text { width: 110; height: 84; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.family: root.sans; font.pixelSize: root.fs(30)
               text: br.onFull ? (cdp.scrollMax > 0 ? Math.round(100 * cdp.scrollY / cdp.scrollMax) + "%" : "") : br.onPage ? (br.pg + 1) + "/" + br.pages.length : (br.lpg + 1) + "/" + br.listPages }
        Btn { width: 210; height: 84; label: root.t("Next ›"); dim: br.onFull ? cdp.scrollY >= cdp.scrollMax - 2 : br.onPage ? br.pg >= br.pages.length - 1 : br.lpg >= br.listPages - 1; onClicked: br.turn(1) }
        Btn { visible: br.onPage && !br.fullMode; width: 140; height: 84; label: "A−"; dim: br.fontSize <= 22; onClicked: br.setFont(-3) }
        Btn { visible: br.onPage && !br.fullMode; width: 140; height: 84; label: "A+"; dim: br.fontSize >= 46; onClicked: br.setFont(3) }
        Btn { visible: br.onFull; width: 292; height: 84; label: root.t("Top"); dim: cdp.scrollY <= 0; onClicked: { root.touch(); cdp.scrollPage(-1000) } }
        Btn { visible: !br.onPage && !br.onFull && br.view !== "start"; width: 296; height: 84; label: root.t("Done"); onClicked: br.view = br.doc ? "page" : "start" }
    }

    // ── menu, link sheet, select picker ──
    Item {
        anchors.fill: parent; visible: br.menuOpen; z: 40
        MouseArea { anchors.fill: parent; onClicked: br.menuOpen = false }
        Rectangle {
            x: 858 - 430; y: bar.y + bar.height + 6; width: 430; height: mcol.height + 32; radius: 16; border.width: 3; color: "white"
            Column { id: mcol; x: 16; y: 16; spacing: 10
                Repeater {
                    model: [[br.fullMode ? root.t("Open text view") : root.t("Open full page"), "engine"], [root.t("Start page"), "start"], [root.t("Bookmarks"), "bookmarks"], [root.t("History"), "history"], [root.t("Log in to Wi-Fi"), "portal"], [root.t("Settings"), "settings"]].concat(br.fullMode ? [[cdp.desktop ? root.t("Phone site") : root.t("Desktop site"), "desktop"]] : [])
                    Btn { width: 398; height: 84; size: 28; label: modelData[0]; onClicked: br.menuPick(modelData[1]) }
                }
            }
        }
    }
    Item {
        anchors.fill: parent; visible: br.sheet !== null; z: 45
        MouseArea { anchors.fill: parent; onClicked: br.sheet = null }
        Rectangle {
            anchors.bottom: parent.bottom; width: 858; height: lcol.height + 40; radius: 16; border.width: 3; color: "white"
            Column { id: lcol; x: 20; y: 20; width: 818; spacing: 14
                Caps { text: root.t("LINK"); color: root.blue }
                Text { width: 818; wrapMode: Text.WrapAnywhere; maximumLineCount: 4; elide: Text.ElideRight; textFormat: Text.PlainText; font.family: root.sans; font.pixelSize: root.fs(26)
                       text: br.sheet ? br.sheet.url : "" }
                Row { spacing: 10
                    Btn { width: 200; height: 84; label: root.t("Open"); filled: true; onClicked: { var u = br.sheet.url; br.sheet = null; br.open(u, "push") } }
                    Btn { width: 400; height: 84; size: 26; label: root.t("Copy to address bar"); onClicked: { var u = br.sheet.url; br.sheet = null; br.startAddr(); kb.text = u } }
                    Btn { width: 188; height: 84; size: 26; label: root.t("Cancel"); onClicked: br.sheet = null } }
            }
        }
    }
    Item {                                        // Full page is not installed
        anchors.fill: parent; visible: br.fullSheet; z: 48
        MouseArea { anchors.fill: parent }
        Rectangle {
            anchors.bottom: parent.bottom; width: 858; height: fcol.height + 40; radius: 16; border.width: 3; color: "white"
            Column { id: fcol; x: 20; y: 20; width: 818; spacing: 14
                Caps { text: root.t("FULL PAGE"); color: root.blue }
                Serif { width: 818; wrapMode: Text.WordWrap; font.pixelSize: root.fs(28)
                        text: root.t("Full page shows real web pages, with JavaScript, logins and menus, as pictures from a Chromium browser that runs on the tablet. It is slower than Text and needs a one-time download of about 220 MB and 450 MB of space. While you use it, Chromium takes about 400 MB of memory; it stops when you close the Browser.") }
                Serif { visible: br.instText !== ""; width: 818; wrapMode: Text.WordWrap; font.pixelSize: root.fs(26); color: "#444"; text: root.t(br.instText) }
                Row { spacing: 10
                    Btn { width: 400; height: 84; size: 26; dim: cdp.installBusy; label: cdp.installBusy ? root.t("Working…") : root.t("Install (about 220 MB)"); filled: true
                          onClicked: { if (cdp.installBusy) return; br.instText = ""; cdp.install() } }
                    Btn { width: 400; height: 84; size: 26; label: cdp.installBusy ? root.t("Hide") : root.t("Not now"); onClicked: { br.fullSheet = false; br.fullWant = "" } } }
            }
        }
    }
    Item {
        anchors.fill: parent; visible: br.picker !== null; z: 50
        MouseArea { anchors.fill: parent; onClicked: br.picker = null }
        Rectangle {
            anchors.bottom: parent.bottom; width: 858; height: pcol.height + 40; radius: 16; border.width: 3; color: "white"
            Column { id: pcol; x: 20; y: 20; width: 818; spacing: 10
                Caps { elide: Text.ElideRight; width: 818; text: br.picker ? (br.picker.label || br.picker.name || root.t("CHOOSE")).toUpperCase() : ""; color: "#555" }
                Repeater {
                    model: br.picker && br.picker.options ? br.picker.options.slice(0, 8) : []
                    Btn { width: 818; height: 80; size: 28; label: modelData.t; filled: br.picker && br.formVals[br.picker.form] && br.formVals[br.picker.form][br.picker.fi] === modelData.v
                          onClicked: { br.setField(br.picker.form, br.picker.fi, modelData.v); br.picker = null } }
                }
                Serif { visible: br.picker && br.picker.options && br.picker.options.length > 8; font.pixelSize: root.fs(22); color: "#666"; text: root.t("Only the first 8 choices are shown.") }
            }
        }
    }
}

import QtQuick
import Rmshell 1.0
import "ComicsLib.js" as CL
// Comics reader. Books are CBZ, CBR, CB7 or PDF files in <home>/comics (copy them over USB or SSH).
// The rmdoc helper (DocRender) unpacks archives and draws PDF pages; the page is shown whole, or panel by panel.
// Turn pages by tapping the left or right third, with the arrow keys, PageUp/PageDown or a page turner.
// Manga (name or folder says manga, or the toggle) turns right to left. Each book remembers its page.
Item {
    id: cm
    readonly property string folder: dp.home + "/comics"
    property string mode: "lib"            // lib | get | read
    property var files: []                 // comic file names in the folder
    property int libPage: 0
    readonly property int perLib: 4        // comics per library page: two rows of big covers above the buttons
    property var progress: CL.parseProgress(sys.readData("comics_progress"))
    property var covers: ({})              // file -> cover image url
    property int coverTick: 0
    property var coverAsked: ({})
    property string note: ""
    // reading
    property string cur: ""                // file name of the open book
    property var pages: []                 // page keys (image names, or PDF page numbers)
    property int pg: 0
    property bool rtl: false
    property bool panelMode: false
    property var panels: []               // panels of the page on screen (empty until analysed)
    property int panelIdx: 0
    property bool wantLastPanel: false
    property string pageSrc: ""           // file:// url of the page on screen
    property int token: 0
    readonly property int pageRes: 1100    // PDF pages are drawn this many pixels wide
    property real zoom: 1                  // whole-page view: 1 = fit; drag to move around when zoomed in
    property string zoomSrc: ""            // a sharper drawing of the PDF page for zooming
    // zoom to z, keeping the point (vx, vy) of the view where it is
    function setZoom(z, vx, vy) {
        if (panelMode || !pageSrc) return
        z = Math.max(1, Math.min(4, z))
        if (vx === undefined) { vx = zf.width / 2; vy = zf.height / 2 }
        var px = (zf.contentX + vx) / zoom, py = (zf.contentY + vy) / zoom
        zoom = z
        zf.contentX = Math.max(0, Math.min(zf.contentWidth - zf.width, px * z - vx))
        zf.contentY = Math.max(0, Math.min(zf.contentHeight - zf.height, py * z - vy))
        if (z > 1 && isPdf && zoomSrc === "") {
            var my = token
            doc.page(curPath, pages[pg], 2400, function (p) { if (my === token && p) zoomSrc = "file://" + p }, true)
        }
    }
    function cycleZoom() { setZoom(zoom >= 3 ? 1 : zoom >= 2 ? 3 : 2) }
    readonly property bool isPdf: CL.ext(cur) === "pdf"
    readonly property string curPath: folder + "/" + cur

    DocPaths { id: dp }
    DocRender { id: doc }
    LineProcess { id: mk }
    LineProcess {
        id: lister
        property var got: []
        onLine: (t) => got.push(t)
        onFinished: (code) => {
            cm.files = CL.sortNatural(code === 0 ? got.filter(CL.isComicFile) : [])
            cm.libPage = CL.clampPage(cm.libPage, Math.ceil(cm.files.length / cm.perLib))
            got = []
            cm.ensureCovers()
        }
    }
    Component.onCompleted: {
        if (!sys.fileExists(folder)) mk.start("/bin/mkdir", ["-p", folder])
        else refresh()
        // screenshot hooks: app:Comics#free, app:Comics#open=<file>, app:Comics#open=<file>#panels
        var hk = String(root.page), oi = hk.indexOf("#open=")
        if (hk.indexOf("#free") > 0) mode = "get"
        if (oi > 0) {
            var name = hk.slice(oi + 6).split("#")[0]
            startPanels = hk.indexOf("#panels") > 0
            var zi = hk.indexOf("#zoom=")
            startZoom = zi > 0 ? Number(hk.slice(zi + 6).split("#")[0]) : 1
            Qt.callLater(function () { cm.openBook(name) })
        }
    }
    property bool startPanels: false
    property real startZoom: 1
    Connections { target: mk; function onFinished() { cm.refresh() } }
    Connections { target: root; function onPageTurn(d) { if (cm.mode === "read") cm.turn(d) } }

    // the folder listing comes from `ls` (LineProcess), then the files are kept by name
    function refresh() {
        if (lister.running) return
        lister.got = []
        if (!lister.start("/bin/ls", ["-1", folder])) lister.finished(1)
    }
    function saveProgress() { sys.writeData("comics_progress", JSON.stringify(progress)) }
    function rememberPage() {
        if (!cur) return
        progress = CL.withProgress(progress, cur, { page: pg, rtl: rtl })
        saveProgress()
    }

    // ── library covers (one at a time, through the helper) ──
    function withCover(file, url) {
        var c = {}, k
        for (k in covers) c[k] = covers[k]
        c[file] = url
        covers = c
        coverTick++
    }
    function ensureCovers() {
        var rows = files.slice(libPage * cm.perLib, libPage * cm.perLib + cm.perLib)
        for (var i = 0; i < rows.length; i++) {
            var f = rows[i]
            if (covers[f] || coverAsked[f] || !doc.helperOk) continue
            coverAsked[f] = true
            getCover(f)
        }
    }
    function getCover(file) {
        var path = folder + "/" + file
        var e = CL.progressFor(progress, file)
        if (e.first !== undefined) { doc.page(path, e.first, 300, function (p) { if (p) withCover(file, "file://" + p) }); return }
        doc.pages(path, function (keys) {
            var ps = CL.ext(file) === "pdf" ? keys : CL.pageNames(keys)
            if (!ps.length) return
            progress = CL.withProgress(progress, file, { n: ps.length, first: ps[0] })
            saveProgress()
            doc.page(path, ps[0], 300, function (p) { if (p) withCover(file, "file://" + p) })
        })
    }

    // ── open a book ──
    function openBook(file) {
        cur = file
        var e = CL.progressFor(progress, file)
        rtl = e.rtl !== undefined ? !!e.rtl : CL.isMangaPath(file)
        pages = []; pageSrc = ""; panels = []; panelIdx = 0; panelMode = false
        note = ""
        mode = "read"
        var my = ++token
        doc.pages(curPath, function (keys) {
            if (my !== token) return
            pages = isPdf ? keys : CL.pageNames(keys)
            if (!pages.length) { note = root.t("This book could not be opened. Is it a comic archive or PDF?"); mode = "lib"; return }
            pg = CL.clampPage(e.page || 0, pages.length)
            progress = CL.withProgress(progress, file, { n: pages.length })
            showPage()
            if (startPanels) { startPanels = false; panelMode = true }
        })
    }
    function showPage() {
        var my = ++token
        pageSrc = ""; panels = []; panelIdx = 0; zoom = 1; zoomSrc = ""
        doc.clear()
        doc.page(curPath, pages[pg], pageRes, function (p) {
            if (my !== token) return
            if (p) pageSrc = "file://" + p; else note = root.t("This page could not be read.")
            if (p && cm.startZoom > 1) { var z = cm.startZoom; cm.startZoom = 1; Qt.callLater(function () { cm.setZoom(z) }) }   // screenshot hook #zoom=
        }, true)
        if (pg + 1 < pages.length) doc.page(curPath, pages[pg + 1], pageRes, function () {})
        rememberPage()
    }
    // d = +1 forward in reading order, -1 back
    function turn(d) {
        if (!pages.length) return
        if (panelMode && panels.length > 1) {
            var k = panelIdx + d
            if (k >= 0 && k < panels.length) { panelIdx = k; return }
        }
        var np = pg + d
        if (np < 0 || np >= pages.length) return
        pg = np
        wantLastPanel = panelMode && d < 0
        showPage()
    }
    function tapTurn(x) {
        var third = pageArea.width / 3
        if (x < third) turn(rtl ? 1 : -1)
        else if (x > 2 * third) turn(rtl ? -1 : 1)
    }
    function togglePanels() {
        panelMode = !panelMode
        if (panelMode) zoom = 1
        if (panelMode && pimg.status === Image.Ready) analyse()
        if (!panelMode) { panels = []; panelIdx = 0 }
    }

    // ── panels: the page is sampled to a small grey grid and cut along its white gutters ──
    function analyse() {
        if (!pageSrc || !pimg.implicitWidth) return
        sampler.height = Math.round(sampler.width * pimg.implicitHeight / pimg.implicitWidth)
        sampler.loadImage(pageSrc)
        if (sampler.isImageLoaded(pageSrc)) sampler.requestPaint()   // an image loaded before does not signal again
    }
    Image {
        id: pimg
        visible: false
        source: cm.pageSrc
        asynchronous: true
        sourceSize.width: 1400
        onStatusChanged: if (status === Image.Ready) { if (cm.panelMode) cm.analyse(); cm.updateBox() }
    }
    Canvas {
        id: sampler
        width: 160; height: 240
        visible: false
        onImageLoaded: requestPaint()
        onPaint: {
            if (!cm.pageSrc || !isImageLoaded(cm.pageSrc)) return
            var c = getContext("2d")
            c.drawImage(cm.pageSrc, 0, 0, width, height)
            var d = c.getImageData(0, 0, width, height).data
            var g = new Uint8Array(width * height)
            for (var i = 0; i < g.length; i++) g[i] = Math.round(d[4 * i] * 0.3 + d[4 * i + 1] * 0.59 + d[4 * i + 2] * 0.11)
            cm.panels = CL.findPanels(g, width, height, { rtl: cm.rtl })
            cm.panelIdx = cm.wantLastPanel ? Math.max(0, cm.panels.length - 1) : 0
            cm.wantLastPanel = false
            cm.updateBox()
        }
    }
    // the panel on screen, scaled to fill the page area (kept in `box`, recomputed when the panel or page changes)
    property var box: ({ s: 1, x: 0, y: 0, w: 0, h: 0 })
    onPanelIdxChanged: updateBox()
    function updateBox() { box = panelBox() }
    function panelBox() {
        var p = panels[panelIdx]
        if (!p || !pimg.implicitWidth) return { s: 1, x: 0, y: 0, w: pageArea.width, h: pageArea.height }
        var nw = pimg.implicitWidth, nh = pimg.implicitHeight, sw = sampler.width, sh = sampler.height
        var px = p.x * nw / sw, py = p.y * nh / sh, pw = p.w * nw / sw, ph = p.h * nh / sh
        var s = Math.min(pageArea.width / pw, pageArea.height / ph)
        return { s: s, x: pageArea.width / 2 - (px + pw / 2) * s, y: pageArea.height / 2 - (py + ph / 2) * s,
                 w: nw * s, h: nh * s }
    }

    // ── free comics (public domain; downloaded only when the reader taps Download) ──
    readonly property var freeComics: [
        { title: "Little Nemo 1905-1914", by: "Winsor McCay",
          file: "Little Nemo 1905-1914.pdf",
          url: "https://archive.org/download/LittleNemo1905-1914ByWinsorMccay/little-nemo.pdf",
          size: "70 MB", note: root.t("Newspaper strip, the whole first run (1905-1914). Public Domain Mark on the Internet Archive.") },
        { title: "Barney Baxter (Four Color #20)", by: "Dell, 1943",
          file: "Barney Baxter Four Color 20.pdf",
          url: "https://archive.org/download/4c0020DellBarneyBaxter/4c0020%20%5BDell%5D%20%28Barney%20Baxter%29.pdf",
          size: "5 MB", note: root.t("Golden Age comic book. Public Domain Mark on the Internet Archive.") }
    ]
    property string dlFile: ""
    property real dlPct: 0
    QtObject { id: dl; property bool running: false }
    property double fetchT: 0
    function pollFetch() {
        var r = null
        try { r = JSON.parse(sys.readData("fetch-result") || "null") } catch (e) {}
        if (!r || r.t !== fetchT || !dl.running) return
        dl.running = false
        dlPct = r.ok ? 1 : 0
        note = r.ok ? root.t("Downloaded. It is in your comics library now.")
                    : root.t("The download did not work (%1). Tap Download to try again.", r.msg || "unknown error")
        refresh()
    }
    Timer { interval: 2000; repeat: true; running: cm.visible; onTriggered: cm.pollFetch() }
    function downloadFree(item) {
        if (dl.running) return
        if (sys.fileExists(folder + "/" + item.file)) { note = root.t("That comic is already in your library."); return }
        dlFile = item.file; dlPct = 0; note = ""
        fetchT = Date.now()
        sys.writeData("fetch-request", JSON.stringify({ url: item.url, dest: folder + "/" + item.file, t: fetchT }))
        dl.running = true
    }
    function isFree(item) { return sys.fileExists(folder + "/" + item.file) }

    // ── screens ──
    AppHeader {
        id: hd
        title: cm.mode === "read" ? (cm.cur ? CL.title(cm.cur) : root.t("Comics")) : cm.mode === "get" ? root.t("Free comics") : root.t("Comics")
        note: cm.mode === "read" ? (cm.pages.length ? root.t("PAGE %1 OF %2", cm.pg + 1, cm.pages.length) : "")
              : cm.mode === "get" ? root.t("PUBLIC DOMAIN") : (cm.files.length === 1 ? root.t("1 BOOK") : root.t("%1 BOOKS", cm.files.length))
        visible: cm.mode !== "read"
    }

    // library
    Item {
        anchors.fill: parent
        visible: cm.mode === "lib"
        Text {
            id: emptyText
            visible: cm.files.length === 0
            y: hd.height + 60; anchors.horizontalCenter: parent.horizontalCenter
            width: 700; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter; lineHeight: 1.2
            font.family: root.serif; font.pixelSize: root.fs(36); color: "#333"
            text: root.t("No comics yet.\n\nCopy your comic files (CBZ, CBR, CB7 or PDF) to\n%1\nover USB or SSH, then tap Refresh. Or tap Get free comics to download a few public-domain ones.", cm.folder)
        }
        Text {
            visible: cm.note !== ""
            y: hd.height + 10; anchors.left: parent.left; anchors.right: parent.right
            wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
            font.family: root.serif; font.pixelSize: root.fs(28); color: "#444"; text: cm.note
        }
        Grid {
            id: shelf
            columns: 2; spacing: 18
            y: hd.height + 70; anchors.horizontalCenter: parent.horizontalCenter
            Repeater {
                model: cm.files.slice(cm.libPage * cm.perLib, cm.libPage * cm.perLib + cm.perLib)
                Rectangle {
                    id: cell
                    readonly property var prog: CL.progressFor(cm.progress, modelData)
                    width: 410; height: 440; color: "white"; border.width: 3; border.color: "black"; radius: 10
                    Rectangle {
                        x: 20; y: 16; width: 370; height: 300; color: "#f2f2f2"
                        Image {
                            anchors.fill: parent; anchors.margins: 4
                            fillMode: Image.PreserveAspectFit; asynchronous: true
                            source: cm.covers[modelData] || ""
                            sourceSize.width: 400
                        }
                        Text { visible: !cm.covers[modelData]; anchors.centerIn: parent; text: CL.ext(modelData).toUpperCase()
                               font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.DemiBold; color: "#999" }
                    }
                    Text {
                        x: 20; y: 330; width: 370; height: 70; clip: true; wrapMode: Text.WordWrap
                        font.family: root.serif; font.pixelSize: root.fs(28); font.weight: Font.DemiBold; lineHeight: 0.95
                        text: CL.title(modelData)
                    }
                    Text {
                        x: 20; y: 404; width: 370; elide: Text.ElideRight
                        font.family: root.sans; font.pixelSize: root.fs(20); color: cell.prog.page > 0 ? "#444" : "#c0392b"
                        text: cell.prog.page > 0 && cell.prog.n ? root.t("Page %1 of %2", cell.prog.page + 1, cell.prog.n)
                              : cell.prog.page > 0 ? root.t("Page %1", cell.prog.page + 1) : root.t("New")
                    }
                    MouseArea { anchors.fill: parent; onClicked: cm.openBook(modelData) }
                }
            }
        }
        Btn { visible: cm.files.length > cm.perLib && cm.libPage > 0; x: 20; y: 1330; label: root.t("‹ Prev")
              onClicked: { cm.libPage--; cm.ensureCovers() } }
        Btn { visible: cm.files.length > cm.perLib && (cm.libPage + 1) * cm.perLib < cm.files.length; x: 638; y: 1330; label: root.t("Next ›")
              onClicked: { cm.libPage++; cm.ensureCovers() } }
        Btn { x: 20; y: 1460; width: 400; label: root.t("Get free comics"); filled: true; onClicked: { cm.note = ""; cm.mode = "get" } }
        Btn { x: 438; y: 1460; width: 400; label: root.t("Refresh"); onClicked: { cm.note = ""; cm.refresh() } }
        Text {
            visible: !doc.helperOk
            anchors.bottom: parent.bottom; anchors.bottomMargin: 580; anchors.left: parent.left; anchors.right: parent.right
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(26); color: "#a33"
            text: root.t("The page reader helper is not installed (%1). Covers and pages will not show until it is.", dp.home + "/rmdoc")
        }
    }

    // free comics
    Item {
        anchors.fill: parent
        visible: cm.mode === "get"
        Column {
            x: 20; y: hd.height + 20; width: 818; spacing: 24
            Repeater {
                model: cm.freeComics
                Rectangle {
                    readonly property bool have: cm.isFree(modelData) && cm.dlFile !== modelData.file
                    width: 818; height: 400; color: "white"; border.width: 3; border.color: "black"; radius: 10
                    Text { x: 24; y: 18; width: 770; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
                           text: modelData.title + " (" + modelData.by + ")" }
                    Text { x: 24; y: 124; width: 770; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(28); color: "#333"
                           text: modelData.note + " " + root.t("About %1.", modelData.size) }
                    Text { x: 24; y: 262; width: 770; font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.DemiBold
                           color: cm.dlFile === modelData.file ? "#b3541e" : parent.have ? "#1e7a3c" : "#444"
                           text: cm.dlFile === modelData.file ? root.t("Downloading %1% ...", Math.round(cm.dlPct * 100))
                                 : parent.have ? root.t("In your library") : root.t("Not downloaded yet") }
                    Btn { x: 24; y: 296; width: 300; label: parent.have ? root.t("Have it") : root.t("Download"); filled: !parent.have
                          enabled: !parent.have && !dl.running
                          onClicked: cm.downloadFree(modelData) }
                }
            }
        }
        Text {
            x: 20; y: 1120; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(26); color: "#444"
            text: root.t("Nothing downloads until you tap Download. Only comics that are public domain are listed here. Your own comics go in %1.", cm.folder)
        }
        Text { visible: cm.note !== ""; x: 20; y: 1260; width: 818; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(28); text: cm.note }
        Btn { x: 20; y: 1460; width: 400; label: root.t("‹ Comics"); onClicked: { cm.note = ""; cm.mode = "lib"; cm.refresh() } }
    }

    // reader
    Rectangle { visible: cm.mode === "read"; anchors.fill: parent; color: "white" }
    Item {
        id: pageArea
        visible: cm.mode === "read"
        x: 0; y: 0; width: 858; height: 1420
        clip: true
        Flickable {
            id: zf
            anchors.fill: parent
            visible: !(cm.panelMode && cm.panels.length > 1)
            interactive: cm.zoom > 1
            contentWidth: width * cm.zoom; contentHeight: height * cm.zoom
            boundsBehavior: Flickable.StopAtBounds
            flickDeceleration: 20000; maximumFlickVelocity: 1200     // e-ink: move with the finger, no long glide
            Image {
                id: pview
                width: zf.contentWidth; height: zf.contentHeight
                source: cm.zoom > 1 && cm.zoomSrc !== "" ? cm.zoomSrc : cm.pageSrc
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                sourceSize.width: cm.zoom > 1 ? 2400 : 1400
                // tap the sides to turn (not while zoomed: then the finger moves the page); double-tap to zoom
                MouseArea {
                    anchors.fill: parent
                    onClicked: (m) => { if (cm.zoom === 1) cm.tapTurn(m.x) }
                    onDoubleClicked: (m) => cm.setZoom(cm.zoom > 1 ? 1 : 2.5, m.x - zf.contentX, m.y - zf.contentY)
                }
            }
            PinchArea {
                anchors.fill: parent
                enabled: !cm.panelMode
                property real startZoom: 1
                onPinchStarted: startZoom = cm.zoom
                onPinchFinished: (p) => cm.setZoom(startZoom * p.scale, p.center.x - zf.contentX, p.center.y - zf.contentY)
            }
        }
        Image {
            id: panelView
            visible: cm.panelMode && cm.panels.length > 1
            source: cm.pageSrc
            asynchronous: true
            sourceSize.width: 1400
            width: cm.box.w; height: cm.box.h
            x: cm.box.x; y: cm.box.y
        }
        Text {
            anchors.centerIn: parent; visible: cm.pageSrc === "" && cm.mode === "read"
            font.family: root.serif; font.pixelSize: root.fs(36); color: "#666"
            text: cm.note !== "" ? cm.note : root.t("Opening…")
        }
        MouseArea { anchors.fill: parent; visible: cm.panelMode && cm.panels.length > 1; onClicked: (m) => cm.tapTurn(m.x) }
    }
    Row {
        visible: cm.mode === "read"
        x: 20; y: 1440; spacing: 16
        Btn { width: 196; height: 96; size: 28; label: root.t("‹ Library"); onClicked: { cm.rememberPage(); cm.mode = "lib"; cm.refresh() } }
        Btn { width: 196; height: 96; size: 28; label: cm.panelMode ? root.t("Whole page") : root.t("Panels"); filled: cm.panelMode
              onClicked: cm.togglePanels() }
        Btn { width: 150; height: 96; size: 28; label: cm.zoom > 1 ? Math.round(cm.zoom * 10) / 10 + "×" : root.t("Zoom"); filled: cm.zoom > 1; dim: cm.panelMode
              onClicked: cm.cycleZoom() }
        Btn { width: 220; height: 96; size: 26; label: cm.rtl ? root.t("Right to left") : root.t("Left to right")
              onClicked: { cm.rtl = !cm.rtl; cm.rememberPage(); cm.panels = []; cm.panelIdx = 0; if (cm.panelMode && pimg.status === Image.Ready) cm.analyse() } }
    }
    Rectangle { visible: cm.mode === "read" && cm.pages.length > 0; x: 0; y: 1372; width: 858; height: 56; color: "white" }
    Text {
        visible: cm.mode === "read" && cm.pages.length > 0
        x: 20; y: 1380; width: 818; horizontalAlignment: Text.AlignHCenter
        font.family: root.sans; font.pixelSize: root.fs(22); color: "#444"
        text: cm.panelMode && cm.panels.length > 1
              ? root.t("Panel %1 of %2 on page %3. Tap the right side for the next panel.", cm.panelIdx + 1, cm.panels.length, cm.pg + 1)
              : root.t("Page %1 of %2", cm.pg + 1, cm.pages.length) + "   ·   " + (cm.zoom > 1 ? root.t("drag to move, double-tap to fit") : root.t("double-tap to zoom"))
    }
}

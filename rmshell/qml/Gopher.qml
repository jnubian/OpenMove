import QtQuick
// Gopher: browse gopher space (port 70) through the gopher-fetch.sh daemon,
// which polls data/gopher-request.json and writes chunked plain-text results
// (data/gopher-r<N>.json) + a manifest (data/gopher-result.json).
Item {
    id: gp
    property string curHost: "gopher.floodgap.com"
    property int curPort: 70
    property string curSel: ""
    property string curKind: "menu"
    property var hist: []
    property string view: "menu"          // menu | text | binary
    property var items: []
    property var textLines: []
    property int textPage: 0
    property int menuPage: 0
    property string status: ""
    property bool loading: false
    property bool typing: false
    property string typingTarget: "address"
    property var searchTarget: null
    property string query: ""
    property string pendingKind: "menu"
    property double reqT: 0

    function request() {
        pendingKind = curKind
        reqT = Date.now(); loading = true
        status = "Connecting to " + curHost + "…"
        var q = query; query = ""
        sys.writeData("gopher-request", JSON.stringify({ host: curHost, port: String(curPort), sel: curSel, query: q, t: reqT }))
    }
    function open(h, p, sel, kind) {
        if (curHost) hist.push({ h: curHost, p: curPort, sel: curSel, kind: curKind })
        curHost = h; curPort = p; curSel = sel; curKind = kind
        view = kind === "text" ? "text" : "menu"
        textPage = 0; menuPage = 0; items = []; textLines = []
        request()
    }
    function goBack() {
        if (!hist.length) return
        var prev = hist.pop()
        curHost = prev.h; curPort = prev.p; curSel = prev.sel; curKind = prev.kind
        view = curKind === "text" ? "text" : "menu"
        textPage = 0; menuPage = 0; items = []; textLines = []
        request()
    }
    function poll() {
        var m = null
        try { m = JSON.parse(sys.readData("gopher-result") || "null") } catch (e) {}
        if (!m || m.t !== reqT || !loading) return
        loading = false
        if (m.error) { status = m.error; view = "menu"; items = []; return }
        var lines = []
        for (var i = 1; i <= m.chunks; i++) {
            var txt = ""
            try { txt = sys.readData("gopher-r" + i) || "" } catch (e) {}
            if (txt) lines = lines.concat(txt.split("\n"))
        }
        if (lines.length && lines[lines.length - 1] === "") lines.pop()
        status = ""
        if (pendingKind === "text") {
            if (lines.length && lines[lines.length - 1] === ".") lines.pop()
            textLines = lines; view = "text"
        } else {
            var arr = []
            for (var j = 0; j < lines.length; j++) {
                var ln = lines[j]
                if (ln === ".") break
                if (!ln) continue
                var parts = ln.slice(1).split("\t")
                arr.push({ ty: ln.charAt(0), txt: parts[0] || "", sel: parts[1] || "", host: parts[2] || curHost, port: parseInt(parts[3]) || curPort })
            }
            items = arr; view = "menu"; menuPage = 0
        }
    }
    function submitTyped() {
        var s = kb.text.trim()
        typing = false
        if (typingTarget === "search" && searchTarget) {
            query = s
            open(searchTarget.h, searchTarget.p, searchTarget.sel, "menu")
            return
        }
        if (!s) return
        if (s.indexOf("gopher://") === 0) s = s.slice(9)
        var path = "", hp = s
        var slash = s.indexOf("/")
        if (slash >= 0) { hp = s.slice(0, slash); path = s.slice(slash) }
        var h = hp, p = 70
        var colon = hp.indexOf(":")
        if (colon >= 0) { h = hp.slice(0, colon); p = parseInt(hp.slice(colon + 1)) || 70 }
        if (!h && path) { h = curHost; p = curPort }
        if (h) open(h, p, path, "menu")
    }
    function tapItem(it) {
        root.touch()
        if (it.ty === "1") open(it.host, it.port, it.sel, "menu")
        else if (it.ty === "0" || it.ty === "4") open(it.host, it.port, it.sel, "text")
        else if (it.ty === "7") { typingTarget = "search"; searchTarget = it; kb.text = ""; typing = true }
        else if (it.ty === "h") root.openBrowser(it.sel.indexOf("http") === 0 ? it.sel : "http://" + it.sel.replace(/^URL:/, ""))
        else if (it.ty === "i" || it.ty === "3") {}
        else { view = "binary"; status = "Binary file (type " + it.ty + ") — can't display (yet). Use Back." }
    }

    Timer { interval: 1200; repeat: true; running: gp.visible; onTriggered: gp.poll() }
    Component.onCompleted: request()

    AppHeader { id: hd; title: "Gopher"; note: gp.curHost + (gp.curPort !== 70 ? ":" + gp.curPort : "") }
    Row {
        id: addrRow
        anchors.top: hd.bottom; anchors.topMargin: 10; spacing: 12; width: 858
        Btn { width: 190; height: 72; size: 26; label: "‹ Back"; dim: gp.hist.length === 0; onClicked: gp.goBack() }
        Btn { width: 200; height: 72; size: 26; label: "Address"; onClicked: { gp.typingTarget = "address"; kb.text = "gopher://" + gp.curHost + (gp.curPort !== 70 ? ":" + gp.curPort : "") + gp.curSel; gp.typing = true } }
        Text { width: 440; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
               font.family: "Noto Sans"; font.pixelSize: 24; color: "#444"; text: gp.curHost + gp.curSel }
    }
    Text {
        visible: gp.status !== ""; anchors.top: addrRow.bottom; anchors.topMargin: 8; width: 858
        wrapMode: Text.WordWrap; font.family: "Noto Sans"; font.pixelSize: 24
        color: gp.status.indexOf("no response") === 0 ? root.accent : "#555"; text: gp.status
    }

    // ── menu ──
    Item {
        visible: !gp.typing && gp.view === "menu"
        anchors.top: addrRow.bottom; anchors.topMargin: gp.status ? 44 : 16; anchors.bottom: parent.bottom; width: 858
        Serif { visible: !gp.loading && gp.items.length === 0 && !gp.status; width: 858; font.pixelSize: 32; color: "#777"; text: "Empty menu."; wrapMode: Text.WordWrap }
        Column {
            width: 858; spacing: 0
            Repeater {
                model: gp.items.slice(gp.menuPage * 10, gp.menuPage * 10 + 10)
                Item {
                    width: 858; height: 88
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc" }
                    Rectangle {
                        visible: modelData.ty !== "i"; x: 0; anchors.verticalCenter: parent.verticalCenter
                        width: 54; height: 54; radius: 10; border.width: 3; border.color: modelData.ty === "3" ? root.accent : "black"
                        Text { anchors.centerIn: parent; text: modelData.ty; font.family: "Noto Sans"; font.pixelSize: 28; font.weight: Font.Bold
                               color: modelData.ty === "3" ? root.accent : "black" }
                    }
                    Text {
                        x: modelData.ty === "i" ? 0 : 70; width: modelData.ty === "i" ? parent.width : 660
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight; fontSizeMode: Text.Fit; minimumPixelSize: 20
                        font.family: gp.curKind === "menu" && modelData.ty === "i" ? root.sans : root.serif
                        font.pixelSize: modelData.ty === "i" ? 26 : 34
                        font.italic: modelData.ty === "i"; color: modelData.ty === "3" ? root.accent : (modelData.ty === "i" ? "#555" : "black")
                        text: modelData.txt
                    }
                    Text { visible: ["1", "0", "4", "7", "h"].indexOf(modelData.ty) >= 0; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                           text: "›"; font.pixelSize: 44; font.family: root.sans }
                    MouseArea { anchors.fill: parent; enabled: modelData.ty !== "i"; onClicked: gp.tapItem(modelData) }
                }
            }
        }
        Row {
            visible: gp.items.length > 10; anchors.bottom: parent.bottom; anchors.bottomMargin: 10; spacing: 18
            Btn { width: 200; height: 72; size: 24; label: "‹ Prev"; dim: gp.menuPage === 0; onClicked: gp.menuPage-- }
            Text { width: 160; height: 72; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   font.family: root.sans; font.pixelSize: 24; text: (gp.menuPage + 1) + " / " + Math.ceil(gp.items.length / 10) }
            Btn { width: 200; height: 72; size: 24; label: "Next ›"; dim: (gp.menuPage + 1) * 10 >= gp.items.length; onClicked: gp.menuPage++ }
        }
    }

    // ── text file ──
    Item {
        visible: !gp.typing && gp.view === "text"
        anchors.top: addrRow.bottom; anchors.topMargin: gp.status ? 44 : 16; anchors.bottom: parent.bottom; width: 858
        Text {
            id: pageText
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: navRowText.top; anchors.bottomMargin: 12
            wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: 30; lineHeight: 1.25
            fontSizeMode: Text.Fit; minimumPixelSize: 18
            text: gp.textLines.slice(gp.textPage * 24, gp.textPage * 24 + 24).join("\n")
        }
        Row {
            id: navRowText; anchors.bottom: parent.bottom; spacing: 18
            Btn { width: 200; height: 72; size: 24; label: "‹ Prev"; dim: gp.textPage === 0; onClicked: gp.textPage-- }
            Text { width: 160; height: 72; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   font.family: root.sans; font.pixelSize: 24; text: (gp.textPage + 1) + " / " + Math.max(1, Math.ceil(gp.textLines.length / 24)) }
            Btn { width: 200; height: 72; size: 24; label: "Next ›"; dim: (gp.textPage + 1) * 24 >= gp.textLines.length; onClicked: gp.textPage++ }
        }
    }

    // ── binary / unsupported ──
    Item {
        visible: !gp.typing && gp.view === "binary"
        anchors.top: addrRow.bottom; anchors.topMargin: 16; width: 858
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: 32; color: "#444"
                text: "This is a binary file (image, sound or program).\n\nE-ink can't show it here yet — use Back to return to the menu." }
    }

    Column {
        anchors.bottom: parent.bottom; spacing: 10; width: 858
        Keyboard { id: kb; visible: gp.typing; onEnter: gp.submitTyped(); onHide: gp.typing = false }
    }
}

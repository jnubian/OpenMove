import QtQuick
import "BbsTerm.js" as BT
// BBS: the Telnet BBS Guide's brief list (cached), plus a terminal that connects
// to a BBS through the bbs-session daemon (busybox telnet; the QML cannot start
// processes itself). Portrait for the terminal - the keyboard shares the page.
Item {
    id: bb
    readonly property int pageW: root.width - 96
    readonly property int pageH: root.height - 96
    property string status: "loading"
    property var entries: []
    property int pageNo: 0
    property bool landscape: false
    property int selIx: -1
    readonly property int perPage: 12
    readonly property int pages: Math.max(1, Math.ceil(entries.length / perPage))
    readonly property var sel: selIx >= 0 && selIx < entries.length ? entries[selIx] : null
    onPagesChanged: if (pageNo > pages - 1) pageNo = pages - 1

    // ---- terminal session ----
    property bool inTerm: false
    property string bbsName: ""
    property string bbsAddr: ""
    property var term: BT.init()
    property string termRender: ""
    property int consumed: 0
    property string conn: "closed"
    property string pending: ""
    property int keySeq: 0
    property int ackedSeq: 0
    property int sentSeq: 0
    property int ctlSeq: 0
    property string lastKbText: ""
    // landscape: the keyboard is scaled to 30% of the screen height and almost full width, then 25% smaller
    readonly property real kbNatW: 858
    readonly property real kbNatH: 446
    readonly property real kbScaleX: bb.landscape ? ((1600 - 32) / kbNatW) * 0.75 : 0.5
    readonly property real kbScaleY: bb.landscape ? ((858 * 0.30) / kbNatH) * 0.75 : 0.5
    readonly property real kbAreaH: kbNatH * kbScaleY

    function decode(s) {
        return s.replace(/&amp;/g, "&").replace(/&quot;/g, "\"").replace(/&#039;/g, "'")
                .replace(/&#0?39;/g, "'").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
    }
    function parse(html, st) {
        var out = [], m
        var re = /<strong>([^<]+)<\/strong><\/a><\/div>\s*<div class="col-sm-3"><a href="(telnet|ssh):\/\/([^"]+)"/g
        while ((m = re.exec(html)) !== null) out.push({ name: decode(m[1]), scheme: m[2], addr: decode(m[3]) })
        entries = out
        status = st
        pageNo = 0
    }
    function load() {
        var cached = sys.readData("bbs_list")
        if (cached && entries.length === 0) parse(cached, "cached")
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE) return
            console.log("[bbs] fetch done, status " + x.status + " (" + x.statusText + ")")
            if (x.status === 200) { sys.writeData("bbs_list", x.responseText); bb.parse(x.responseText, "ok") }
            else if (bb.entries.length === 0) bb.status = "error"
        }
        x.open("GET", "https://www.telnetbbsguide.com/bbs/list/brief/")
        x.send()
    }
    function stateLabel() {
        if (status === "ok") return root.t("LIVE")
        if (status === "cached") return root.t("CACHED")
        if (status === "error") return root.t("OFFLINE")
        return root.t("LOADING")
    }
    function termRows() {
        var th = bb.landscape ? bb.pageW : bb.pageH
        var fh = bb.landscape ? 30 : 18
        return Math.max(8, Math.floor((th - 84 - bb.kbAreaH - 136) / (fh * 1.02)))
    }
    // rotating re-fits the grid and replays the session output into it
    onLandscapeChanged: if (inTerm) { term = BT.init(termRows()); termRender = ""; consumed = 0 }
    function connect(e) {
        bbsName = e.name
        bbsAddr = e.addr
        var hp = e.addr.split(":")
        term = BT.init(termRows()); termRender = ""; consumed = 0
        pending = ""; keySeq = 0; ackedSeq = 0; sentSeq = 0; lastKbText = ""
        sys.writeData("bbs-key-seq", "0")
        sys.writeData("bbs-ack", "0")
        ctlSeq++
        sys.writeData("bbs-ctl", "connect " + hp[0] + " " + (hp[1] || "23") + "\n" + ctlSeq)
        conn = "connecting"
        inTerm = true
    }
    function disconnect() {
        ctlSeq++
        sys.writeData("bbs-ctl", "disconnect\n" + ctlSeq)
        conn = "closed"
        inTerm = false
    }
    function send(s) {
        if (!s) return
        pending += s
        pump()
    }
    function pump() {
        if (sentSeq > ackedSeq || pending.length === 0) return
        var chunk = pending
        pending = ""
        keySeq++
        sys.writeData("bbs-key-seq", String(keySeq))
        sys.writeData("bbs-key-text", chunk)
        sentSeq = keySeq
    }
    Component.onCompleted: load()

    Timer {
        interval: 400; repeat: true; running: bb.inTerm
        onTriggered: {
            var out = sys.readData("bbs-out") || ""
            if (out.length > bb.consumed) {
                var fresh = out.substring(bb.consumed)
                bb.term = BT.feed(bb.term, fresh)
                bb.consumed = out.length
                bb.termRender = BT.render(bb.term)
                // answer the terminal queries a BBS sends at login
                if (fresh.indexOf("\u001b[6n") >= 0)
                    bb.send("\u001b[" + (bb.term.r + 1) + ";" + (bb.term.c + 1) + "R")
                if (fresh.indexOf("\u001b[0c") >= 0 || fresh.indexOf("\u001b[c") >= 0)
                    bb.send("\u001b[?1;0c")
            }
            var st = (sys.readData("bbs-status") || "").replace(/[ \n\r]+$/, "")
            if (st && st !== bb.conn) bb.conn = st
            var ack = parseInt(sys.readData("bbs-ack") || "0") || 0
            if (ack > bb.ackedSeq) { bb.ackedSeq = ack; bb.pump() }
        }
    }

    // ---- list view (portrait, or rotated landscape) ----
    Item {
        id: stage
        visible: !bb.inTerm
        width: bb.landscape ? bb.pageH : bb.pageW
        height: bb.landscape ? bb.pageW : bb.pageH
        rotation: bb.landscape ? 90 : 0
        transformOrigin: Item.TopLeft
        x: bb.landscape ? bb.pageW : 0

        Btn { id: bk; x: 16; y: 8; width: 200; height: 64; size: 26; label: root.backLabel("apps")
              onClicked: root.go(root.backTo("apps")) }
        Text { id: ttl; x: 232; y: 2; text: root.t("BBS"); font.family: root.sans; font.pixelSize: root.fs(46); font.weight: Font.Bold }
        Caps { id: sub; x: 236; y: 56; text: root.t("TELNET BBS GUIDE") + " · " + bb.stateLabel(); color: root.blue; font.weight: Font.Bold }
        Btn { id: ori; x: stage.width - 216; y: 8; width: 200; height: 64; size: 24
              label: bb.landscape ? root.t("Portrait") : root.t("Landscape")
              onClicked: bb.landscape = !bb.landscape }
        Btn { id: rf; x: stage.width - 432; y: 8; width: 200; height: 64; size: 24; label: root.t("Refresh")
              onClicked: bb.load() }

        Grid {
            id: list
            x: 16; y: 84
            columns: bb.landscape ? 2 : 1
            columnSpacing: 12; rowSpacing: 6
            readonly property int cellW: bb.landscape ? (stage.width - 44) / 2 : stage.width - 32
            Repeater {
                model: bb.entries.slice(bb.pageNo * bb.perPage, (bb.pageNo + 1) * bb.perPage)
                Rectangle {
                    width: list.cellW; height: 78; radius: 10; border.width: 2
                    border.color: bb.selIx === bb.pageNo * bb.perPage + index ? root.blue : "#d0d0d0"
                    color: "white"
                    Serif { x: 16; y: 6; width: parent.width - 32; elide: Text.ElideRight
                            text: modelData.name; font.pixelSize: root.fs(30); font.weight: Font.DemiBold }
                    Text { x: 16; y: 44; width: parent.width - 32; elide: Text.ElideRight
                           text: (modelData.scheme === "ssh" ? "ssh  " : "") + modelData.addr
                           font.family: root.sans; font.pixelSize: root.fs(22); color: "#555" }
                    MouseArea { anchors.fill: parent; onClicked: bb.selIx = bb.pageNo * bb.perPage + index }
                }
            }
        }

        Row {
            id: nav; y: stage.height - 100; spacing: 14
            Btn { width: 170; height: 84; size: 30; label: "\u2039"; dim: bb.pageNo <= 0; onClicked: if (bb.pageNo > 0) bb.pageNo-- }
            Text { anchors.verticalCenter: parent.verticalCenter; width: 150; horizontalAlignment: Text.AlignHCenter
                   text: (bb.pageNo + 1) + " / " + bb.pages; font.family: root.sans; font.pixelSize: root.fs(30) }
            Btn { width: 170; height: 84; size: 30; label: "\u203a"; dim: bb.pageNo >= bb.pages - 1; onClicked: if (bb.pageNo < bb.pages - 1) bb.pageNo++ }
        }

        // details of the tapped BBS
        Rectangle {
            visible: bb.sel !== null
            x: 16; y: stage.height - 420; width: stage.width - 32; height: 290
            color: "white"; border.color: "black"; border.width: 3; radius: 16
            Column {
                x: 24; y: 16; width: parent.width - 48; spacing: 8
                Serif { width: parent.width; elide: Text.ElideRight; text: bb.sel ? bb.sel.name : ""; font.pixelSize: root.fs(46); font.weight: Font.Bold }
                Text { width: parent.width; text: bb.sel ? bb.sel.addr : ""; font.family: root.sans; font.pixelSize: root.fs(38); font.weight: Font.DemiBold; color: root.blue }
                Text { width: parent.width; wrapMode: Text.WordWrap; color: "#444"; font.family: root.sans; font.pixelSize: root.fs(22)
                       text: root.t("The tablet can telnet - connect opens a session on this page.") }
                Row {
                    spacing: 14
                    Btn { width: 200; height: 64; size: 26; label: root.t("Connect"); filled: true
                          onClicked: bb.connect(bb.sel) }
                    Btn { width: 160; height: 64; size: 26; label: root.t("Close"); onClicked: bb.selIx = -1 }
                }
            }
        }
    }

    // ---- terminal view (orientation follows the same toggle) ----
    Item {
        id: termView
        visible: bb.inTerm
        width: bb.pageW; height: bb.pageH

        Item {
            id: termStage
            width: bb.landscape ? bb.pageH : bb.pageW
            height: bb.landscape ? bb.pageW : bb.pageH
            rotation: bb.landscape ? 90 : 0
            transformOrigin: Item.TopLeft
            x: bb.landscape ? bb.pageW : 0

            Btn { id: tbk; x: 16; y: 8; width: 200; height: 64; size: 26; label: root.t("‹ BBS list")
                  onClicked: bb.disconnect() }
            Text { id: tname; x: 232; y: 4; width: termStage.width - 700; elide: Text.ElideRight; text: bb.bbsName
                   font.family: root.sans; font.pixelSize: root.fs(34); font.weight: Font.Bold }
            Caps { id: tstat; x: 232; y: 50; text: bb.bbsAddr + " · " + bb.conn.toUpperCase()
                   color: bb.conn === "connected" ? root.green : root.blue; font.weight: Font.Bold }
            Btn { id: tbO; x: termStage.width - 216; y: 8; width: 200; height: 64; size: 24
                  label: bb.landscape ? root.t("Portrait") : root.t("Landscape")
                  onClicked: bb.landscape = !bb.landscape }

            Text {
                id: scr
                x: 0; y: 84; width: termStage.width; height: termStage.height - 84 - bb.kbAreaH - 136
                text: bb.termRender
                font.family: "JetBrains Mono"; font.pixelSize: bb.landscape ? root.fs(30) : 18
                lineHeight: 1.02
                wrapMode: Text.NoWrap
                clip: true
            }

            Text {
                id: typed
                x: 8; y: termStage.height - bb.kbAreaH - 124; width: termStage.width - 16; elide: Text.ElideRight
                text: kb.text.length ? kb.text : ""
                font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.Bold; color: "#333"
            }
            Row {
                id: specials
                x: 0; y: termStage.height - bb.kbAreaH - 68; spacing: 8
                Btn { width: 96; height: 60; size: 24; label: "\u21b5"; onClicked: bb.send("\r") }
                Btn { width: 96; height: 60; size: 24; label: "\u232b"; onClicked: bb.send("\b") }
                Btn { width: 96; height: 60; size: 24; label: "Esc"; onClicked: bb.send("\u001b") }
                Btn { width: 96; height: 60; size: 24; label: "^C"; onClicked: bb.send("\u0003") }
                Btn { width: 96; height: 60; size: 24; label: "\u21b9"; onClicked: bb.send("\t") }
                Btn { width: 96; height: 60; size: 24; label: "\u2191"; onClicked: bb.send("\u001b[A") }
                Btn { width: 96; height: 60; size: 24; label: "\u2193"; onClicked: bb.send("\u001b[B") }
                Btn { width: 96; height: 60; size: 24; label: "\u2190"; onClicked: bb.send("\u001b[D") }
                Btn { width: 96; height: 60; size: 24; label: "\u2192"; onClicked: bb.send("\u001b[C") }
            }

            Keyboard {
                id: kb
                width: bb.kbNatW; height: bb.kbNatH
                x: (termStage.width - bb.kbNatW * bb.kbScaleX) / 2
                y: termStage.height - bb.kbAreaH
                transform: Scale { origin.x: 0; origin.y: 0; xScale: bb.kbScaleX; yScale: bb.kbScaleY }
                onTextChanged: {
                    if (text.length > lastKbText.length && text.indexOf(lastKbText) === 0) bb.send(text.substring(lastKbText.length))
                    else if (text.length < lastKbText.length && lastKbText.indexOf(text) === 0) {
                        var n = lastKbText.length - text.length
                        for (var i = 0; i < n; i++) bb.send("\b")
                    }
                    lastKbText = text
                }
                onEnter: bb.send("\r")
            }
        }
    }
}

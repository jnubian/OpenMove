import QtQuick
import "FlashcardsData.js" as FD
Item {
    id: fc
    property string mode: "home"                 // home | study | done | add | manage
    property var prog: ({})                      // card key -> [box, due day]
    property var custom: []                      // [{k, f, b}]
    property int nextId: 1
    property var flip: ({})                      // deck id -> true when reversed
    property var rev: ({ day: 0, n: 0 })
    property var cnt: [null, null, null]
    property int deckIx: 0
    property var q: []
    property int qi: 0
    property bool shown: false
    property int nRight: 0
    property int nWrong: 0
    property var retried: ({})
    property string tf: ""
    property string tb: ""
    property int field: 0
    property bool kbOn: true
    property int mpage: 0
    property string pendDel: ""
    readonly property int today: FD.dayNumber(root.now)
    readonly property var decks: [
        { id: "e", name: root.t("English – Dutch"), a: "EN → NL", b: "NL → EN" },
        { id: "c", name: root.t("World capitals"), a: "Country → Capital", b: "Capital → Country" },
        { id: "u", name: root.t("My cards"), a: "Front → Back", b: "Back → Front" }]
    // a/b are split on " → " so they are translated where shown:
    // t: "EN → NL"  // t: "NL → EN"  // t: "Country → Capital"  // t: "Capital → Country"  // t: "Front → Back"  // t: "Back → Front"
    // t: "EN"  // t: "NL"  // t: "Country"  // t: "Capital"  // t: "Front"  // t: "Back"
    function cardsOf(i) { return i === 0 ? FD.ENNL : i === 1 ? FD.CAPITALS : custom }
    function refresh() { var c = []; for (var i = 0; i < 3; i++) c.push(FD.counts(cardsOf(i), prog, today)); cnt = c }
    function save() { sys.writeData("flashcards", JSON.stringify({ p: prog, u: custom, n: nextId, d: flip, r: rev })) }
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("flashcards") || "{}")
              prog = o.p || {}; custom = o.u || []; nextId = o.n || 1; flip = o.d || {}; rev = o.r || { day: 0, n: 0 } } catch (e) { }
        refresh()
    }
    readonly property int doneToday: rev.day === today ? rev.n : 0
    readonly property var cur: mode === "study" && qi < q.length ? q[qi] : null
    readonly property bool flipped: flip[decks[deckIx].id] === true
    function start(i) {
        deckIx = i
        var qq = FD.queue(cardsOf(i), prog, today, 10, 30)
        if (!qq.length) return
        q = qq; qi = 0; shown = false; nRight = 0; nWrong = 0; retried = ({}); mode = "study"
    }
    function answer(ok) {
        var c = q[qi], p = JSON.parse(JSON.stringify(prog))
        p[c.k] = FD.grade(FD.entry(prog, c.k), ok, today); prog = p
        if (ok) nRight++; else { nWrong++; if (!retried[c.k]) { retried[c.k] = true; q = q.concat([c]) } }
        rev = { day: today, n: doneToday + 1 }
        qi++; shown = false
        save(); refresh()
        if (qi >= q.length) mode = "done"
    }
    function toggleFlip(i) { var f = JSON.parse(JSON.stringify(flip)); f[decks[i].id] = !f[decks[i].id]; flip = f; save() }
    function openAdd() { tf = ""; tb = ""; kb.text = ""; kb.shift = true; field = 0; kbOn = true; mode = "add" }
    function pickField(i) { field = i; kb.text = i ? tb : tf; kb.shift = kb.text.length === 0; kbOn = true }
    function addCard() {
        if (!tf.trim() || !tb.trim()) return
        custom = custom.concat([{ k: "u" + nextId, f: tf.trim(), b: tb.trim() }]); nextId++
        save(); refresh(); tf = ""; tb = ""; kb.text = ""; kb.shift = true; field = 0
    }
    function delCard(k) {
        custom = custom.filter(function (c) { return c.k !== k })
        var p = JSON.parse(JSON.stringify(prog)); delete p[k]; prog = p
        pendDel = ""; save(); refresh()
        if (mpage * 7 >= custom.length && mpage > 0) mpage--
    }
    function when(box) { var d = FD.INTERVALS[box]; return d === 1 ? root.t("tomorrow") : root.t("in %1 days", d) }

    AppHeader { id: hd; title: root.t("Flashcards"); note: root.t("%1 REVIEWED TODAY", fc.doneToday); back: "apps" }

    // ---------- home ----------
    Column {
        visible: fc.mode === "home"
        anchors.top: hd.bottom; anchors.topMargin: 14; spacing: 22
        Repeater { model: 3
            Rectangle {
                readonly property int di: index
                readonly property var c: fc.cnt[di]
                readonly property int total: c ? c.fresh + c.boxes[0] + c.boxes[1] + c.boxes[2] + c.boxes[3] + c.boxes[4] : 0
                readonly property int ready: c ? Math.min(30, c.due) + Math.min(10, c.fresh) : 0
                width: 858; height: 400; radius: 18; border.width: 3; color: "white"
                Serif { x: 24; y: 16; text: fc.decks[di].name; font.pixelSize: root.fs(56); font.weight: Font.DemiBold }
                Caps { x: 24; y: 92; text: c ? root.t("%1 DUE  ·  %2 NEW  ·  %3 CARDS", c.due, c.fresh, total) : ""; color: c && c.due > 0 ? root.accent : "#777" }
                Row { x: 24; y: 136; spacing: 10
                    Repeater { model: 5
                        Rectangle { width: 150; height: 100; radius: 10; border.width: 2; border.color: "#888"
                            color: ["#f7d0d2", "#fbe8bf", "#fff6d6", "#e1f1d7", "#d6eedc"][index]
                            Caps { anchors.horizontalCenter: parent.horizontalCenter; y: 10; text: root.t("BOX %1", index + 1); font.pixelSize: root.fs(18); font.letterSpacing: 2; color: "#555" }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; y: 36; text: c ? c.boxes[index] : 0; font.family: root.serif; font.pixelSize: root.fs(52); font.weight: Font.DemiBold } } } }
                Row { x: 24; y: 262; spacing: 14
                    Btn { width: di === 2 ? 190 : 270; height: 96; label: ready > 0 ? root.t("Study %1", ready) : root.t("All done"); filled: ready > 0; dim: ready === 0; size: 32
                          onClicked: fc.start(di) }
                    Btn { width: di === 2 ? 190 : 270; height: 96; size: 24; label: root.t(fc.flip[fc.decks[di].id] ? fc.decks[di].b : fc.decks[di].a); onClicked: fc.toggleFlip(di) }
                    Btn { visible: di === 2; width: 190; height: 96; size: 30; label: root.t("Add"); onClicked: fc.openAdd() }
                    Btn { visible: di === 2; width: 190; height: 96; size: 30; label: root.t("Manage"); dim: fc.custom.length === 0; onClicked: if (fc.custom.length) { fc.mpage = 0; fc.mode = "manage" } }
                }
                Caps { visible: di === 2 && fc.custom.length === 0; x: 24; y: 374; text: root.t("NO CARDS YET. TAP ADD TO MAKE YOUR OWN."); font.pixelSize: root.fs(18); font.letterSpacing: 1; color: "#777" }
            }
        }
        Text { width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#777"; lineHeight: 1.2
               text: root.t("A right answer moves a card up a box; a miss sends it back to box 1.") }
    }

    // ---------- study ----------
    Item {
        visible: fc.mode === "study"
        anchors.top: hd.bottom; anchors.topMargin: 14; width: 858; height: 1400
        readonly property int box: fc.cur ? FD.entry(fc.prog, fc.cur.k)[0] : 0
        Caps { id: sl; x: 4; y: 10; text: parent.box === 0 ? root.t("NEW CARD") : root.t("BOX %1", parent.box); color: parent.box === 0 ? root.blue : "#555" }
        Caps { anchors.right: parent.right; anchors.rightMargin: 4; y: 10; text: (fc.qi + 1) + " / " + fc.q.length; color: "#777" }
        Rectangle {
            id: face; y: 52; width: 858; height: 760; radius: 18; border.width: 3; color: "white"
            Caps { x: 24; y: 20; text: root.t(fc.flipped ? fc.decks[fc.deckIx].b.split(" → ")[0] : fc.decks[fc.deckIx].a.split(" → ")[0]).toUpperCase(); color: "#999" }
            Serif { x: 30; width: 798; y: 60; height: 300; text: fc.cur ? (fc.flipped ? fc.cur.b : fc.cur.f) : ""
                    font.pixelSize: root.fs(text.length > 40 ? 52 : text.length > 18 ? 70 : 96); horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; minimumPixelSize: 30 }
            Rectangle { visible: fc.shown; x: 80; y: 392; width: 698; height: 3; color: "#bbb" }
            Caps { visible: fc.shown; x: 24; y: 412; text: root.t(fc.flipped ? fc.decks[fc.deckIx].a.split(" → ")[0] : fc.decks[fc.deckIx].b.split(" → ")[0]).toUpperCase(); color: "#999" }
            Serif { visible: fc.shown; x: 30; width: 798; y: 450; height: 280; text: fc.cur ? (fc.flipped ? fc.cur.f : fc.cur.b) : ""; color: root.blue
                    font.pixelSize: root.fs(text.length > 40 ? 52 : text.length > 18 ? 70 : 96); horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; minimumPixelSize: 30 }
            MouseArea { anchors.fill: parent; onClicked: fc.shown = true }
        }
        Btn { visible: !fc.shown; y: 840; width: 858; height: 130; size: 40; filled: true; label: root.t("Show answer"); onClicked: fc.shown = true }
        Row { visible: fc.shown; y: 840; spacing: 18
            Rectangle { width: 420; height: 130; radius: 14; color: "#f7d0d2"; border.width: 4; border.color: root.accent
                Text { anchors.centerIn: parent; text: root.t("Missed"); font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 88; text: root.t("back to box 1"); font.family: root.sans; font.pixelSize: root.fs(20); color: "#555" }
                MouseArea { anchors.fill: parent; onClicked: fc.answer(false) } }
            Rectangle { id: gotBtn; readonly property int nb: Math.min(5, parent.parent.box + 1)
                width: 420; height: 130; radius: 14; color: "#d6eedc"; border.width: 4; border.color: root.green
                Text { anchors.centerIn: parent; text: root.t("Got it"); font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                Text { anchors.horizontalCenter: parent.horizontalCenter; y: 88; text: root.t("box %1, %2", gotBtn.nb, fc.when(gotBtn.nb)); font.family: root.sans; font.pixelSize: root.fs(20); color: "#555" }
                MouseArea { anchors.fill: parent; onClicked: fc.answer(true) } }
        }
        Btn { y: 1000; width: 274; label: root.t("End session"); onClicked: { fc.mode = "home"; fc.refresh() } }
    }

    // ---------- done ----------
    Column {
        visible: fc.mode === "done"
        anchors.top: hd.bottom; anchors.topMargin: 60; width: 858; spacing: 30
        Serif { width: 858; horizontalAlignment: Text.AlignHCenter; text: root.t("Session complete"); font.pixelSize: root.fs(72); font.weight: Font.DemiBold }
        Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 40
            Column { Text { text: fc.nRight; font.family: root.serif; font.pixelSize: root.fs(120); color: root.green; anchors.horizontalCenter: parent.horizontalCenter }
                     Caps { text: root.t("GOT IT"); anchors.horizontalCenter: parent.horizontalCenter } }
            Column { Text { text: fc.nWrong; font.family: root.serif; font.pixelSize: root.fs(120); color: root.accent; anchors.horizontalCenter: parent.horizontalCenter }
                     Caps { text: root.t("MISSED"); anchors.horizontalCenter: parent.horizontalCenter } } }
        Text { width: 858; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26); color: "#555"
               text: fc.cnt[fc.deckIx] ? root.t("%1 due again today, %2 new cards left in this deck.", fc.cnt[fc.deckIx].due, fc.cnt[fc.deckIx].fresh) : "" }
        Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
            Btn { width: 300; height: 110; label: root.t("Decks"); onClicked: fc.mode = "home" }
            Btn { width: 300; height: 110; label: root.t("Study more"); filled: true; onClicked: { fc.start(fc.deckIx); if (fc.mode === "done") fc.mode = "home" } } }
    }

    // ---------- add ----------
    Item {
        visible: fc.mode === "add"
        anchors.top: hd.bottom; width: 858; height: 900
        Caps { x: 4; y: 14; text: root.t("FRONT"); color: fc.field === 0 ? root.blue : "#777" }
        Rectangle { y: 44; width: 858; height: 150; radius: 14; border.width: fc.field === 0 ? 5 : 2; border.color: fc.field === 0 ? root.blue : "#999"
            Serif { x: 20; width: 818; height: parent.height; text: fc.tf; font.pixelSize: root.fs(52); verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; minimumPixelSize: 28 }
            MouseArea { anchors.fill: parent; onClicked: fc.pickField(0) } }
        Caps { x: 4; y: 214; text: root.t("BACK"); color: fc.field === 1 ? root.blue : "#777" }
        Rectangle { y: 244; width: 858; height: 150; radius: 14; border.width: fc.field === 1 ? 5 : 2; border.color: fc.field === 1 ? root.blue : "#999"
            Serif { x: 20; width: 818; height: parent.height; text: fc.tb; font.pixelSize: root.fs(52); verticalAlignment: Text.AlignVCenter; wrapMode: Text.WordWrap; fontSizeMode: Text.Fit; minimumPixelSize: 28 }
            MouseArea { anchors.fill: parent; onClicked: fc.pickField(1) } }
        Row { y: 420; spacing: 14
            Btn { width: 274; label: root.t("Save card"); filled: fc.tf.trim().length > 0 && fc.tb.trim().length > 0; dim: !filled; onClicked: fc.addCard() }
            Btn { width: 274; label: root.t("Done"); onClicked: { fc.mode = "home"; fc.refresh() } }
            Btn { width: 274; label: root.t("Swap"); onClicked: { var t = fc.tf; fc.tf = fc.tb; fc.tb = t; kb.text = fc.field ? fc.tb : fc.tf } } }
        Caps { y: 540; x: 4; text: root.t("%1 CARDS IN MY DECK. TYPE THE FRONT, TAP BACK, THEN SAVE.", fc.custom.length); color: "#777"; font.pixelSize: root.fs(18); font.letterSpacing: 1 }
    }
    Keyboard { id: kb; visible: fc.mode === "add" && fc.kbOn; anchors.bottom: parent.bottom
        onTextChanged: { if (fc.field === 0) fc.tf = text; else fc.tb = text }
        onEnter: { if (fc.field === 0) fc.pickField(1); else fc.addCard() }
        onHide: fc.kbOn = false }

    // ---------- manage ----------
    Column {
        visible: fc.mode === "manage"
        anchors.top: hd.bottom; anchors.topMargin: 10; spacing: 8
        Repeater { model: 7
            Rectangle {
                readonly property var cd: fc.custom[fc.mpage * 7 + index]
                width: 858; height: 112; radius: 12; border.width: 2; border.color: "#999"; visible: cd !== undefined
                Serif { x: 18; y: 8; width: 600; text: parent.cd ? parent.cd.f : ""; font.pixelSize: root.fs(40); elide: Text.ElideRight }
                Serif { x: 18; y: 56; width: 600; text: parent.cd ? parent.cd.b : ""; font.pixelSize: root.fs(36); color: root.blue; elide: Text.ElideRight }
                Btn { anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; width: 190; height: 80; size: 28
                      label: parent.cd && fc.pendDel === parent.cd.k ? root.t("Sure?") : root.t("Delete"); filled: !!parent.cd && fc.pendDel === parent.cd.k
                      onClicked: { if (!parent.cd) return; if (fc.pendDel === parent.cd.k) fc.delCard(parent.cd.k); else fc.pendDel = parent.cd.k } }
            }
        }
        Row { spacing: 14
            Btn { width: 274; label: root.t("‹ Prev"); dim: fc.mpage === 0; onClicked: if (fc.mpage > 0) { fc.mpage--; fc.pendDel = "" } }
            Btn { width: 274; label: root.t("Decks"); filled: true; onClicked: { fc.mode = "home"; fc.refresh() } }
            Btn { width: 274; label: root.t("Next ›"); dim: (fc.mpage + 1) * 7 >= fc.custom.length; onClicked: if ((fc.mpage + 1) * 7 < fc.custom.length) { fc.mpage++; fc.pendDel = "" } } }
        Caps { text: root.t("PAGE %1 OF %2", fc.mpage + 1, Math.max(1, Math.ceil(fc.custom.length / 7))); color: "#777" }
    }
}

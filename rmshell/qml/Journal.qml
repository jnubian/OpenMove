import QtQuick
import "Journal.js" as J
Item {
    id: jr
    property var entries: ({})
    property string mode: "month"               // month | write | read
    property string sel: ""                     // selected date key
    property int vy: 2026
    property int vm: 0
    property string draft: ""
    property bool dirty: false
    property int rpage: 0
    readonly property string todayKey: J.key(root.now.getFullYear(), root.now.getMonth(), root.now.getDate())
    // t: "January"  // t: "February"  // t: "March"  // t: "April"  // t: "May"  // t: "June"  // t: "July"  // t: "August"  // t: "September"  // t: "October"  // t: "November"  // t: "December"
    readonly property var months: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    readonly property var st: J.stats(entries, todayKey)
    readonly property string selText: entries[sel] || ""
    function save() { sys.writeData("journal", JSON.stringify(entries)) }
    function label(k) { var p = J.parseKey(k), f = root.setting("region.dateFormat", "dmy"), mn = (i18n.lang === "en" ? months[p.m].slice(0, 3) : root.fmtDate(new Date(p.y, p.m, p.d), "MMM")).toUpperCase()
        return f === "mdy" ? mn + " " + p.d + ", " + p.y : f === "ymd" ? p.y + "-" + J.pad(p.m + 1) + "-" + J.pad(p.d) : p.d + " " + mn + " " + p.y }
    function longLabel(k) { var p = J.parseKey(k), f = root.setting("region.dateFormat", "dmy")
        return root.fmtDate(new Date(p.y, p.m, p.d), f === "mdy" ? "dddd MMMM d yyyy" : f === "ymd" ? "dddd yyyy-MM-dd" : "dddd d MMMM yyyy") }
    function select(k) { sel = k; var p = J.parseKey(k); vy = p.y; vm = p.m }
    function openWrite() { if (sel > todayKey) return; kb.text = selText; kb.shift = kb.text.length === 0 || /[.!?]\s*$/.test(kb.text); draft = selText; dirty = false; mode = "write" }
    function commit() {
        if (dirty) {
            var o = JSON.parse(JSON.stringify(entries))
            if (draft.trim()) o[sel] = draft; else delete o[sel]
            entries = o; save(); dirty = false
        }
    }
    function closeWrite() { commit(); mode = "month" }
    function openRead(k) { select(k); rpage = 0; mode = "read" }
    function shiftMonth(n) { var d = new Date(vy, vm + n, 1); vy = d.getFullYear(); vm = d.getMonth() }
    Component.onCompleted: {
        try { entries = JSON.parse(sys.readData("journal") || "{}") } catch (e) { entries = ({}) }
        select(todayKey)
    }
    Component.onDestruction: commit()

    AppHeader { id: hd; title: root.t("Journal"); note: root.t("%1 DAY STREAK", st.streak) }

    // ---------------- month ----------------
    Item {
        visible: jr.mode === "month"
        anchors.top: hd.bottom; width: 858; height: 1400
        Rectangle { y: 10; width: 858; height: 180; radius: 16; color: "#fbf3e0"; border.width: 2; border.color: root.amber
            Caps { x: 22; y: 14; text: (jr.sel === jr.todayKey ? root.t("TODAY'S PROMPT") : root.t("PROMPT FOR %1", jr.label(jr.sel))); color: "#8a6a14"; font.pixelSize: root.fs(18) }
            Text { x: 22; y: 46; width: 814; height: 120; text: root.t(J.prompt(jr.sel)); wrapMode: Text.WordWrap; elide: Text.ElideRight; maximumLineCount: 3
                   font.family: root.serif; font.pixelSize: root.fs(44); font.italic: true; verticalAlignment: Text.AlignVCenter } }
        Row { y: 204; spacing: 8
            Btn { width: 100; height: 76; size: 40; label: "‹"; onClicked: jr.shiftMonth(-1) }
            Serif { width: 442; height: 76; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: root.t(jr.months[jr.vm]) + " " + jr.vy; font.pixelSize: root.fs(54); font.weight: Font.DemiBold }
            Btn { width: 100; height: 76; size: 40; label: "›"; onClicked: jr.shiftMonth(1) }
            Btn { width: 192; height: 76; size: 28; label: root.t("Today"); onClicked: jr.select(jr.todayKey) } }
        Row { y: 292; x: 2
            Repeater { model: 7
                Caps { readonly property int dow: (root.weekStart + index) % 7
                       width: 122; horizontalAlignment: Text.AlignHCenter; text: [root.t("SUN"), root.t("MON"), root.t("TUE"), root.t("WED"), root.t("THU"), root.t("FRI"), root.t("SAT")][dow]; font.pixelSize: root.fs(18); color: dow === 0 || dow === 6 ? root.accent : "#777" } } }
        Grid { y: 322; x: 2; columns: 7
            Repeater { model: 42
                Rectangle {
                    readonly property int dnum: index - J.startOffset(jr.vy, jr.vm, root.weekStart) + 1
                    readonly property bool inMonth: dnum >= 1 && dnum <= J.daysIn(jr.vy, jr.vm)
                    readonly property string k: inMonth ? J.key(jr.vy, jr.vm, dnum) : ""
                    readonly property bool has: inMonth && (jr.entries[k] || "").length > 0
                    readonly property bool isSel: inMonth && k === jr.sel
                    width: 122; height: 90
                    visible: index < 35 || J.startOffset(jr.vy, jr.vm, root.weekStart) + J.daysIn(jr.vy, jr.vm) > 35
                    color: "white"; border.width: isSel ? 5 : 1; border.color: isSel ? "black" : "#ccc"
                    Rectangle { visible: parent.has; anchors.fill: parent; anchors.margins: 6; radius: 10; color: "#d6eedc"; border.width: 2; border.color: root.green }
                    Text { visible: parent.inMonth; x: 12; y: 6; text: parent.dnum; font.family: root.sans; font.pixelSize: root.fs(30); font.weight: parent.k === jr.todayKey ? Font.Bold : Font.Normal
                           color: parent.k === jr.todayKey ? root.accent : parent.k > jr.todayKey ? "#aaa" : "black" }
                    Text { visible: parent.has; anchors.right: parent.right; anchors.rightMargin: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                           text: J.wordCount(jr.entries[parent.k]); font.family: root.sans; font.pixelSize: root.fs(18); color: root.green }
                    Rectangle { visible: parent.k === jr.todayKey; anchors.left: parent.left; anchors.leftMargin: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 10; width: 28; height: 5; color: root.accent }
                    MouseArea { anchors.fill: parent; enabled: parent.inMonth; onClicked: jr.sel = parent.k }
                }
            }
        }
        Rectangle { y: 902; width: 858; height: 270; radius: 16; border.width: 3
            Caps { x: 22; y: 14; text: jr.label(jr.sel) + "  ·  " + (jr.selText ? root.t("%1 WORDS", J.wordCount(jr.selText)) : root.t("NO ENTRY")); color: jr.selText ? root.green : "#777"; font.pixelSize: root.fs(18) }
            Text { x: 22; y: 46; width: 814; height: 130; wrapMode: Text.WordWrap; elide: Text.ElideRight; maximumLineCount: 3
                   text: jr.selText ? jr.selText.replace(/\n+/g, "  ") : (jr.sel > jr.todayKey ? root.t("This day has not happened yet.") : root.t("Nothing written. Tap Write to start."))
                   font.family: root.serif; font.pixelSize: root.fs(36); color: jr.selText ? "black" : "#999" }
            Row { x: 14; y: 176; spacing: 12
                Btn { width: 400; height: 80; size: 30; filled: jr.sel <= jr.todayKey; dim: jr.sel > jr.todayKey; label: jr.selText ? root.t("Edit entry") : root.t("Write entry"); onClicked: jr.openWrite() }
                Btn { width: 400; height: 80; size: 30; dim: !jr.selText; label: root.t("Read"); onClicked: if (jr.selText) jr.openRead(jr.sel) } } }
        Text { y: 1190; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#777"; lineHeight: 1.2
               text: (jr.st.count === 1 ? root.t("1 entry") : root.t("%1 entries", jr.st.count)) + "  ·  " + root.t("%1 words in total  ·  green days have an entry", jr.st.words) }
    }

    // ---------------- write ----------------
    Item {
        visible: jr.mode === "write"
        anchors.top: hd.bottom; anchors.bottom: parent.bottom; width: 858
        Caps { x: 4; y: 8; text: jr.longLabel(jr.sel).toUpperCase(); font.pixelSize: root.fs(18); color: "#555" }
        Text { x: 4; y: 38; width: 850; height: 104; wrapMode: Text.WordWrap; elide: Text.ElideRight; maximumLineCount: 2; verticalAlignment: Text.AlignVCenter
               text: root.t(J.prompt(jr.sel)); font.family: root.serif; font.pixelSize: root.fs(38); font.italic: true; color: "#8a6a14" }
        Rectangle { id: box; y: 150; width: 858; height: parent.height - 150 - 104 - kb.height - 10; border.width: 3; radius: 12; clip: true
            Text { x: 18; width: 822; anchors.bottom: parent.bottom; anchors.bottomMargin: 14; wrapMode: Text.WordWrap
                   text: jr.draft + "|"; font.family: root.serif; font.pixelSize: root.fs(40) } }
        Row { anchors.bottom: parent.bottom; anchors.bottomMargin: kb.height + 8; spacing: 12
            Btn { width: 220; height: 92; size: 30; label: root.t("Save"); filled: true; onClicked: jr.closeWrite() }
            Btn { width: 220; height: 92; size: 30; label: root.t("Discard"); onClicked: { jr.dirty = false; jr.mode = "month" } }
            Serif { width: 394; height: 92; horizontalAlignment: Text.AlignRight; verticalAlignment: Text.AlignVCenter; text: J.wordCount(jr.draft) === 1 ? root.t("1 word") : root.t("%1 words", J.wordCount(jr.draft)); font.pixelSize: root.fs(40) } }
    }
    Keyboard { id: kb; visible: jr.mode === "write"; anchors.bottom: parent.bottom
        onTextChanged: { if (jr.mode === "write") { jr.draft = text; jr.dirty = true } }
        onEnter: { if (text.length < 20000) { text += "\n"; shift = true } }
        onHide: jr.closeWrite() }

    // ---------------- read ----------------
    Item {
        id: rd
        visible: jr.mode === "read"
        anchors.top: hd.bottom; anchors.bottom: parent.bottom; width: 858
        readonly property int lineH: 54
        readonly property int pageH: Math.floor((height - 230) / lineH) * lineH
        readonly property int pages: Math.max(1, Math.ceil(body.contentHeight / Math.max(1, pageH)))
        Serif { y: 4; width: 858; text: jr.longLabel(jr.sel); font.pixelSize: root.fs(50); font.weight: Font.DemiBold }
        Caps { y: 70; text: root.t("%1 WORDS", J.wordCount(jr.selText)); color: root.green; font.pixelSize: root.fs(18) }
        Item { y: 108; width: 858; height: rd.pageH; clip: true
            Text { id: body; width: 858; y: -jr.rpage * rd.pageH; text: jr.selText; wrapMode: Text.WordWrap
                   font.family: root.serif; font.pixelSize: root.fs(42); lineHeightMode: Text.FixedHeight; lineHeight: rd.lineH } }
        Row { anchors.bottom: parent.bottom; anchors.bottomMargin: 110; spacing: 12; visible: rd.pages > 1
            Btn { width: 274; height: 80; size: 28; label: root.t("‹ Page"); dim: jr.rpage === 0; onClicked: if (jr.rpage > 0) jr.rpage-- }
            Serif { width: 274; height: 80; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: (jr.rpage + 1) + " / " + rd.pages; font.pixelSize: root.fs(36) }
            Btn { width: 274; height: 80; size: 28; label: root.t("Page ›"); dim: jr.rpage >= rd.pages - 1; onClicked: if (jr.rpage < rd.pages - 1) jr.rpage++ } }
        Row { anchors.bottom: parent.bottom; spacing: 12
            Btn { width: 205; size: 28; label: root.t("‹ Older"); readonly property string t: J.adjacent(jr.entries, jr.sel, -1); dim: t === ""; onClicked: if (t) jr.openRead(t) }
            Btn { width: 205; size: 28; label: root.t("Newer ›"); readonly property string t: J.adjacent(jr.entries, jr.sel, 1); dim: t === ""; onClicked: if (t) jr.openRead(t) }
            Btn { width: 205; size: 28; label: root.t("Edit"); filled: true; onClicked: jr.openWrite() }
            Btn { width: 205; size: 28; label: root.t("Back"); onClicked: jr.mode = "month" } }
    }
}

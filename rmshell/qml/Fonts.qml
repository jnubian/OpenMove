import QtQuick
// Fonts: pick the launcher's two fonts. "Text" is the serif role (headings, articles, most body text),
// "Labels" the sans role (buttons, captions, small caps). Your own fonts come from the phone page or a USB
// copy into fonts/user (see fonts.h). Stored as fonts.serif / fonts.sans in config.json; "" = built-in.
// TEXT SIZE scales all text up to 72 px (fonts.size, 0.85–1.15; see root.fs in Main.qml).
// Screenshot hook: "app:Fonts#sans" opens the Labels tab.
Item {
    id: fp
    property string role: root.page.split("#")[1] === "sans" ? "sans" : "serif"
    property int pg: 0
    property string confirm: ""          // file waiting for a second tap on Remove
    readonly property int per: 5
    readonly property var fams: fonts.families
    readonly property int pages: Math.max(1, Math.ceil(fams.length / per))
    readonly property string builtIn: role === "serif" ? "EB Garamond" : "Noto Sans"
    readonly property string cur: role === "serif" ? root.serif : root.sans
    function filesOf(f) { var u = fonts.uploaded, out = []; for (var i = 0; i < u.length; i++) if (u[i].family === f) out.push(u[i].file); return out }
    readonly property var unreadable: fonts.uploaded.filter(function (u) { return !u.family }).map(function (u) { return u.file })
    function pick(f) { root.touch(); console.log("[fonts] pick " + f + " role " + role); root.setSetting("fonts." + role, f === builtIn ? "" : f); root.refreshFonts(); console.log("[fonts] after save: serif=" + root.serif + " sans=" + root.sans + " cfg=" + root.setting("fonts." + role, "?")) }
    onRoleChanged: { pg = Math.max(0, Math.floor(fams.indexOf(cur) / per)); confirm = "" }
    Component.onCompleted: { console.log("[fonts] families=" + JSON.stringify(fams) + " included=" + JSON.stringify(fonts.included) + " cur=" + cur); pg = Math.max(0, Math.floor(fams.indexOf(cur) / per)) }

    Header { id: hd; title: root.t("Fonts") }
    Row {
        id: tabs; anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 18
        Btn { width: 420; height: 84; size: 28; label: root.t("Text"); filled: fp.role === "serif"; onClicked: fp.role = "serif" }
        Btn { width: 420; height: 84; size: 28; label: root.t("Labels & buttons"); filled: fp.role === "sans"; onClicked: fp.role = "sans" }
    }
    // what the two choices look like together
    Rectangle {
        id: preview; anchors.top: tabs.bottom; anchors.topMargin: 22; width: 858; height: pcol.height + 44
        radius: 16; border.width: 3; color: "white"
        Column {
            id: pcol; x: 26; y: 22; width: 806; spacing: 12
            Text { width: 806; elide: Text.ElideRight; text: root.t("The quick brown fox"); font.family: root.serif; font.pixelSize: root.fs(52); font.weight: Font.DemiBold }
            Text { width: 806; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(30); lineHeight: 1.1
                   text: root.t("Jumps over the lazy dog. Pack my box with five dozen liquor jugs: 0123456789.") }
            Row { spacing: 14
                Btn { width: 250; height: 72; size: 26; label: root.t("New game") }
                Btn { width: 250; height: 72; size: 26; label: root.t("Settings"); filled: true }
                Caps { anchors.verticalCenter: parent.verticalCenter; text: root.t("UPDATED %1", "22:00"); color: "#777"; font.pixelSize: root.fs(18) } }
        }
    }
    Text {
        id: hint; anchors.top: preview.bottom; anchors.topMargin: 18; width: 858; wrapMode: Text.WordWrap
        font.family: root.sans; font.pixelSize: root.fs(22); color: "#666"
        text: fp.role === "serif" ? root.t("Text: headings, articles, books and most of the words on screen.")
                                  : root.t("Labels: buttons, captions and the small capitals.")
    }
    SetChoice {
        id: size; anchors.top: hint.bottom; anchors.topMargin: 14
        label: root.t("TEXT SIZE"); path: "fonts.size"; dflt: 1
        options: [[0.85, root.t("Smallest")], [0.92, root.t("Small")], [1, root.t("Normal")], [1.08, root.t("Large")], [1.15, root.t("Largest")]]
    }
    Column {
        id: list; anchors.top: size.bottom; anchors.topMargin: 10; width: 858
        Repeater {
            model: fp.fams.slice(fp.pg * fp.per, fp.pg * fp.per + fp.per)
            Item {
                width: 858; height: 112
                readonly property bool on: fp.cur === modelData
                readonly property var files: fp.filesOf(modelData)
                readonly property string file: files.length ? files[0] : ""
                Rectangle { anchors.bottom: parent.bottom; width: 858; height: 2; color: "#ccc" }
                Text { x: 0; width: 60; anchors.verticalCenter: parent.verticalCenter; text: parent.on ? "✓" : ""
                       font.family: root.sans; font.pixelSize: root.fs(40); font.weight: Font.Bold }
                Column { x: 60; width: parent.file ? 590 : 798; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                    Text { width: parent.width; elide: Text.ElideRight; text: modelData; font.family: modelData; font.pixelSize: root.fs(44) }
                    Caps { text: modelData === fp.builtIn ? root.t("BUILT IN · DEFAULT") : fonts.included.indexOf(modelData) >= 0 && !parent.parent.file ? root.t("INCLUDED") : parent.parent.files.length > 1 ? root.t("YOURS · %1 FILES", parent.parent.files.length) : parent.parent.file ? root.t("YOURS · %1", parent.parent.file.toUpperCase()) : root.t("BUILT IN")
                           color: "#888"; font.pixelSize: root.fs(16); width: parent.width; elide: Text.ElideRight } }
                MouseArea { anchors.fill: parent; onClicked: fp.pick(modelData) }
                Btn { visible: parent.file !== ""; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                      width: 190; height: 72; size: 24; label: fp.confirm === parent.file ? root.t("Sure?") : root.t("Remove"); filled: fp.confirm === parent.file
                      onClicked: { root.touch(); if (fp.confirm !== parent.file) { fp.confirm = parent.file; return }
                                   fp.confirm = ""; var fs = parent.files; for (var i = 0; i < fs.length; i++) fonts.remove(fs[i]); if (fp.pg >= fp.pages) fp.pg = fp.pages - 1 } }
            }
        }
    }
    Text {
        anchors.bottom: nav.top; anchors.bottomMargin: 18; width: 858; wrapMode: Text.WordWrap
        font.family: root.sans; font.pixelSize: root.fs(22); color: "#666"
        text: (fp.unreadable.length ? root.t("Couldn't read %1.", fp.unreadable.join(", ")) + " " : "")
              + root.t("Add your own .ttf or .otf fonts on the phone page (Settings › Phone page), or copy them over USB to %1. Wide fonts can cut off some labels.", fonts.dir)
    }
    Row {
        id: nav; anchors.bottom: parent.bottom; spacing: 18
        Btn { width: 200; label: "‹"; dim: fp.pg === 0; onClicked: if (fp.pg > 0) fp.pg-- }
        Text { width: 222; height: 96; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
               text: (fp.pg + 1) + " / " + fp.pages; font.family: root.sans; font.pixelSize: root.fs(28) }
        Btn { width: 200; label: "›"; dim: fp.pg >= fp.pages - 1; onClicked: if (fp.pg < fp.pages - 1) fp.pg++ }
        Btn { width: 182; label: root.t("Reset"); size: 28; dim: root.setting("fonts.serif", "") === "" && root.setting("fonts.sans", "") === "" && root.textScale === 1
              onClicked: { root.touch(); root.setSetting("fonts", { serif: "", sans: "", size: 1 }) } }
    }
}

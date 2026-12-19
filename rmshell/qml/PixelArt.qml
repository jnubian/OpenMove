import QtQuick
import "PixelArtCore.js" as Pa
Item {
    id: pa
    readonly property int cs: 24
    property var slots: ["", "", "", "", "", ""]
    property int slot: 0
    property string art: Pa.blank()
    property string undoArt: ""
    property int tool: 0                 // 0 pen, 1 fill, 2 erase
    property int colorIdx: 0
    property int mirror: 0               // 0 off, 1 left-right, 2 four-way
    property int lastCell: -1
    function slotArt(i) { return slots[i] && slots[i].length === Pa.N * Pa.N ? slots[i] : Pa.blank() }
    function persist() {
        var s = slots.slice(); s[slot] = art; slots = s
        sys.writeData("pixelart", JSON.stringify({ slots: slots, slot: slot, color: colorIdx, mirror: mirror }))
    }
    function pick(i) { persist(); slot = i; art = slotArt(i); undoArt = ""; persist() }
    function chr() { return tool === 2 ? "." : Pa.chOf(colorIdx) }
    function apply(mx, my, first) {
        var x = Math.floor(mx / cs), y = Math.floor(my / cs)
        if (x < 0 || y < 0 || x >= Pa.N || y >= Pa.N) return
        var i = y * Pa.N + x
        if (!first && i === lastCell) return
        lastCell = i
        if (tool === 1) { if (first) art = Pa.fill(art, x, y, chr()) }
        else art = Pa.paint(art, x, y, chr(), mirror)
    }
    onArtChanged: cv.requestPaint()
    Component.onCompleted: {
        try { var o = JSON.parse(sys.readData("pixelart") || "null")
            if (o && o.slots) { slots = o.slots; slot = o.slot || 0; colorIdx = o.color || 0; mirror = o.mirror || 0; art = slotArt(slot) } } catch (e) {}
    }
    AppHeader { id: hd; title: root.t("Pixel Art"); note: root.t("SLOT %1", pa.slot + 1) + " · " + (pa.mirror === 0 ? root.t("NO MIRROR") : pa.mirror === 1 ? root.t("MIRROR L-R") : root.t("MIRROR 4-WAY")) }
    Rectangle {
        id: board; anchors.top: hd.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter
        width: pa.cs * Pa.N + 4; height: width; color: "white"; border.width: 2; border.color: "black"
        Canvas {
            id: cv; x: 2; y: 2; width: pa.cs * Pa.N; height: width
            onPaint: {
                var ctx = getContext("2d"), s = pa.cs, a = pa.art
                ctx.fillStyle = "#ffffff"; ctx.fillRect(0, 0, width, height)
                for (var k = 0; k < a.length; k++) { var ch = a.charAt(k); if (ch === ".") continue
                    ctx.fillStyle = Pa.COLORS[parseInt(ch, 36)]; ctx.fillRect((k % Pa.N) * s, Math.floor(k / Pa.N) * s, s, s) }
                ctx.fillStyle = "#dddddd"
                for (var i = 1; i < Pa.N; i++) { ctx.fillRect(i * s, 0, 1, height); ctx.fillRect(0, i * s, width, 1) }
                if (pa.mirror >= 1) { ctx.fillStyle = "#d4141c"; ctx.fillRect(width / 2 - 1, 0, 2, height) }
                if (pa.mirror >= 2) { ctx.fillStyle = "#d4141c"; ctx.fillRect(0, height / 2 - 1, width, 2) }
            }
        }
        MouseArea {
            anchors.fill: parent; anchors.margins: 2
            onPressed: function(m) { pa.undoArt = pa.art; pa.lastCell = -1; pa.apply(m.x, m.y, true) }
            onPositionChanged: function(m) { if (pa.tool !== 1) pa.apply(m.x, m.y, false) }
            onReleased: pa.persist()
        }
    }
    Grid {
        id: sw; anchors.top: board.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; columns: 6; spacing: 6
        Repeater { model: Pa.COLORS.length
            Rectangle { width: 138; height: 72; color: Pa.COLORS[index]; radius: 10
                border.width: pa.colorIdx === index && pa.tool !== 2 ? 7 : 2; border.color: pa.colorIdx === index && pa.tool !== 2 ? "#1f5fbf" : "black"
                Text { visible: pa.colorIdx === index && pa.tool !== 2; anchors.centerIn: parent; text: "✓"; font.family: "Noto Sans"; font.pixelSize: 36; color: index < 3 || index === 5 || index === 7 || index === 8 ? "white" : "black" }
                MouseArea { anchors.fill: parent; onClicked: { pa.colorIdx = index; if (pa.tool === 2) pa.tool = 0; pa.persist() } } } }
    }
    Column {
        anchors.top: sw.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
        Row { spacing: 6
            Btn { width: 138; height: 80; size: 28; label: root.t("Pen"); filled: pa.tool === 0; onClicked: pa.tool = 0 }
            Btn { width: 138; height: 80; size: 28; label: root.t("Fill"); filled: pa.tool === 1; onClicked: pa.tool = 1 }
            Btn { width: 138; height: 80; size: 28; label: root.t("Erase"); filled: pa.tool === 2; onClicked: pa.tool = 2 }
            Btn { width: 138; height: 80; size: 28; label: pa.mirror === 0 ? root.t("Mirror") : pa.mirror === 1 ? root.t("L-R") : root.t("4-way"); filled: pa.mirror > 0; onClicked: { pa.mirror = (pa.mirror + 1) % 3; cv.requestPaint(); pa.persist() } }
            Btn { width: 138; height: 80; size: 28; label: root.t("Undo"); dim: pa.undoArt === ""; onClicked: if (pa.undoArt !== "") { pa.art = pa.undoArt; pa.undoArt = ""; pa.persist() } }
            Btn { width: 138; height: 80; size: 28; label: root.t("Clear"); onClicked: { pa.undoArt = pa.art; pa.art = Pa.blank(); pa.persist() } }
        }
        Row { spacing: 6
            Repeater { model: 6
                Btn { width: 138; height: 80; size: 28; label: root.t("Slot %1", index + 1); filled: pa.slot === index
                      dim: pa.slot !== index && (!pa.slots[index] || Pa.isBlank(pa.slots[index])); onClicked: pa.pick(index) } }
        }
    }
}

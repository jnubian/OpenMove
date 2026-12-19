import QtQuick
// Shared paged frequency list used by the radio pages.
// rows: [[label, value], ...] from RadioData.js
Item {
    id: rl
    property string title
    property string subtitle: ""
    property string back: "apps"
    property var rows: []
    property int perPage: 18
    property int pageNo: 0
    readonly property int pages: Math.max(1, Math.ceil(rows.length / perPage))

    AppHeader { id: hd; title: rl.title; note: rl.subtitle; back: rl.back }

    Column {
        anchors.top: hd.bottom; anchors.topMargin: 18; spacing: 8
        Repeater {
            model: rl.rows.slice(rl.pageNo * rl.perPage, (rl.pageNo + 1) * rl.perPage)
            Rectangle {
                width: 858; height: 68; radius: 12; border.width: 2; border.color: "#d0d0d0"; color: "white"
                Serif { x: 20; width: 470; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                        text: modelData[0]; font.pixelSize: root.fs(30); font.weight: Font.DemiBold }
                Text { anchors.right: parent.right; anchors.rightMargin: 20; anchors.verticalCenter: parent.verticalCenter
                       text: modelData[1]; font.family: root.sans; font.pixelSize: root.fs(28); font.weight: Font.DemiBold }
            }
        }
    }

    Row {
        visible: rl.pages > 1
        y: 1520; spacing: 14
        Btn { width: 190; height: 84; size: 30; label: root.t("‹ Prev"); dim: rl.pageNo <= 0
              onClicked: if (rl.pageNo > 0) rl.pageNo-- }
        Text { anchors.verticalCenter: parent.verticalCenter; width: 120; horizontalAlignment: Text.AlignHCenter
               text: (rl.pageNo + 1) + " / " + rl.pages; font.family: root.sans; font.pixelSize: root.fs(30) }
        Btn { width: 190; height: 84; size: 30; label: root.t("Next ›"); dim: rl.pageNo >= rl.pages - 1
              onClicked: if (rl.pageNo < rl.pages - 1) rl.pageNo++ }
    }
}

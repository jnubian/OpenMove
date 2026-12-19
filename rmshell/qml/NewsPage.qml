import QtQuick
Item {
    id: np
    property int pageNo: 0
    onPageNoChanged: root.newsPageNo = pageNo
    Connections { target: root; function onPageTurn(d) { np.pageNo = Math.max(0, Math.min(np.pages - 1, np.pageNo + d)) } }   // page turners and keyboards (Main.qml)
    readonly property int perPage: 4
    readonly property int pages: Math.max(1, Math.ceil(root.newsData.length / perPage))
    onPagesChanged: if (pageNo >= pages) pageNo = pages - 1
    Component.onCompleted: pageNo = root.newsPageNo
    property int pageAtRefresh: 0
    Header { id: hdr; title: root.t("News") }
    Item {
        anchors.top: hdr.bottom; anchors.topMargin: 20
        anchors.bottom: navRow.top; anchors.bottomMargin: 12
        width: parent.width
        clip: true
    Column {
        width: parent.width; spacing: 26
        Text {
            visible: root.newsData.length === 0
            text: root.t("No headlines yet. Connect to Wi-Fi and tap Refresh.")
            font.family: root.sans; font.pixelSize: root.fs(32); width: parent.width; wrapMode: Text.WordWrap
        }
        Repeater {
            model: root.newsData.slice(np.pageNo * np.perPage, (np.pageNo + 1) * np.perPage)
            Item {
                width: 858; height: nc.height
                Column {
                id: nc; width: 858; spacing: 4
                Text { text: modelData.feed.toUpperCase(); font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; color: "#555"; font.letterSpacing: 2 }
                Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
                       text: modelData.title; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold }
                Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                       text: modelData.summary || ""; visible: text !== "" && text !== modelData.title
                       font.family: root.sans; font.pixelSize: root.fs(24); color: "#333" }
            }
                MouseArea { anchors.fill: parent; onClicked: root.openReader(modelData.title, modelData.feed, modelData.summary || "", modelData.link || "") }
            }
        }
    }
    }
    Row {
        id: navRow
        anchors.bottom: parent.bottom; spacing: 22
        Button { label: root.t("‹ Prev"); width: 230; onClicked: np.pageNo = Math.max(0, np.pageNo - 1) }
        Text { text: (np.pageNo + 1) + " / " + np.pages; font.family: root.sans; font.pixelSize: root.fs(32); width: 150; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter }
        Button { label: root.t("Next ›"); width: 230; onClicked: np.pageNo = Math.min(np.pages - 1, np.pageNo + 1) }
        Button { label: root.t("Refresh"); width: 182; size: 28; onClicked: { sys.refreshNews(); np.pageAtRefresh = np.pageNo; reload.restart() } }
    }
    Timer { id: reload; interval: 25000; onTriggered: { sys.refresh(); if (np.pageNo === np.pageAtRefresh) np.pageNo = 0 } }
}

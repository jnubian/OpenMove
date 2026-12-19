import QtQuick
Item {
    id: h
    property string title
    property string note
    property string back: "apps"
    // rules sheet: qml/rules/<AppName>.qml (an Item with `property string text`), shown via the Rules button
    readonly property string appName: root.page.indexOf("app:") === 0 ? root.page.slice(4).split("#")[0] : root.page
    property bool rulesOpen: false
    width: 858; height: 120
    Component.onCompleted: if (root.page.indexOf("#rules") > 0 && hasRules) rulesOpen = true
    z: rulesOpen ? 1000 : 0
    readonly property url rulesUrl: Qt.resolvedUrl("rules/" + h.appName + ".qml")
    Loader { id: rulesSrc; source: sys.fileExists(h.rulesUrl) ? h.rulesUrl : ""; visible: false }
    readonly property bool hasRules: rulesSrc.status === Loader.Ready && rulesSrc.item && rulesSrc.item.text !== undefined
    Rectangle { width: h.width; height: h.height; color: "black" }
    Btn { id: bk; label: root.backLabel(h.back); width: 220; anchors.verticalCenter: parent.verticalCenter; onClicked: root.go(root.backTo(h.back)) }
    TextMetrics { id: tmBig; font.family: "Noto Sans"; font.pixelSize: 62; font.weight: Font.DemiBold; text: h.title }
    TextMetrics { id: tmNote; font.family: "Noto Sans"; font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: 3; text: h.note }
    readonly property real titleRoom: (h.hasRules ? 528 : 610) - (h.note ? Math.min(tmNote.width + 40, 380) : 0)
    Text { id: ttl; anchors.left: bk.right; anchors.leftMargin: 28; anchors.verticalCenter: parent.verticalCenter
           width: Math.min(implicitWidth, Math.max(300, h.titleRoom)); elide: Text.ElideRight
           text: h.title; color: "white"; font.family: "Noto Sans"; font.pixelSize: tmBig.width <= h.titleRoom ? 62 : tmBig.width * 0.74 <= h.titleRoom ? 46 : 40; font.weight: Font.DemiBold }
    Btn { id: rb; visible: h.hasRules; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 70; height: 70; radius: 35; size: 36; label: "?"
          onClicked: { rp.pageNo = 0; h.rulesOpen = true } }
    Caps { anchors.left: ttl.right; anchors.leftMargin: 28; anchors.right: h.hasRules ? rb.left : parent.right; anchors.rightMargin: h.hasRules ? 18 : 0
           anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight; text: h.note; color: "#bbb"
           font.pixelSize: 18; font.letterSpacing: 3; wrapMode: Text.NoWrap }
    Rectangle {
        id: rp
        visible: h.rulesOpen
        property int pageNo: 0
        readonly property int lineH: 44
        // whole lines per page: body is shorter on the first page (title row), so measure it as if the title were always there
        readonly property int pageH: Math.floor((body.height - (pageNo === 0 ? 0 : 76)) / lineH) * lineH
        readonly property int pages: Math.max(1, Math.ceil(txt.contentHeight / Math.max(1, pageH)))
        width: 858; height: h.parent ? h.parent.height : 1600; color: "white"
        // the sheet covers the whole window width, so nothing of the game shows at the edges
        Rectangle { z: -1; x: h.mapFromItem(null, 0, 0).x; y: h.mapFromItem(null, 0, 0).y; width: root.width; height: root.height; color: "white"
                    MouseArea { anchors.fill: parent } }
        MouseArea { anchors.fill: parent }                     // swallow taps meant for the game underneath
        Btn { id: cl; label: "‹ Back to game"; width: 300; y: 12; onClicked: h.rulesOpen = false }
        Caps { anchors.right: parent.right; anchors.verticalCenter: cl.verticalCenter; text: "HOW TO PLAY"; color: root.blue }
        Text { id: rt; anchors.top: cl.bottom; anchors.topMargin: 26; width: 858; text: h.title; font.family: "Noto Sans"; font.pixelSize: 58; font.weight: Font.DemiBold
               visible: rp.pageNo === 0; height: rp.pageNo === 0 ? 76 : 0 }
        Item {
            id: body; clip: true; anchors.top: rt.bottom; anchors.topMargin: 20; anchors.bottom: nav.top; anchors.bottomMargin: 20; width: 858
            Item { width: 858; height: rp.pageH; clip: true
            Text { id: txt; width: 858; y: -rp.pageNo * rp.pageH; wrapMode: Text.WordWrap; textFormat: Text.StyledText
                   text: h.hasRules ? rulesSrc.item.text.replace(/\n/g, "<br>") : ""
                   font.family: "Noto Sans"; font.pixelSize: 31; lineHeightMode: Text.FixedHeight; lineHeight: rp.lineH }
            }
        }
        Row { id: nav; anchors.bottom: parent.bottom; spacing: 22
            Btn { label: "‹ Prev"; width: 260; dim: rp.pageNo === 0; onClicked: rp.pageNo = Math.max(0, rp.pageNo - 1) }
            Text { text: (rp.pageNo + 1) + " / " + rp.pages; font.family: "Noto Sans"; font.pixelSize: 32; width: 294; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter }
            Btn { label: "Next ›"; width: 260; dim: rp.pageNo >= rp.pages - 1; onClicked: rp.pageNo = Math.min(rp.pages - 1, rp.pageNo + 1) } }
    }
}

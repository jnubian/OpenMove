import QtQuick
// A playing card. rank 1–13 (A..K), suit 0–3 (♠ ♥ ♦ ♣)
Rectangle {
    id: c
    property int rank: 1
    property int suit: 0
    property bool up: true
    property bool picked: false
    property real s: 1                                   // scale
    readonly property string rankText: ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][rank] || ""
    readonly property string suitText: ["♠", "♥", "♦", "♣"][suit] || ""
    readonly property color ink: suit === 1 || suit === 2 ? root.accent : "black"
    width: 120 * s; height: 168 * s; radius: 12 * s
    // back design: dots, lattice, stripes, noir, linen, checks (setting cards.back; backId overrides, e.g. in the picker)
    property string backId: ""
    readonly property string back: backs[backId || root.setting("cards.back", "dots")] ? (backId || root.setting("cards.back", "dots")) : "dots"
    readonly property var backs: ({ dots: ["#1f4f99", "#8fb0e6"], lattice: ["#b3202a", "#f1c4c4"], stripes: ["#1f6b45", "#a9d6b8"],
                                    noir: ["#111111", "#ffffff"], linen: ["#f4ecd8", "#2a2a2a"], checks: ["#5b2a86", "#cdb3e6"] })
    readonly property color bg: backs[back][0]
    readonly property color fg: backs[back][1]
    color: up ? "white" : bg
    border.width: picked ? 7 * s : 3 * s; border.color: picked ? root.accent : "black"
    Loader { active: !c.up; anchors.fill: parent; sourceComponent: ({ dots: dots, lattice: lattice, stripes: stripes, noir: noir, linen: linen, checks: checks })[c.back] }
    Component { id: dots
        Item { anchors.fill: parent
            Grid { anchors.centerIn: parent; columns: 4; spacing: 10 * c.s
                Repeater { model: 20; Rectangle { width: 12 * c.s; height: 12 * c.s; radius: 6 * c.s; color: c.fg } } } } }
    Component { id: lattice
        Item { anchors.fill: parent
            Grid { anchors.centerIn: parent; columns: 3; spacing: 8 * c.s
                Repeater { model: 15; Item { width: 24 * c.s; height: 24 * c.s
                    Rectangle { anchors.centerIn: parent; width: 17 * c.s; height: 17 * c.s; rotation: 45; color: index % 2 ? c.fg : "transparent"; border.width: 2 * c.s; border.color: c.fg } } } } } }
    Component { id: stripes
        Item { anchors.fill: parent
            Column { anchors.centerIn: parent; spacing: 8 * c.s
                Repeater { model: 10; Rectangle { width: 92 * c.s; height: 8 * c.s; radius: 4 * c.s; color: c.fg } } } } }
    Component { id: noir
        Item { anchors.fill: parent
            Rectangle { anchors.fill: parent; anchors.margins: 8 * c.s; radius: 6 * c.s; color: "transparent"; border.width: 2 * c.s; border.color: c.fg }
            Rectangle { anchors.centerIn: parent; width: 30 * c.s; height: 30 * c.s; rotation: 45; color: "transparent"; border.width: 2 * c.s; border.color: c.fg } } }
    Component { id: linen
        Item { anchors.fill: parent
            Repeater { model: 4; Rectangle { anchors.fill: parent; anchors.margins: (8 + index * 9) * c.s; radius: (6 - index) * c.s; color: "transparent"; border.width: (index % 2 ? 1 : 2) * c.s; border.color: c.fg } }
            Rectangle { anchors.centerIn: parent; width: 14 * c.s; height: 14 * c.s; rotation: 45; color: c.fg } } }
    Component { id: checks
        Item { anchors.fill: parent
            Grid { anchors.centerIn: parent; columns: 5; spacing: 0
                Repeater { model: 35; Rectangle { width: 17 * c.s; height: 17 * c.s; color: (index % 5 + Math.floor(index / 5)) % 2 ? c.fg : "transparent" } } } } }
    Column {
        visible: c.up; x: 9 * c.s; y: 6 * c.s; spacing: -8 * c.s
        Text { text: c.rankText; color: c.ink; font.family: root.sans; font.weight: Font.Bold; font.pixelSize: root.fs(34 * c.s); anchors.horizontalCenter: parent.horizontalCenter }
        Text { text: c.suitText; color: c.ink; font.family: "Noto Sans"; font.pixelSize: 28 * c.s; anchors.horizontalCenter: parent.horizontalCenter }
    }
    Text { visible: c.up; anchors.centerIn: parent; anchors.verticalCenterOffset: 18 * c.s; anchors.horizontalCenterOffset: 12 * c.s
           text: c.rank > 10 ? c.rankText : c.suitText; color: c.ink
           font.family: c.rank > 10 ? root.serif : "Noto Sans"; font.weight: Font.DemiBold; font.pixelSize: (c.rank > 10 ? 84 : 72) * c.s }
}

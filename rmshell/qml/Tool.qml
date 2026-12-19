import QtQuick
Rectangle {
    id: tl
    property string label
    property bool active: false
    property bool enabled2: true
    signal clicked
    height: 84; radius: 10
    color: active ? "black" : "white"
    border.color: enabled2 ? "black" : "#bbb"; border.width: 2
    Text { anchors.centerIn: parent; text: tl.label; font.family: root.sans; font.pixelSize: root.fs(tl.label.length > 5 ? 22 : 25); font.weight: Font.DemiBold
           color: tl.active ? "white" : (tl.enabled2 ? "black" : "#aaa") }
    MouseArea { anchors.fill: parent; onClicked: { root.touch(); if (tl.enabled2) tl.clicked() } }
}

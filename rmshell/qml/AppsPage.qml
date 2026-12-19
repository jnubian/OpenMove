import QtQuick
Item {
    Header { id: aph; title: root.appsTab === 0 ? root.t("All apps") : root.t(root.appTabs[root.appsTab][0]) }
    Row {
        id: apTabs; anchors.top: aph.bottom; anchors.topMargin: 4; spacing: 6
        Repeater { model: root.appTabs
            Rectangle { width: 128; height: 76; radius: 14; color: root.appsTab === index ? "black" : "white"; border.width: 3; border.color: "black"
                Text { anchors.centerIn: parent; width: parent.width - 14; horizontalAlignment: Text.AlignHCenter; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 14
                       text: root.t(modelData[0]); font.family: root.sans; font.weight: Font.DemiBold; font.pixelSize: root.fs(26); color: root.appsTab === index ? "white" : "black" }
                MouseArea { anchors.fill: parent; onClicked: root.appsTab = index } } } }
    Column {
        anchors.top: apTabs.bottom; anchors.topMargin: 20; spacing: 14
        Repeater {
            model: root.appTabs[root.appsTab][1].map(function (sec) { return [sec[0], sec[1].filter(function (a) { return !root.appHidden(a[1]) })] })
                                              .filter(function (sec) { return sec[1].length > 0 })
            Column {
                spacing: 6
                Row {
                    spacing: 14
                    Rectangle { width: 14; height: 14; radius: 7; color: [root.accent, root.blue, root.green, root.amber][(index + root.appsTab) % 4]; anchors.verticalCenter: parent.verticalCenter }
                    Caps { text: root.t(modelData[0]).toUpperCase() }
                }
                Grid {
                    columns: 4; columnSpacing: 12; rowSpacing: 0
                    Repeater {
                        model: modelData[1]
                        Item {
                            width: (858 - 36) / 4; height: 84
                            Rectangle { width: parent.width; height: 2; color: "black" }
                            Text { anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 4; width: parent.width - 10; elide: Text.ElideRight
                                   text: root.t(modelData[0]); font.family: root.serif; font.pixelSize: root.fs(28)
                                   wrapMode: Text.WrapAtWordBoundaryOrAnywhere; maximumLineCount: 2; lineHeight: 0.85 }
                            MouseArea { anchors.fill: parent
                                        onClicked: modelData[1] === "sleep" ? root.goSleep() : root.go(modelData[1]) }
                        }
                    }
                }
            }
        }
    }
}

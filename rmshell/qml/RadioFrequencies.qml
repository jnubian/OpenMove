import QtQuick
// Radio Frequencies: the list of radio pages, shown as the 7th item of Survival.
Item {
    id: rf
    AppHeader { id: hd; title: root.t("Radio Frequencies"); note: root.t("NYC AREA"); back: "apps" }

    Column {
        anchors.top: hd.bottom; anchors.topMargin: 16; spacing: 10
        Repeater {
            model: [["Emergency Frequencies", "app:NyEmergencyFrequencies", "Nationwide · NOAA · marine · aviation"],
                    ["NYC Repeaters", "app:NyRepeaters", "Amateur radio · 2m & 70cm"],
                    ["Marine VHF", "app:MarineVHF", "New York harbor channels"],
                    ["Airband", "app:Airband", "JFK · LGA · EWR · 118–137 MHz AM"]]
            Rectangle {
                width: 858; height: 110; radius: 14; border.width: 3; border.color: "black"; color: "white"
                Serif { x: 26; y: 14; text: modelData[0]; font.pixelSize: root.fs(38); font.weight: Font.DemiBold }
                Text { x: 26; y: 64; text: modelData[2]; color: "#555"; font.family: root.sans; font.pixelSize: root.fs(24) }
                Text { anchors.right: parent.right; anchors.rightMargin: 26; anchors.verticalCenter: parent.verticalCenter
                       text: "›"; font.family: root.sans; font.pixelSize: root.fs(56) }
                MouseArea { anchors.fill: parent; onClicked: root.go(modelData[1]) }
            }
        }
    }
}

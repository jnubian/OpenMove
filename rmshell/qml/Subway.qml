import QtQuick 2.0

// Live platform countdowns for Roosevelt Island (MTA data via nyc-subway-status.com).
Item {
    id: sub
    width: 858

    readonly property var arrivals: feed.data && feed.data.data && feed.data.data.arrivals ? feed.data.data.arrivals : null
    readonly property var up: arrivals && arrivals.uptown ? arrivals.uptown : []
    readonly property var down: arrivals && arrivals.downtown ? arrivals.downtown : []

    function minutes(t) {
        var m = Math.max(0, Math.round(t || 0))
        return m === 0 ? "NOW" : String(m)
    }
    function lineColor(route) {
        return route === "R" ? "#F6BC26" : "#EB6800"
    }
    function fetchedAt() {
        if (!feed.data || !feed.data._meta || !feed.data._meta.timestamp) return ""
        var d = new Date(feed.data._meta.timestamp)
        return isNaN(d.getTime()) ? "" : root.clock(d)
    }
    function refresh() { feed.load() }

    Net { id: feed; url: "https://nyc-subway-status.com/api/stops/roosevelt-island" }
    Connections { target: feed; function onStatusChanged() { console.log("[subway] fetch status: " + feed.status) } }
    Component.onCompleted: feed.load()
    Timer { interval: 60000; repeat: true; running: true; onTriggered: feed.load() }

    Btn { x: 858 - 216; y: 28; width: 200; height: 64; size: 26; label: root.t("Refresh")
          onClicked: sub.refresh() }
    AppHeader {
        id: hd
        title: "Subway"
        note: feed.status === "ok" ? "LIVE " + sub.fetchedAt()
            : feed.status === "cached" ? "SAVED " + sub.fetchedAt()
            : feed.status === "error" ? "NO SIGNAL" : "LOADING"
    }

    Column {
        anchors.top: hd.bottom
        anchors.topMargin: 18
        Repeater {
            model: [
                { label: "UPTOWN  /  QUEENS", list: sub.up },
                { label: "DOWNTOWN  /  BROOKLYN", list: sub.down }
            ]
            Column {
                width: 858
                Caps { text: modelData.label; color: "#777"; font.pixelSize: 20; font.letterSpacing: 3 }

                Repeater {
                    model: modelData.list.slice(0, 5)
                    Item {
                        width: 858
                        height: 112
                        Rectangle {
                            x: 0; y: 12; width: 96; height: 80; radius: 12
                            color: sub.lineColor(modelData.route_id)
                            Text { anchors.centerIn: parent; text: modelData.route_id || "?"
                                   color: "white"; font.family: "Noto Sans"; font.pixelSize: 48; font.weight: Font.Bold }
                        }
                        Text { x: 118; y: 12; width: 500; text: modelData.headsign || ""
                               font.family: "Noto Sans"; font.pixelSize: 36; elide: Text.ElideRight }
                        Caps { x: 118; y: 68; text: "NEXT TRAIN"; color: "#777"; font.pixelSize: 16; font.letterSpacing: 2 }
                        Text { anchors.right: parent.right; y: 8
                               text: sub.minutes(modelData.minutes_away)
                               font.family: "Noto Sans"; font.pixelSize: 62; font.weight: Font.Bold
                               color: modelData.minutes_away <= 2 ? root.accent : "black" }
                        Caps { anchors.right: parent.right; y: 82; text: "MIN"; color: "#777"; font.pixelSize: 16 }
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ddd" }
                    }
                }
                Caps { visible: modelData.list.length === 0; height: 70; text: "No trains announced"
                       color: "#777"; font.pixelSize: 22 }
            }
        }
    }

    Btn { label: "SUBWAY MAP ›"; width: 858; anchors.bottom: parent.bottom; anchors.bottomMargin: 120
          onClicked: root.go("app:SubwayMap") }
    Btn { label: "Refresh"; anchors.bottom: parent.bottom; anchors.bottomMargin: 16
          onClicked: sub.refresh() }
    Caps { anchors.bottom: parent.bottom; anchors.bottomMargin: 34; anchors.right: parent.right
           text: "MTA  /  ROOSEVELT ISLAND"; color: "#999"; font.pixelSize: 16; font.letterSpacing: 2 }
}

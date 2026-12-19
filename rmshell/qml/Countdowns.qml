import QtQuick
Item {
    id: cd
    function nextDate(m, d) { var y = root.now.getFullYear(), t = new Date(y, m, d); if (t < new Date(y, root.now.getMonth(), root.now.getDate())) t = new Date(y + 1, m, d); return t }
    function nextHoliday(name) {
        var y = root.now.getFullYear(), today = new Date(y, root.now.getMonth(), root.now.getDate())
        for (var yy = y; yy <= y + 1; yy++) { var h = root.holidays(yy); for (var i = 0; i < h.length; i++) if (h[i][1] === name && h[i][0] >= today) return h[i][0] }
        return null
    }
    function weekend() { var d = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()); while (d.getDay() !== 6) d.setDate(d.getDate() + 1); return d }
    property var events: []
    property string evKey: ""
    function refreshEvents() { evKey = root.fmtDate(root.now, "yyyyMMdd"); events = computeEvents() }
    Component.onCompleted: refreshEvents()
    Connections { target: root; function onNowChanged() { if (root.fmtDate(root.now, "yyyyMMdd") !== cd.evKey) cd.refreshEvents() } }
    // t: "Weekend"
    // t: "Sinterklaas"
    // t: "Christmas"
    // t: "New Year"
    // t: "Valentine's Day"
    // t: "Easter"
    // t: "King's Day"
    // t: "Liberation Day"
    // t: "Summer"
    // t: "Halloween"
    // t: "Winter"
    function computeEvents() {
        var l = [["Weekend", weekend()], ["Sinterklaas", nextHoliday("Sinterklaas")], ["Christmas", nextHoliday("Christmas Day")],
                 ["New Year", nextDate(0, 1)], ["Valentine's Day", nextDate(1, 14)], ["Easter", nextHoliday("Easter Sunday")],
                 ["King's Day", nextHoliday("King's Day")], ["Liberation Day", nextHoliday("Liberation Day")], ["Summer", nextDate(5, 21)],
                 ["Halloween", nextDate(9, 31)], ["Winter", nextDate(11, 21)]]
        l = l.filter(function(e) { return e[1] !== null })
        var today = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate())
        l = l.map(function(e) { return [e[0], e[1], Math.round((e[1] - today) / 86400000)] })
        l.sort(function(a, b) { return a[2] - b[2] })
        return l
    }
    AppHeader { id: hd; title: root.t("Countdowns") }
    Column {
        anchors.top: hd.bottom; anchors.topMargin: 10
        Repeater {
            model: cd.events
            Item {
                width: 858; height: index === 0 ? 220 : 116
                Rectangle { width: parent.width; height: index === 0 ? 3 : 1; color: index === 0 ? "black" : "#ccc" }
                Column { anchors.verticalCenter: parent.verticalCenter; spacing: 2
                    Serif { text: root.t(modelData[0]); font.pixelSize: root.fs(index === 0 ? 60 : 40); font.weight: index === 0 ? Font.DemiBold : Font.Normal }
                    Caps { text: root.fmtDate(modelData[1], root.setting("region.dateFormat", "dmy") === "mdy" ? "ddd MMM d yyyy" : root.setting("region.dateFormat", "dmy") === "ymd" ? "ddd yyyy-MM-dd" : "ddd d MMM yyyy").toUpperCase(); color: "#777"; font.pixelSize: root.fs(20) } }
                Row { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 12
                    Text { text: modelData[2] === 0 ? root.t("Today") : modelData[2]; font.family: root.serif; font.weight: Font.DemiBold
                           font.pixelSize: root.fs(index === 0 ? 150 : 70); color: modelData[2] === 0 ? root.accent : "black" }
                    Caps { anchors.baseline: parent.children[0].baseline; text: modelData[2] === 0 ? "" : (modelData[2] === 1 ? root.t("DAY") : root.t("DAYS")); color: "#777" } }
            }
        }
    }
}

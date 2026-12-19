import QtQuick
Item {
    id: quick
    Connections { target: sys; function onWifiChanged() { quick.wifi = sys.wifiEnabled() } }   // the real state, once nmcli answers
    z: 1000
    anchors.fill: parent
    visible: false
    property bool wifi: true
    function open() { wifi = sys.wifiEnabled(); cpuBtn.f = sys.cpuFast(); sys.refresh(); visible = true }
    MouseArea { anchors.fill: parent; onClicked: quick.visible = false }   // tap outside closes
    Rectangle { anchors.fill: parent; color: "black"; opacity: 0.25 }
    Rectangle {
        id: qcard
        x: 24; y: 0; width: root.width - 48; height: qcol.height + 64
        color: "white"; border.color: "black"; border.width: 3; radius: 0
        MouseArea { anchors.fill: parent }                                   // swallow taps on the card
        Column {
            id: qcol
            x: 32; y: 32; width: parent.width - 64; spacing: 22
            Item {
                width: parent.width; height: 60
                Text { anchors.verticalCenter: parent.verticalCenter; text: root.clock(root.now); font.family: root.serif; font.pixelSize: root.fs(54); font.weight: Font.DemiBold }
                Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                       text: root.caps((sys.battery >= 0 ? (sys.charging ? root.t("%1% charging", sys.battery) : sys.battery + "%") : "")
                                     + (sys.marker >= 0 ? "  ·  " + root.t("Marker %1%", sys.marker) : "") + "  ·  " + (quick.wifi ? (sys.wifiName ? root.t("Wi-Fi %1", sys.wifiName) : root.t(sys.network)) : root.t("Wi-Fi off")))
                       font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; font.letterSpacing: 2 }
            }
            // front light
            Row {
                visible: sys.light >= 0; spacing: 8
                Text { width: 110; height: 64; verticalAlignment: Text.AlignVCenter; text: root.t("LIGHT"); font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; font.letterSpacing: 2 }
                Repeater {
                    model: 10
                    Rectangle { width: 52; height: 64; border.color: "black"; border.width: 2; color: sys.light >= (index + 1) * 10 - 5 ? "black" : "white"
                                MouseArea { anchors.fill: parent; anchors.margins: -3; onClicked: sys.light = (index + 1) * 10 } }
                }
                Rectangle { width: 92; height: 64; border.color: "black"; border.width: 2; color: sys.light === 0 ? "black" : "white"
                            Text { anchors.centerIn: parent; text: root.t("OFF"); font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; color: sys.light === 0 ? "white" : "black" }
                            MouseArea { anchors.fill: parent; onClicked: sys.light = 0 } }
            }
            Grid {
                columns: 3; spacing: 14
                readonly property real bw: (qcol.width - 28) / 3
                Button { width: parent.bw; height: 110; size: 26; filled: quick.wifi; label: root.t("Wi-Fi") + "\n" + (quick.wifi ? root.t("on") : root.t("off"))
                         onClicked: { sys.setWifi(!quick.wifi); quick.wifi = sys.wifiEnabled() } }
                Button { visible: bt.available; width: parent.bw; height: visible ? 110 : 0; size: 26
                         readonly property int conn: bt.devices.filter(function (d) { return d.connected }).length
                         filled: bt.state === "on" || bt.state === "starting"
                         label: root.t("Bluetooth") + "\n" + (bt.state === "starting" ? root.t("starting…") : bt.state === "stopping" ? root.t("stopping…") : bt.state === "on" ? (conn ? root.t("%1 connected", conn) : root.t("on")) : root.t("off"))
                         onClicked: { var on = !(bt.state === "on" || bt.state === "starting"); root.setSetting("bt.on", on); bt.setOn(on) } }
                Button { width: parent.bw; height: 110; size: 26
                         readonly property int m: root.setting("power.autoSleep", 15)
                         filled: m > 0; label: root.t("Auto-sleep") + "\n" + (m > 0 ? root.t("%1 min", m) : root.t("off"))
                         onClicked: { var o = [0, 5, 15, 30, 60], i = o.indexOf(m); root.setSetting("power.autoSleep", o[(i + 1) % o.length]) } }
                Button { width: parent.bw; height: 110; size: 26
                         readonly property bool c: root.setting("power.coverSleep", true)
                         filled: c; label: root.t("Cover sleep") + "\n" + (c ? root.t("on") : root.t("off"))
                         onClicked: root.setSetting("power.coverSleep", !c) }
                Button { id: cpuBtn; width: parent.bw; height: 110; size: 26
                         property bool f: sys.cpuFast()
                         filled: f; label: root.t("Fast CPU") + "\n" + (f ? root.t("on") : root.t("off"))
                         onClicked: { sys.setCpuFast(!f); f = sys.cpuFast() } }
                Button { visible: player.source !== ""; width: parent.bw; height: visible ? 110 : 0; size: 24; filled: player.state === "playing"
                         label: (player.state === "playing" ? root.t("❚❚ Pause") : root.t("▶ Play")) + "\n" + (player.source === "radio" ? player.artist : player.title).slice(0, 14)
                         onClicked: player.toggle() }
                Button { visible: browser.portal; width: parent.bw; height: visible ? 110 : 0; size: 26; filled: true; label: root.t("Wi-Fi login") + "\n" + root.t("Open")
                         onClicked: { quick.visible = false; root.openBrowser("portal") } }
                Button { width: parent.bw; height: 110; size: 26; label: root.t("Clean\nscreen")
                         onClicked: { quick.visible = false; cleanFlash.start() } }
                Button { width: parent.bw; height: 110; size: 26; label: root.t("Sleep\nnow"); filled: true
                         onClicked: root.goSleep() }
                Button { width: parent.bw; height: 90; size: 26; label: root.t("Home"); onClicked: { quick.visible = false; root.go("home") } }
                Button { width: parent.bw; height: 90; size: 26; label: root.t("Settings"); onClicked: { quick.visible = false; root.go("app:Settings") } }
                Button { width: parent.bw; height: 90; size: 26; label: root.t("Notebooks"); onClicked: sys.openNotebooks() }
            }
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.t("Tap outside to close"); font.family: root.serif; font.pixelSize: root.fs(24); color: "#666" }
        }
    }
}

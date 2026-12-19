import QtQuick
// Settings › Wi-Fi & network: current network + tap a saved network to switch to it.
// The QML side only writes a request file; the wifi-switch daemon (wifi-switch.sh,
// started at boot) polls it and writes wifi-list.json / wifi-result.json back.
Column {
    id: nw
    width: 858; spacing: 18
    property var nets: []
    property string active: ""
    property string ip: ""
    property string msg: "Scanning for networks…"
    property bool busy: true
    property double reqT: 0
    property bool wifi: sys.wifiEnabled()

    function request(mode, ssid) {
        reqT = Date.now()
        busy = true
        msg = mode === "connect" ? "Connecting to " + ssid + "…" : "Scanning for networks…"
        sys.writeData("wifi-request", JSON.stringify({ mode: mode, ssid: ssid || "", t: reqT }))
    }
    function poll() {
        nw.wifi = sys.wifiEnabled()
        try {
            var r = JSON.parse(sys.readData("wifi-result") || "null")
            if (r) {
                if (r.active) active = r.active
                if (r.ip) ip = r.ip
                if (r.t === nw.reqT && nw.busy) { busy = false; if (r.msg) msg = r.msg }
            }
        } catch (e) {}
        try {
            var l = JSON.parse(sys.readData("wifi-list") || "null")
            if (l && l.length) nets = l
        } catch (e) {}
    }
    Timer { interval: 2000; running: nw.visible; repeat: true; onTriggered: nw.poll() }
    Component.onCompleted: { poll(); request("list", "") }

    SetToggle { label: "WI-FI"; on: nw.wifi
                note: "Off saves a little battery. News, weather and downloads need it."
                onToggled: function (v) { sys.setWifi(v); nw.wifi = sys.wifiEnabled() } }
    Item {
        width: 858; height: 92
        Column {
            spacing: 4
            Text { text: active ? active : "Not connected"; font.family: root.serif; font.pixelSize: 46; font.weight: Font.DemiBold }
            Text { text: (sys.network || "") + (ip ? "  ·  " + ip : ""); font.family: root.sans; font.pixelSize: 26; color: "#666" }
        }
        Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
               text: busy ? "…" : "↻"; font.pixelSize: 44; font.family: root.sans; color: "#444" }
        MouseArea { anchors.fill: parent; onClicked: { root.touch(); if (!nw.busy) nw.request("list", "") } }
    }
    Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: 26; color: "#444"; text: nw.msg }
    Repeater {
        model: nw.nets
        Item {
            width: 858; height: 104
            Rectangle { width: 858; height: 2; color: "black" }
            Text { x: 0; y: 14; text: modelData.s; font.family: root.serif; font.pixelSize: 40; font.weight: Font.DemiBold }
            Text { x: 0; y: 66; font.family: root.sans; font.pixelSize: 26; color: "#666"
                   text: (modelData.cur ? "Connected · " : "") + modelData.sig + "% signal"
                         + (modelData.saved ? " · saved" : "") + (modelData.sec && modelData.sec !== "--" ? " · " + modelData.sec : "") }
            Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                   text: modelData.cur ? "●" : "›"; font.pixelSize: modelData.cur ? 34 : 56; font.family: root.sans }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    root.touch()
                    if (nw.busy) { nw.msg = "Working…" }
                    else if (modelData.cur) { nw.msg = "Already connected to " + modelData.s }
                    else nw.request("connect", modelData.s)
                }
            }
        }
    }
    Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: 24; color: "#555"
            text: "Tap a saved network to switch to it — the tablet stays on that network until you tap another. Brand-new networks still need a first join (with password) from the stock Settings or the wallpaper menu, after which they show as saved here." }
}

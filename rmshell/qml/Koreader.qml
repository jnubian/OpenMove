import QtQuick
// KOReader launcher: KOReader runs inside the stock interface via AppLoad/xovi,
// so this page asks the koreader-switch daemon to hand the screen back to
// stock (with xovi started), then you tap sidebar AppLoad -> KOReader.
Item {
    id: kr
    property double reqT: 0
    property bool busy: false
    property string msg: ""
    function openKO() {
        reqT = Date.now(); busy = true
        msg = "Switching to the stock interface..."
        sys.writeData("koreader-request", JSON.stringify({ t: reqT }))
    }
    function poll() {
        try {
            var r = JSON.parse(sys.readData("koreader-result") || "null")
            if (r && r.t === reqT && busy) {
                busy = false
                msg = r.ok ? "Stock interface is starting - tap the sidebar AppLoad icon, then KOReader."
                           : "Switch failed - try again, or swipe down and tap Notebooks instead."
            }
        } catch (e) {}
    }
    Timer { interval: 1500; repeat: true; running: kr.visible; onTriggered: kr.poll() }

    AppHeader { id: hd; title: "KOReader" }
    Column {
        anchors.top: hd.bottom; anchors.topMargin: 24; width: 858; spacing: 20
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: 32; color: "#333"
                text: "KOReader (EPUB, PDF, OPDS and more) runs in the stock interface via AppLoad. Tap the button below: OpenMove hands the screen back to stock with xovi started. Then open the sidebar, tap AppLoad, and launch KOReader." }
        Btn { width: 858; height: 110; size: 34; label: busy ? "Switching..." : "Open KOReader"; filled: true; dim: busy
              onClicked: if (!kr.busy) kr.openKO() }
        Text { width: 858; wrapMode: Text.WordWrap; font.family: "Noto Sans"; font.pixelSize: 26; color: "#555"; text: kr.msg }
        Serif { width: 858; wrapMode: Text.WordWrap; font.pixelSize: 26; color: "#777"
                text: "To come back here, hold three fingers on the screen in the stock interface, or swipe-down and tap Notebooks from OpenMove later." }
    }
}

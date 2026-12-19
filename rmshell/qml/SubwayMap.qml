import QtQuick
import Rmshell 1.0
// NYC Subway map as a high-resolution tile canvas (rendered at 300 dpi from
// the official MTA schematic diagram PDF installed on the tablet). Tiles load
// on demand around the viewport, so station names stay near native resolution
// while panning. Drag to pan, + / - to zoom, borough buttons jump to an area.
Item {
    id: sm
    readonly property int imgW: 6900
    readonly property int imgH: 8400
    readonly property string tileDir: dp.home + "/data/subway-tiles"
    property real zoom: 0.8
    property real panX: 0
    property real panY: 0
    property real lastX: 0
    property real lastY: 0
    property var tiles: []
    property bool tilesMissing: false

    DocPaths { id: dp }

    function buildTiles() {
        var arr = [], xs = [0, 1000, 2000, 3000, 4000, 5000, 5750], ys = [0, 1200, 2400, 3600, 4800, 6000, 7000], c, r
        for (r = 0; r < ys.length; r++) for (c = 0; c < xs.length; c++)
            arr.push({ c: c, r: r, ox: xs[c], oy: ys[r], w: Math.min(1150, imgW - xs[c]), h: Math.min(1400, imgH - ys[r]) })
        tiles = arr
        tilesMissing = !sys.fileExists(tileDir + "/t0-0.png")
    }
    function tileUrl(m) {
        var sx = m.ox * zoom + panX, sy = m.oy * zoom + panY
        var vis = sx < view.width && sx + m.w * zoom > 0 && sy < view.height && sy + m.h * zoom > 0
        return vis ? "file://" + tileDir + "/t" + m.c + "-" + m.r + ".png" : ""
    }
    function clampPan() {
        var cw = imgW * zoom, ch = imgH * zoom
        panX = cw <= view.width ? (view.width - cw) / 2 : Math.max(view.width - cw, Math.min(0, panX))
        panY = ch <= view.height ? (view.height - ch) / 2 : Math.max(view.height - ch, Math.min(0, panY))
    }
    function setView(z, cx, cy) {
        zoom = z
        panX = view.width / 2 - cx * imgW * z
        panY = view.height / 2 - cy * imgH * z
        clampPan()
    }
    function zoomBy(d) {
        var cx = (view.width / 2 - panX) / Math.max(1, imgW * zoom)
        var cy = (view.height / 2 - panY) / Math.max(1, imgH * zoom)
        setView(Math.max(0.1, Math.min(2.5, zoom + d)), cx, cy)
    }
    function preset(cx, cy) { setView(0.8, cx, cy) }
    function fullView() { setView(Math.min(view.width / imgW, view.height / imgH), 0.5, 0.5) }
    function openInitial() {
        var frag = String(root.page).split("#")[1] || ""
        if (frag === "brooklyn") preset(0.62, 0.82)
        else if (frag === "queens") preset(0.72, 0.40)
        else if (frag === "bronx") preset(0.24, 0.17)
        else if (frag === "staten") preset(0.16, 0.88)
        else if (frag === "full") fullView()
        else preset(0.30, 0.49)   // Manhattan / Roosevelt Island default
    }
    Component.onCompleted: { buildTiles(); initTimer.start() }
    Timer { id: initTimer; interval: 400; repeat: false; onTriggered: sm.openInitial() }

    AppHeader { id: hd; title: "Subway map"; back: "app:Subway"; note: "MTA · OFFLINE" }

    Item {
        id: view
        anchors.top: hd.bottom; anchors.topMargin: 8
        anchors.bottom: presets.top; anchors.bottomMargin: 8
        width: 858
        clip: true

        Rectangle { anchors.fill: parent; color: "white" }
        Item {
            id: canvas
            x: sm.panX; y: sm.panY
            width: sm.imgW; height: sm.imgH
            transformOrigin: Item.TopLeft
            transform: Scale { origin.x: 0; origin.y: 0; xScale: sm.zoom; yScale: sm.zoom }
            Repeater {
                model: sm.tiles
                Image {
                    x: modelData.ox; y: modelData.oy
                    width: modelData.w; height: modelData.h
                    fillMode: Image.Stretch
                    asynchronous: true
                    cache: true
                    smooth: true
                    source: sm.tileUrl(modelData)
                }
            }
        }
        Text {
            visible: sm.tilesMissing
            width: parent.width; wrapMode: Text.WordWrap; anchors.centerIn: parent
            font.family: root.sans; font.pixelSize: root.fs(28); color: root.accent
            text: "Map tiles are missing on the tablet."
        }
        MouseArea {
            anchors.fill: parent
            enabled: !sm.tilesMissing
            onPressed: { sm.lastX = mouseX; sm.lastY = mouseY }
            onPositionChanged: {
                sm.panX += mouseX - sm.lastX
                sm.panY += mouseY - sm.lastY
                sm.lastX = mouseX; sm.lastY = mouseY
                sm.clampPan()
            }
        }
    }

    Row {
        id: presets
        anchors.bottom: tools.top; anchors.bottomMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        Btn { width: 105; height: 72; size: 20; label: "Full"; onClicked: sm.fullView() }
        Btn { width: 155; height: 72; size: 20; label: "Manhattan"; onClicked: sm.preset(0.30, 0.49) }
        Btn { width: 145; height: 72; size: 20; label: "Brooklyn"; onClicked: sm.preset(0.62, 0.82) }
        Btn { width: 135; height: 72; size: 20; label: "Queens"; onClicked: sm.preset(0.72, 0.40) }
        Btn { width: 125; height: 72; size: 20; label: "Bronx"; onClicked: sm.preset(0.24, 0.17) }
        Btn { width: 135; height: 72; size: 20; label: "Staten"; onClicked: sm.preset(0.16, 0.88) }
    }

    Row {
        id: tools
        anchors.bottom: parent.bottom; anchors.bottomMargin: 14
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12
        Btn { width: 150; height: 76; size: 30; label: "−"; onClicked: sm.zoomBy(-0.2) }
        Caps { width: 200; height: 76; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
               text: "ZOOM " + Math.round(sm.zoom * 100) + "%"; font.pixelSize: root.fs(23); color: "#777" }
        Btn { width: 150; height: 76; size: 30; label: "+"; onClicked: sm.zoomBy(0.2) }
        Btn { width: 190; height: 76; size: 22; label: "Reset"; onClicked: sm.preset(0.30, 0.49) }
    }
}

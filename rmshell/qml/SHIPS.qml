import QtQuick
import "CoastData.js" as CD
import "DetailData.js" as DD
// SHIPS: live AIS vessels in the NYC area (Open Waters AIS, no key) on an
// OpenStreetMap-based CARTO map. Zoom steps the view radius from 2 nm down to
// 0.5 nm. Vessels are dots on the map; tap one for its full details.
Item {
    id: sp
    readonly property real cLat: 40.7712          // northern tip of Roosevelt Island
    readonly property real cLon: -73.9436
    readonly property var stepsNm: [5, 4, 3, 2, 1.5, 1, 0.75, 0.5]
    property int stepIx: 0
    readonly property real radiusNm: stepsNm[stepIx]
    readonly property real radiusKm: radiusNm * 1.852
    readonly property real boxKm: 5 * 1.852               // the AIS query covers the widest step
    readonly property real dLat: boxKm / 111.32
    readonly property real dLon: boxKm / (111.32 * Math.cos(cLat * Math.PI / 180))
    readonly property string url: "https://ais.openwaters.io/v1/vessels?bbox="
        + (cLat - dLat).toFixed(4) + "," + (cLon - dLon).toFixed(4) + ","
        + (cLat + dLat).toFixed(4) + "," + (cLon + dLon).toFixed(4)
    // map panel: fills the page under the zoom row
    readonly property int mapViewH: 1380
    readonly property int tileZ: Math.min(16, Math.round(13 + Math.log(2 / radiusNm) / Math.LN2))
    readonly property int tileCount: Math.pow(2, tileZ)
    readonly property int tileSize: 320                    // displayed tile size (native 256, slightly scaled)
    readonly property real worldPx: tileCount * tileSize
    readonly property real centerWX: (cLon + 180) / 360 * worldPx
    readonly property real centerWY: {
        var r = cLat * Math.PI / 180
        return (1 - Math.log(Math.tan(r) + 1 / Math.cos(r)) / Math.PI) / 2 * worldPx
    }
    property real panX: 0
    property real panY: 0
    property bool dragging: false
    readonly property real originX: centerWX - 858 / 2 + panX
    readonly property real originY: centerWY - mapViewH / 2 + panY
    function panBy(dx, dy) {
        panX = Math.max(-4000, Math.min(4000, panX + dx))
        panY = Math.max(-4000, Math.min(4000, panY + dy))
    }
    readonly property real mPerPx: 156543.03392 * Math.cos(cLat * Math.PI / 180) / Math.pow(2, tileZ) * (256 / tileSize)
    property int selIx: -1
    property double updatedAt: 0
    property int tick: 0
    readonly property string ageLabel: {
        var t = tick
        if (!updatedAt) return ""
        var s = Math.max(0, Math.round((new Date().getTime() - updatedAt) / 1000))
        return root.t("UPDATED %1 S AGO", s)
    }
    function vwx(lon) { return (lon + 180) / 360 * worldPx }
    function vwy(lat) { var r = lat * Math.PI / 180; return (1 - Math.log(Math.tan(r) + 1 / Math.cos(r)) / Math.PI) / 2 * worldPx }
    function latAtY(py) { return Math.atan(Math.sinh(Math.PI * (1 - 2 * py / worldPx))) * 180 / Math.PI }
    // land/water mask: rasterise the coastline, then flood-fill from the map
    // edges; what the fill reaches without crossing a coast is water.
    // Computed once per zoom level and cached.
    property var waterCache: ({})
    function waterGrid() {
        var key = tileZ + "_" + Math.round(originX / 4) + "_" + Math.round(originY / 4)
        if (waterCache[key]) return waterCache[key]
        var cell = 4, cols = Math.ceil(858 / cell), rows = Math.ceil(mapViewH / cell)
        var blocked = new Uint8Array(cols * rows)
        CD.segments().forEach(function (way) {
            for (var i = 0; i < way.length - 1; i++) {
                var x1 = vwx(way[i][0]) - originX, y1 = vwy(way[i][1]) - originY
                var x2 = vwx(way[i + 1][0]) - originX, y2 = vwy(way[i + 1][1]) - originY
                if ((x1 < -12 && x2 < -12) || (x1 > 870 && x2 > 870) || (y1 < -12 && y2 < -12) || (y1 > mapViewH + 12 && y2 > mapViewH + 12)) continue
                var steps = Math.max(1, Math.ceil(Math.max(Math.abs(x2 - x1), Math.abs(y2 - y1)) / 2.5))
                for (var s = 0; s <= steps; s++) {
                    var cx = Math.floor((x1 + (x2 - x1) * s / steps) / cell)
                    var cy = Math.floor((y1 + (y2 - y1) * s / steps) / cell)
                    if (cx >= 0 && cx < cols && cy >= 0 && cy < rows) blocked[cy * cols + cx] = 1
                }
            }
        })
        var water = new Uint8Array(cols * rows), queue = []
        function push(cx, cy) {
            if (cx < 0 || cx >= cols || cy < 0 || cy >= rows) return
            var i = cy * cols + cx
            if (blocked[i] || water[i]) return
            water[i] = 1; queue.push(i)
        }
        for (var x = 0; x < cols; x++) { push(x, 0); push(x, rows - 1) }
        for (var y = 0; y < rows; y++) { push(0, y); push(cols - 1, y) }
        while (queue.length) {
            var i = queue.pop(), cx = i % cols, cy = Math.floor(i / cols)
            push(cx + 1, cy); push(cx - 1, cy); push(cx, cy + 1); push(cx, cy - 1)
        }
        waterCache[key] = { water: water, cols: cols, rows: rows, cell: cell }
        var keys = Object.keys(waterCache)
        if (keys.length > 4) delete waterCache[keys[0]]
        return waterCache[key]
    }
    function distKm(la1, lo1, la2, lo2) {
        var r = Math.PI / 180, e = 6371
        var dla = (la2 - la1) * r, dlo = (lo2 - lo1) * r
        var a = Math.sin(dla / 2) * Math.sin(dla / 2) + Math.cos(la1 * r) * Math.cos(la2 * r) * Math.sin(dlo / 2) * Math.sin(dlo / 2)
        return e * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))
    }
    function typeName(t) {
        if (!t) return root.t("Vessel")
        if (t === 30) return root.t("Fishing")
        if (t >= 31 && t <= 32) return root.t("Towing")
        if (t === 36) return root.t("Sailing")
        if (t === 37) return root.t("Pleasure craft")
        if (t === 50) return root.t("Pilot")
        if (t === 51) return root.t("Search & rescue")
        if (t === 52) return root.t("Tug")
        if (t === 55) return root.t("Law enforcement")
        if (t >= 60 && t <= 69) return root.t("Passenger")
        if (t >= 70 && t <= 79) return root.t("Cargo")
        if (t >= 80 && t <= 89) return root.t("Tanker")
        return root.t("Vessel")
    }
    function navName(n) {
        var names = ["under way using engine", "at anchor", "not under command", "restricted manoeuvrability",
                     "constrained by draught", "moored", "aground", "fishing", "under way sailing"]
        return n >= 0 && n < names.length ? root.t(names[n]) : ""
    }
    readonly property var ships: {
        var d = feed.data
        if (!d || !d.features) return []
        var rk = radiusKm, out = []
        for (var i = 0; i < d.features.length; i++) {
            var f = d.features[i]
            if (!f.geometry || !f.geometry.coordinates) continue
            var lo = f.geometry.coordinates[0], la = f.geometry.coordinates[1]
            var km = distKm(cLat, cLon, la, lo)
            if (km > rk) continue
            var pr = f.properties || {}
            out.push({ name: pr.name || ("MMSI " + pr.mmsi), type: typeName(pr.type), km: km, lat: la, lon: lo,
                       mmsi: pr.mmsi, callsign: pr.callsign, flag: pr.flag, sog: pr.sog, cog: pr.cog,
                       heading: pr.heading, nav: pr.nav_status, dest: pr.destination, eta: pr.eta,
                       length: pr.length, beam: pr.beam, draught: pr.draught, seen: pr.seen })
        }
        out.sort(function (a, b) { return a.km - b.km })
        return out
    }
    readonly property var sel: selIx >= 0 && selIx < ships.length ? ships[selIx] : null
    onStepIxChanged: { selIx = -1 }
    function netState() {
        if (feed.status === "ok") return root.t("LIVE")
        if (feed.status === "cached") return root.t("CACHED")
        if (feed.status === "error") return root.t("OFFLINE")
        return root.t("LOADING")
    }
    Component.onCompleted: feed.load()
    Net { id: feed; cacheName: "ships_nyc"; url: sp.url; onLoaded: sp.updatedAt = new Date().getTime() }
    Timer { interval: 15000; repeat: true; running: true; onTriggered: feed.load() }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: sp.tick++ }

    AppHeader { id: hd; title: root.t("Ships"); note: root.t("NYC AREA · %1 NM", sp.radiusNm) + " · " + sp.netState() }

    Row {
        id: zoomRow; anchors.top: hd.bottom; anchors.topMargin: 6; spacing: 12
        Caps { anchors.verticalCenter: parent.verticalCenter; text: root.t("ZOOM %1 NM", sp.radiusNm); color: root.blue; width: 260 }
        Btn { width: 104; height: 64; size: 26; label: "\u2212"; dim: sp.stepIx <= 0; onClicked: if (sp.stepIx > 0) sp.stepIx-- }
        Btn { width: 104; height: 64; size: 26; label: "+"; dim: sp.stepIx >= sp.stepsNm.length - 1; onClicked: if (sp.stepIx < sp.stepsNm.length - 1) sp.stepIx++ }
        Caps { anchors.verticalCenter: parent.verticalCenter; text: root.t("%1 VESSELS", sp.ships.length); color: "#666" }
        Caps { anchors.verticalCenter: parent.verticalCenter; text: sp.ageLabel; color: "#999" }
    }

    Item {
        id: mapBox
        anchors.top: zoomRow.bottom; anchors.topMargin: 8
        width: 858; height: sp.mapViewH
        clip: true
        Canvas {
            id: ov
            anchors.fill: parent
            property var shipsRef: sp.ships
            property real radiusRef: sp.radiusKm
            property real scaleRef: sp.mPerPx
            property int selRef: sp.selIx
            onShipsRefChanged: requestPaint()
            onRadiusRefChanged: requestPaint()
            onScaleRefChanged: requestPaint()
            onSelRefChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset()
                var cx = 858 / 2, cy = sp.mapViewH / 2
                var vMinLon = sp.originX / sp.worldPx * 360 - 180, vMaxLon = (sp.originX + 858) / sp.worldPx * 360 - 180
                var vMaxLat = sp.latAtY(sp.originY), vMinLat = sp.latAtY(sp.originY + sp.mapViewH)
                // water fill (land stays white) - skipped while dragging, rebuilt on release
                if (!sp.dragging) {
                var g = sp.waterGrid()
                c.fillStyle = "#dce8f5"
                for (var ry = 0; ry < g.rows; ry++) {
                    var run = -1
                    for (var rx = 0; rx <= g.cols; rx++) {
                        var w = rx < g.cols && g.water[ry * g.cols + rx]
                        if (w && run < 0) run = rx
                        else if (!w && run >= 0) { c.fillRect(run * g.cell, ry * g.cell, (rx - run) * g.cell, g.cell); run = -1 }
                    }
                }
                }
                // parks (closed rings, filled)
                c.fillStyle = "#eaf2e4"; c.strokeStyle = "#9aac8e"; c.lineWidth = 1
                DD.parkRings().forEach(function (pr) {
                    if (pr.maxx < vMinLon || pr.minx > vMaxLon || pr.maxy < vMinLat || pr.miny > vMaxLat) return
                    c.beginPath()
                    pr.pts.forEach(function (pt, k) { var x = sp.vwx(pt[0]) - sp.originX, y = sp.vwy(pt[1]) - sp.originY; if (k === 0) c.moveTo(x, y); else c.lineTo(x, y) })
                    c.closePath(); c.fill(); c.stroke()
                })
                // railways (dashed)
                c.setLineDash([5, 5]); c.strokeStyle = "#888888"; c.lineWidth = 1.2
                DD.railSegs().forEach(function (rw) {
                    if (rw.maxx < vMinLon || rw.minx > vMaxLon || rw.maxy < vMinLat || rw.miny > vMaxLat) return
                    c.beginPath()
                    rw.pts.forEach(function (pt, k) { var x = sp.vwx(pt[0]) - sp.originX, y = sp.vwy(pt[1]) - sp.originY; if (k === 0) c.moveTo(x, y); else c.lineTo(x, y) })
                    c.stroke()
                })
                c.setLineDash([])
                // major roads
                DD.roadSegs().forEach(function (rd) {
                    c.strokeStyle = rd.cls === 1 ? "#333333" : "#666666"
                    c.lineWidth = rd.cls === 1 ? 2.4 : 1.7
                    c.beginPath()
                    rd.pts.forEach(function (pt, k) { var x = sp.vwx(pt[0]) - sp.originX, y = sp.vwy(pt[1]) - sp.originY; if (k === 0) c.moveTo(x, y); else c.lineTo(x, y) })
                    c.stroke()
                })
                // buildings, only zoomed right in (and not while dragging)
                if (!sp.dragging && sp.radiusNm <= 1) {
                    c.fillStyle = "#f0f0f0"; c.strokeStyle = "#c4c4c4"; c.lineWidth = 0.6
                    DD.buildingRings().forEach(function (bd) {
                        if (bd.maxx < vMinLon || bd.minx > vMaxLon || bd.maxy < vMinLat || bd.miny > vMaxLat) return
                        c.beginPath()
                        bd.pts.forEach(function (pt, k) { var x = sp.vwx(pt[0]) - sp.originX, y = sp.vwy(pt[1]) - sp.originY; if (k === 0) c.moveTo(x, y); else c.lineTo(x, y) })
                        c.closePath(); c.fill(); c.stroke()
                    })
                }
                // OSM coastline
                c.strokeStyle = "#666"; c.lineWidth = 1.4
                CD.segments().forEach(function (w) {
                    c.beginPath()
                    for (var k = 0; k < w.length; k++) {
                        var x = sp.vwx(w[k][0]) - sp.originX, y = sp.vwy(w[k][1]) - sp.originY
                        if (k === 0) c.moveTo(x, y); else c.lineTo(x, y)
                    }
                    c.stroke()
                })
                // distance rings every nautical mile
                c.strokeStyle = "rgba(31,95,191,0.25)"; c.lineWidth = 1
                c.fillStyle = "rgba(31,95,191,0.8)"; c.font = "bold 13px '" + root.sans + "'"
                for (var rn = 1; rn <= Math.floor(sp.radiusNm); rn++) {
                    var rr = rn * 1852 / sp.mPerPx
                    c.beginPath(); c.arc(cx, cy, rr, 0, 2 * Math.PI); c.stroke()
                    c.fillText(rn + " NM", cx + 4, cy - rr - 4)
                }
                // scale bar (1 nm, or 0.5 nm when zoomed right in)
                var barNm = sp.radiusNm <= 1 ? 0.5 : 1
                var barPx = barNm * 1852 / sp.mPerPx
                c.strokeStyle = "black"; c.lineWidth = 3
                c.beginPath(); c.moveTo(20, sp.mapViewH - 28); c.lineTo(20 + barPx, sp.mapViewH - 28)
                c.moveTo(20, sp.mapViewH - 34); c.lineTo(20, sp.mapViewH - 22)
                c.moveTo(20 + barPx, sp.mapViewH - 34); c.lineTo(20 + barPx, sp.mapViewH - 22); c.stroke()
                c.fillStyle = "black"; c.font = "bold 14px '" + root.sans + "'"
                c.fillText(barNm + " NM", 24, sp.mapViewH - 40)
                // area labels
                c.fillStyle = "#999"; c.font = "bold 15px '" + root.sans + "'"
                var names = [["MANHATTAN", 40.775, -73.965], ["MIDTOWN", 40.7549, -73.984], ["LOWER MANHATTAN", 40.7075, -74.006],
                             ["HARLEM", 40.8116, -73.9465], ["CENTRAL PARK", 40.7829, -73.9654], ["ROOSEVELT ISLAND", 40.7614, -73.9504],
                             ["BROOKLYN", 40.675, -73.94], ["WILLIAMSBURG", 40.7081, -73.9571], ["QUEENS", 40.73, -73.83],
                             ["LONG ISLAND CITY", 40.7447, -73.9485], ["BRONX", 40.85, -73.86], ["NEW JERSEY", 40.76, -74.06],
                             ["JERSEY CITY", 40.7178, -74.0431], ["HOBOKEN", 40.744, -74.0324],
                             ["LAGUARDIA", 40.7769, -73.874], ["JFK", 40.6413, -73.7781], ["NEWARK", 40.6895, -74.1745],
                             ["STATEN ISLAND", 40.60, -74.11]]
                names.forEach(function (nm) {
                    var x = sp.vwx(nm[2]) - sp.originX, y = sp.vwy(nm[1]) - sp.originY
                    if (x > -100 && x < 958 && y > 0 && y < sp.mapViewH) c.fillText(nm[0], x, y)
                })
                var rad = sp.radiusKm * 1000 / sp.mPerPx
                c.fillStyle = "rgba(31,95,191,0.07)"; c.strokeStyle = "rgba(31,95,191,0.8)"; c.lineWidth = 2
                c.beginPath(); c.arc(cx, cy, rad, 0, 2 * Math.PI); c.fill(); c.stroke()
                c.fillStyle = "black"; c.beginPath(); c.arc(cx, cy, 5, 0, 2 * Math.PI); c.fill()
                sp.ships.forEach(function (s, k) {
                    var x = sp.vwx(s.lon) - sp.originX, y = sp.vwy(s.lat) - sp.originY
                    if (k === sp.selIx) { c.strokeStyle = "#1f5fbf"; c.lineWidth = 3; c.beginPath(); c.arc(x, y, 15, 0, 2 * Math.PI); c.stroke() }
                    c.fillStyle = "#d4141c"; c.strokeStyle = "white"; c.lineWidth = 2
                    c.beginPath(); c.arc(x, y, 7, 0, 2 * Math.PI); c.fill(); c.stroke()
                    if (s.cog !== undefined) {          // course arrow
                        var ang = s.cog * Math.PI / 180
                        c.fillStyle = "#d4141c"
                        c.beginPath()
                        c.moveTo(x + Math.sin(ang) * 17, y - Math.cos(ang) * 17)
                        c.lineTo(x + Math.sin(ang + 2.5) * 9, y - Math.cos(ang + 2.5) * 9)
                        c.lineTo(x + Math.sin(ang - 2.5) * 9, y - Math.cos(ang - 2.5) * 9)
                        c.closePath(); c.fill()
                    }
                })
            }
            MouseArea {
                anchors.fill: parent
                property real lx: 0
                property real ly: 0
                property real moved: 0
                onPressed: function (m) { lx = m.x; ly = m.y; moved = 0 }
                onPositionChanged: function (m) {
                    if (!pressed) return
                    var dx = m.x - lx, dy = m.y - ly
                    sp.panBy(-dx, -dy)
                    lx = m.x; ly = m.y
                    moved += Math.abs(dx) + Math.abs(dy)
                    sp.dragging = true
                    ov.requestPaint()
                }
                onReleased: function (m) {
                    if (sp.dragging) { sp.dragging = false; ov.requestPaint() }
                    if (moved >= 8) return
                    var best = -1, bd = 26 * 26
                    sp.ships.forEach(function (s, k) {
                        var dx = (sp.vwx(s.lon) - sp.originX) - m.x, dy = (sp.vwy(s.lat) - sp.originY) - m.y
                        var d = dx * dx + dy * dy
                        if (d < bd) { bd = d; best = k }
                    })
                    sp.selIx = best
                }
            }
        }
        Caps { anchors.right: parent.right; anchors.bottom: parent.bottom; text: "© OpenStreetMap contributors"; color: "#777"
               font.pixelSize: root.fs(14); font.letterSpacing: 1 }
    }

    // vessel details: tap a dot on the map
    Rectangle {
        visible: sp.sel !== null
        anchors.top: mapBox.top; anchors.topMargin: sp.mapViewH - 470
        width: 858; height: 470; color: "white"; border.color: "black"; border.width: 3; radius: 16
        Column {
            x: 24; y: 18; width: 810; spacing: 6
            Row {
                width: parent.width
                Serif { width: 660; elide: Text.ElideRight; text: sp.sel ? sp.sel.name : ""; font.pixelSize: root.fs(44); font.weight: Font.Bold }
                Btn { width: 130; height: 64; size: 26; label: root.t("Close"); onClicked: sp.selIx = -1 }
            }
            Caps { text: sp.sel ? sp.sel.type.toUpperCase() + (sp.sel.flag ? " · " + sp.sel.flag : "") : ""; color: root.blue }
            Text { width: parent.width; text: sp.sel ? root.t("MMSI %1 · CALLSIGN %2", String(sp.sel.mmsi), sp.sel.callsign || "–") : ""
                   font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.DemiBold }
            Text { width: parent.width; text: sp.sel ? root.t("POSITION %1 %2 · %3 MI FROM CENTER", sp.sel.lat.toFixed(4) + "\u00b0N", sp.sel.lon.toFixed(4) + "\u00b0", (sp.sel.km * 0.621371).toFixed(1)) : ""
                   font.family: root.sans; font.pixelSize: root.fs(24) }
            Text { width: parent.width; text: sp.sel ? root.t("SPEED %1 KN · COURSE %2° · HEADING %3° · %4", sp.sel.sog !== undefined ? sp.sel.sog.toFixed(1) : "–", sp.sel.cog !== undefined ? Math.round(sp.sel.cog) : "–", sp.sel.heading !== undefined ? sp.sel.heading : "–", navName(sp.sel.nav)) : ""
                   font.family: root.sans; font.pixelSize: root.fs(24) }
            Text { width: parent.width; text: sp.sel && sp.sel.dest ? root.t("DESTINATION %1", sp.sel.dest) + (sp.sel.eta ? " · ETA " + sp.sel.eta : "") : ""
                   font.family: root.sans; font.pixelSize: root.fs(24) }
            Text { width: parent.width; text: sp.sel ? root.t("SIZE %1 × %2 M · DRAUGHT %3 M · LAST SEEN %4", sp.sel.length || "–", sp.sel.beam || "–", sp.sel.draught !== undefined ? sp.sel.draught : "–", sp.sel.seen || "–") : ""
                   font.family: root.sans; font.pixelSize: root.fs(22); color: "#555" }
        }
    }
}

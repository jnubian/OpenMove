import QtQuick
import "EarthLive.js" as EL
import "CountryData.js" as CD
import "CityData.js" as CT
import "CoastData.js" as Coast
import "DetailData.js" as DD
// ISS tracker: flat equirectangular world map with the station's position,
// its radio-horizon footprint, the orbital ground track, a UTC clock and the
// ISS ham radio frequencies. The map zooms down to country level (drag to pan).
// The page is laid out in landscape (the map is 2:1) and rotated 90 deg so it
// fills the portrait screen: hold the tablet sideways to read it.
Item {
    id: iss
    readonly property real myLat: sys.config.location.lat
    readonly property real myLon: sys.config.location.lon
    // the page area inside the 48 px Loader margins
    readonly property int pageW: root.width - 96
    readonly property int pageH: root.height - 96
    readonly property int mapW: 1568
    readonly property int mapH: EL.mapH(mapW)
    property int tick: 0                      // 1 s heartbeat for the clock and the "age" label
    property var pos: null                    // { lat, lon, t, alt, vel, vis, km, dir }, filled by sync()
    property real zoom: 1
    property real panX: 0
    property real panY: 0
    readonly property real maxZoom: 24
    readonly property string clockText: {
        var t = tick
        var d = new Date()
        function p2(n) { return (n < 10 ? "0" : "") + n }
        return p2(d.getUTCHours()) + ":" + p2(d.getUTCMinutes()) + ":" + p2(d.getUTCSeconds())
    }
    readonly property string ageLabel: {
        var t = tick
        if (!pos || !pos.t) return ""
        var s = Math.round((new Date().getTime() - pos.t) / 1000)
        if (s < 0 || s > 86400) return ""
        if (s < 90) return root.t("%1 SEC AGO", s)
        return root.t("%1 MIN AGO", Math.round(s / 60))
    }
    function clampPan() {
        var mx = (mapW / 2) * (1 - 1 / zoom)
        var my = (mapH / 2) * (1 - 1 / zoom)
        panX = Math.max(-mx, Math.min(mx, panX))
        panY = Math.max(-my, Math.min(my, panY))
    }
    function setZoom(z) {
        var nz = Math.max(1, Math.min(maxZoom, z))
        if (nz === zoom) return
        zoom = nz
        if (zoom === 1) { panX = 0; panY = 0 }
        clampPan()
        cv.requestPaint()
    }
    function compass(b) {
        var names = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
        return names[Math.round((((b % 360) + 360) % 360) / 22.5) % 16]
    }
    function deg(v, posName, negName) { return Math.abs(v).toFixed(1) + "\u00b0 " + (v >= 0 ? posName : negName) }
    // destination point on a sphere: [lat, lon] after travelling angDeg along a great circle
    function dest(lat, lon, bearing, angDeg) {
        var d = angDeg * Math.PI / 180, b = bearing * Math.PI / 180
        var la1 = lat * Math.PI / 180, lo1 = lon * Math.PI / 180
        var la2 = Math.asin(Math.sin(la1) * Math.cos(d) + Math.cos(la1) * Math.sin(d) * Math.cos(b))
        var lo2 = lo1 + Math.atan2(Math.sin(b) * Math.sin(d) * Math.cos(la1), Math.cos(d) - Math.sin(la1) * Math.sin(la2))
        return [la2 * 180 / Math.PI, lo2 * 180 / Math.PI]
    }
    // read whichever feed has data: the rich one first, then the plain one
    function sync() {
        var d = live.data
        var la = d ? parseFloat(d.latitude) : NaN, lo = d ? parseFloat(d.longitude) : NaN
        var ts = d ? (d.timestamp || 0) : 0, al = d ? (d.altitude || 0) : 0
        var ve = d ? (d.velocity || 0) : 0, vi = d ? (d.visibility || "") : ""
        if (isNaN(la) || isNaN(lo)) {
            var e = plain.data
            if (e && e.iss_position) {
                la = parseFloat(e.iss_position.latitude); lo = parseFloat(e.iss_position.longitude)
                ts = e.timestamp || 0; al = 420; ve = 27600; vi = ""
            }
        }
        if (isNaN(la) || isNaN(lo)) { pos = null; return }
        pos = { lat: la, lon: lo, t: ts > 1e12 ? ts : ts * 1000, alt: al, vel: ve, vis: vi,
                km: EL.distKm(myLat, myLon, la, lo), dir: EL.bearing(myLat, myLon, la, lo) }
    }
    function refresh() { live.load(); plain.load(); sync() }
    function netState() {
        if (live.status === "ok" || plain.status === "ok") return root.t("LIVE")
        if (live.status === "cached" || plain.status === "cached") return root.t("CACHED")
        if (live.status === "error" && plain.status === "error") return root.t("OFFLINE")
        return root.t("LOADING")
    }
    Component.onCompleted: refresh()
    Net { id: live; cacheName: "iss_track"; url: "https://api.wheretheiss.at/v1/satellites/25544"; onLoaded: iss.sync() }
    Net { id: plain; cacheName: "iss_track_plain"; url: "http://api.open-notify.org/iss-now.json"; onLoaded: iss.sync() }
    Timer { interval: 30000; repeat: true; running: true; onTriggered: iss.refresh() }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: iss.tick++ }

    // landscape layout space (pageH x pageW), rotated 90 deg clockwise into the
    // portrait page area: turn the tablet counter-clockwise to read it
    Item {
        id: stage
        width: iss.pageH; height: iss.pageW
        rotation: 90; transformOrigin: Item.TopLeft; x: iss.pageW

        Btn { id: bk; x: 16; y: 8; width: 200; height: 64; size: 26; label: root.backLabel("apps")
              onClicked: root.go(root.backTo("apps")) }
        Text { x: 232; y: 2; text: root.t("ISS"); font.family: root.sans; font.pixelSize: root.fs(46); font.weight: Font.Bold }
        Caps { x: 236; y: 56; text: root.t("INTERNATIONAL SPACE STATION") + " · " + iss.netState(); color: root.blue; font.weight: Font.Bold }

        // UTC clock and the ISS ham radio frequencies, on one line
        Row {
            x: 1130 - width; y: 0; spacing: 16
            Text { height: 72; verticalAlignment: Text.AlignVCenter
                   text: iss.clockText + " UTC"; font.family: root.sans; font.pixelSize: root.fs(38); font.weight: Font.Bold }
            Text { height: 72; verticalAlignment: Text.AlignVCenter
                   text: root.t("HAM %1 · RPT %2\u2193 %3\u2191", "145.800", "437.800", "145.990")
                   font.family: root.sans; font.pixelSize: root.fs(16); font.weight: Font.Bold; font.letterSpacing: 1; color: "#444" }
        }

        Row {
            x: 1136; y: 8; spacing: 10
            Btn { width: 72; height: 64; size: 26; label: "\u2212"; dim: iss.zoom <= 1; onClicked: iss.setZoom(iss.zoom / 1.6) }
            Btn { width: 72; height: 64; size: 26; label: "+"; dim: iss.zoom >= iss.maxZoom; onClicked: iss.setZoom(iss.zoom * 1.6) }
            Btn { width: 72; height: 64; size: 22; label: "1:1"; dim: iss.zoom === 1; onClicked: iss.setZoom(1) }
        }
        Btn { x: stage.width - 216; y: 8; width: 200; height: 64; size: 26; label: root.t("Refresh")
              onClicked: iss.refresh() }

        Canvas {
            id: cv
            x: 16; y: 84
            width: iss.mapW; height: iss.mapH + 2
            property var p: iss.pos
            onPChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset()
                var W = iss.mapW, H = iss.mapH, Z = iss.zoom
                c.fillStyle = "white"; c.fillRect(0, 0, width, height)
                c.save()
                c.beginPath(); c.rect(0, 0, width, height); c.clip()
                c.translate(W / 2, H / 2)
                c.scale(Z, Z)
                c.translate(-(W / 2 + iss.panX), -(H / 2 + iss.panY))
                c.strokeStyle = "#dddddd"; c.lineWidth = 1 / Z
                var step = Z >= 12 ? 1 : Z >= 5 ? 5 : Z >= 2 ? 10 : 30
                for (var lo = -180; lo <= 180; lo += step) { c.beginPath(); c.moveTo(EL.px(lo, W), 0); c.lineTo(EL.px(lo, W), H); c.stroke() }
                for (var la = -70; la <= 80; la += step) { c.beginPath(); c.moveTo(0, EL.py(la, W)); c.lineTo(W, EL.py(la, W)); c.stroke() }
                c.strokeStyle = "#bbbbbb"; c.beginPath(); c.moveTo(0, EL.py(0, W)); c.lineTo(W, EL.py(0, W)); c.stroke()
                c.fillStyle = "#e6e6e6"; c.strokeStyle = "#555555"; c.lineWidth = 1.3
                EL.land().forEach(function (p) {
                    c.beginPath()
                    p.forEach(function (pt, k) { var x = EL.px(pt[0], W), y = EL.py(pt[1], W); if (k === 0) c.moveTo(x, y); else c.lineTo(x, y) })
                    c.closePath(); c.fill(); c.stroke()
                })
                // OSM detail for the NYC area, drawn over the coarse world outline
                var halfW = W / (2 * Z), halfH = H / (2 * Z)
                var cxv = W / 2 + iss.panX, cyv = H / 2 + iss.panY
                var vMinLon = (cxv - halfW) / W * 360 - 180, vMaxLon = (cxv + halfW) / W * 360 - 180
                var vMaxLat = EL.LAT_TOP - (cyv - halfH) * 360 / W, vMinLat = EL.LAT_TOP - (cyv + halfH) * 360 / W
                if (!(vMaxLon < -74.16 || vMinLon > -73.78 || vMaxLat < 40.64 || vMinLat > 40.93)) {
                    function inView(bb) { return !(bb.maxx < vMinLon || bb.minx > vMaxLon || bb.maxy < vMinLat || bb.miny > vMaxLat) }
                    function poly(pts) {
                        c.beginPath()
                        pts.forEach(function (pt, k) { var x = EL.px(pt[0], W), y = EL.py(pt[1], W); if (k === 0) c.moveTo(x, y); else c.lineTo(x, y) })
                    }
                    // detailed coastline
                    c.strokeStyle = "#555555"; c.lineWidth = 1.4 / Z
                    Coast.segments().forEach(function (way) {
                        poly(way); c.stroke()
                    })
                    // parks
                    c.fillStyle = "#eaf2e4"; c.strokeStyle = "#9aac8e"; c.lineWidth = 1 / Z
                    DD.parkRings().forEach(function (pr) { if (!inView(pr)) return; poly(pr.pts); c.closePath(); c.fill(); c.stroke() })
                    // railways
                    c.setLineDash([5 / Z, 5 / Z]); c.strokeStyle = "#888888"; c.lineWidth = 1.1 / Z
                    DD.railSegs().forEach(function (rw) { if (!inView(rw)) return; poly(rw.pts); c.stroke() })
                    c.setLineDash([])
                    // roads
                    DD.roadSegs().forEach(function (rd) {
                        c.strokeStyle = rd.cls === 1 ? "#333333" : "#666666"
                        c.lineWidth = (rd.cls === 1 ? 2.2 : 1.6) / Z
                        poly(rd.pts); c.stroke()
                    })
                    // buildings from 8x zoom
                    if (Z >= 8) {
                        c.fillStyle = "#f0f0f0"; c.strokeStyle = "#c4c4c4"; c.lineWidth = 0.6 / Z
                        DD.buildingRings().forEach(function (bd) { if (!inView(bd)) return; poly(bd.pts); c.closePath(); c.fill(); c.stroke() })
                    }
                }
                // country names once the map is zoomed in
                if (Z >= 1.8) {
                    c.fillStyle = "#444444"; c.font = "bold " + Math.round(15 / Z) + "px '" + root.sans + "'"
                    var cx0 = W / 2 + iss.panX, cy0 = H / 2 + iss.panY
                    CD.COUNTRIES.forEach(function (co) {
                        var x = EL.px(co[2], W), y = EL.py(co[1], W)
                        var sx = (x - cx0) * Z + W / 2, sy = (y - cy0) * Z + H / 2
                        if (sx < 0 || sx > W || sy < 0 || sy > H) return
                        c.fillText(co[0], x, y)
                    })
                }
                // cities once the map is zoomed in: rank 1 from 4x, 2 from 8x, 3 from 14x
                if (Z >= 4) {
                    var cx1 = W / 2 + iss.panX, cy1 = H / 2 + iss.panY
                    CT.CITIES.forEach(function (ct) {
                        var minZ = ct[3] === 1 ? 4 : ct[3] === 2 ? 8 : 14
                        if (Z < minZ) return
                        var x = EL.px(ct[2], W), y = EL.py(ct[1], W)
                        var sx = (x - cx1) * Z + W / 2, sy = (y - cy1) * Z + H / 2
                        if (sx < 0 || sx > W || sy < 0 || sy > H) return
                        c.fillStyle = "#1f5fbf"
                        c.beginPath(); c.arc(x, y, 2.5 / Z, 0, 2 * Math.PI); c.fill()
                        c.fillStyle = "#222222"; c.font = "bold " + Math.round(13 / Z) + "px '" + root.sans + "'"
                        c.fillText(ct[0], x + 5 / Z, y + 4 / Z)
                    })
                }
                // footprint: the horizon circle seen from 420 km up (~20.3 deg radius), drawn across the day line too
                if (iss.pos) {
                    c.fillStyle = "rgba(31,95,191,0.10)"; c.strokeStyle = "rgba(31,95,191,0.55)"; c.lineWidth = 1.5 / Z;
                    var shifts = [-360, 0, 360]
                    shifts.forEach(function (shift) {
                        c.beginPath()
                        for (var b = 0; b <= 360; b += 6) {
                            var q = iss.dest(iss.pos.lat, iss.pos.lon + shift, b, 20.3)
                            var x = EL.px(q[1], W), y = EL.py(q[0], W)
                            if (b === 0) c.moveTo(x, y); else c.lineTo(x, y)
                        }
                        c.closePath(); c.fill(); c.stroke()
                    })
                }
                // orbital ground track: one orbit back and one forward from the
                // current position (inclination 51.64 deg, period 92.68 min)
                if (iss.pos) {
                    var i2 = 51.64 * Math.PI / 180
                    var n = 360 / 92.68            // deg per minute along the orbit
                    var we = 360 / 1436.07         // Earth rotation, deg per minute
                    var u0 = Math.asin(Math.max(-1, Math.min(1, Math.sin(iss.pos.lat * Math.PI / 180) / Math.sin(i2))))
                    function lonU(u) { return Math.atan2(Math.cos(i2) * Math.sin(u), Math.cos(u)) * 180 / Math.PI }
                    function leg(stp, count) {
                        var arr = [], sum = 0, prevL = lonU(u0), uu = u0
                        for (var k = 0; k < count; k++) {
                            uu += stp * Math.PI / 180
                            var l = lonU(uu), d = l - prevL
                            while (d > 180) d -= 360
                            while (d < -180) d += 360
                            sum += d - we * (stp / n)
                            prevL = l
                            arr.push([Math.asin(Math.sin(i2) * Math.sin(uu)) * 180 / Math.PI, iss.pos.lon + sum])
                        }
                        return arr
                    }
                    var path = leg(-1.5, 240).reverse().concat(leg(1.5, 240))
                    c.strokeStyle = "rgba(31,95,191,0.65)"; c.lineWidth = 3 / Z;
                    var passes = [-360, 0, 360]
                    passes.forEach(function (sh) {
                        c.beginPath()
                        path.forEach(function (pt, k) {
                            var x = EL.px(pt[1] + sh, W), y = EL.py(pt[0], W)
                            if (k === 0) c.moveTo(x, y); else c.lineTo(x, y)
                        })
                        c.stroke()
                    })
                }
                // iss
                if (iss.pos) {
                    var ix = EL.px(iss.pos.lon, W), iy = EL.py(iss.pos.lat, W)
                    c.strokeStyle = "#1f5fbf"; c.lineWidth = 4 / Z; c.fillStyle = "white"
                    c.beginPath(); c.arc(ix, iy, 13 / Z, 0, 2 * Math.PI); c.fill(); c.stroke()
                    c.beginPath(); c.moveTo(ix - 22 / Z, iy); c.lineTo(ix - 13 / Z, iy); c.moveTo(ix + 13 / Z, iy); c.lineTo(ix + 22 / Z, iy); c.stroke()
                    c.fillStyle = "#1f5fbf"; c.font = "bold " + Math.round(20 / Z) + "px '" + root.sans + "'"; c.fillText("ISS", ix - 14 / Z, iy - 22 / Z)
                }
                c.restore()
                c.strokeStyle = "black"; c.lineWidth = 3; c.strokeRect(1, 1, width - 2, H)
            }
            MouseArea {
                anchors.fill: parent
                property real lx: 0
                property real ly: 0
                onPressed: function (m) { lx = m.x; ly = m.y }
                onPositionChanged: function (m) {
                    if (!pressed) return
                    iss.panX -= (m.x - lx) / iss.zoom
                    iss.panY -= (m.y - ly) / iss.zoom
                    lx = m.x; ly = m.y
                    iss.clampPan()
                    cv.requestPaint()
                }
            }
        }

        Rectangle {
            x: 16; y: cv.y + cv.height + 10; width: stage.width - 32; height: 70
            color: "#eaf1fb"; border.color: root.blue; border.width: 2; radius: 10
            Row {
                anchors.verticalCenter: parent.verticalCenter; x: 20; spacing: 24
                Serif { text: iss.pos ? iss.deg(iss.pos.lat, "N", "S") + "   " + iss.deg(iss.pos.lon, "E", "W") : root.t("Position unavailable")
                        font.pixelSize: root.fs(38); font.weight: Font.Bold }
                Text { anchors.verticalCenter: parent.verticalCenter; font.family: root.sans; font.pixelSize: root.fs(22); font.weight: Font.Bold
                       color: "#333"
                       text: iss.pos ? root.t("%1 MI AWAY · HEADING %2 · ALT %3 MI · %4 THOUSAND MPH · %5",
                                              (iss.pos.km * 0.621371).toFixed(0), iss.compass(iss.pos.dir), (iss.pos.alt * 0.621371).toFixed(0),
                                              (iss.pos.vel * 0.621371 / 1000).toFixed(1),
                                              iss.pos.vis === "daylight" ? root.t("IN DAYLIGHT") : iss.pos.vis === "eclipsed" ? root.t("IN EARTH'S SHADOW") : iss.ageLabel)
                                     : root.t("Waiting for the satellite feed.") }
            }
        }
    }
}

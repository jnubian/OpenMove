.pragma library
// Pure helpers for the offline Maps app: Web Mercator projection, zoom and scale, distances, search ranking,
// pack index checks and bookmarks. No Qt or root references; tests in tests/maps.test.js.
// Map data is OpenStreetMap, (c) OpenStreetMap contributors, ODbL.

var TILE = 256                       // world size in pixels at zoom 0 is TILE
var MIN_ZOOM = 5
var MAX_ZOOM = 17
var EARTH_R = 6371000                // metres

function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }
function clampZoom(z) { return clamp(z, MIN_ZOOM, MAX_ZOOM) }

// world pixel coordinates at a zoom level (x grows east, y grows south)
function worldX(lon, zoom) { return (lon + 180) / 360 * TILE * Math.pow(2, zoom) }
function worldY(lat, zoom) {
    var s = Math.sin(clamp(lat, -85.0511, 85.0511) * Math.PI / 180)
    return (0.5 - Math.log((1 + s) / (1 - s)) / (4 * Math.PI)) * TILE * Math.pow(2, zoom)
}
function lonOfX(x, zoom) { return x / (TILE * Math.pow(2, zoom)) * 360 - 180 }
function latOfY(y, zoom) {
    var n = Math.PI - 2 * Math.PI * y / (TILE * Math.pow(2, zoom))
    return 180 / Math.PI * Math.atan(0.5 * (Math.exp(n) - Math.exp(-n)))
}

// Screen position of a lon/lat for a view centred on (cLon, cLat) at zoom, in a box of w x h pixels.
function project(lon, lat, cLon, cLat, zoom, w, h) {
    return { x: w / 2 + worldX(lon, zoom) - worldX(cLon, zoom), y: h / 2 + worldY(lat, zoom) - worldY(cLat, zoom) }
}
// Inverse: the lon/lat under a screen pixel.
function unproject(px, py, cLon, cLat, zoom, w, h) {
    return { lon: lonOfX(worldX(cLon, zoom) + px - w / 2, zoom), lat: latOfY(worldY(cLat, zoom) + py - h / 2, zoom) }
}
// New centre after dragging the map by (dx, dy) pixels (the map follows the finger).
function panCenter(cLon, cLat, dx, dy, zoom) {
    return { lon: lonOfX(worldX(cLon, zoom) - dx, zoom), lat: latOfY(worldY(cLat, zoom) - dy, zoom) }
}

// Metres per screen pixel at a latitude and zoom (256 px tiles).
function metersPerPixel(lat, zoom) {
    return 40075016.686 * Math.cos(lat * Math.PI / 180) / (TILE * Math.pow(2, zoom))   // Web Mercator equator length
}
// Scale bar: a round length that fits within maxPx pixels. Returns { meters, px, label }.
function scaleBar(lat, zoom, maxPx, imperial) {
    var mpp = metersPerPixel(lat, zoom)
    var steps = imperial ? [30.48, 91.44, 152.4, 304.8, 804.67, 1609.34, 3218.69, 8046.72, 16093.4, 32186.9, 80467.2, 160934]
                         : [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000, 50000, 100000, 200000]
    var best = steps[0]
    for (var i = 0; i < steps.length; i++) if (steps[i] / mpp <= maxPx) best = steps[i]
    return { meters: best, px: Math.round(best / mpp), label: distanceLabel(best, imperial) }
}
// "250 m", "1.5 km", "400 ft", "1 mi" for a length in metres.
function distanceLabel(m, imperial) {
    if (imperial) {
        var ft = m * 3.28084
        if (ft < 1000) return Math.round(ft) + " ft"
        var mi = m / 1609.344
        return (mi < 10 ? mi.toFixed(1).replace(/\.0$/, "") : Math.round(mi)) + " mi"
    }
    if (m < 1000) return Math.round(m) + " m"
    var km = m / 1000
    return (km < 10 ? km.toFixed(1).replace(/\.0$/, "") : Math.round(km)) + " km"
}
// Great-circle distance in metres.
function haversine(lat1, lon1, lat2, lon2) {
    var r = Math.PI / 180
    var dLat = (lat2 - lat1) * r, dLon = (lon2 - lon1) * r
    var a = Math.sin(dLat / 2) * Math.sin(dLat / 2) + Math.cos(lat1 * r) * Math.cos(lat2 * r) * Math.sin(dLon / 2) * Math.sin(dLon / 2)
    return 2 * EARTH_R * Math.asin(Math.min(1, Math.sqrt(a)))
}
// Compass point ("N", "NE", ...) from one place to another.
function bearingName(lat1, lon1, lat2, lon2) {
    var r = Math.PI / 180
    var y = Math.sin((lon2 - lon1) * r) * Math.cos(lat2 * r)
    var x = Math.cos(lat1 * r) * Math.sin(lat2 * r) - Math.sin(lat1 * r) * Math.cos(lat2 * r) * Math.cos((lon2 - lon1) * r)
    var deg = (Math.atan2(y, x) / r + 360) % 360
    var names = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
    return names[Math.round(deg / 45) % 8]
}

// Bounding box {minLon, minLat, maxLon, maxLat} of a list of points {lon, lat}; null if empty.
function boundsOf(points) {
    if (!points || !points.length) return null
    var b = { minLon: 180, minLat: 90, maxLon: -180, maxLat: -90 }
    for (var i = 0; i < points.length; i++) {
        var p = points[i]
        b.minLon = Math.min(b.minLon, p.lon); b.maxLon = Math.max(b.maxLon, p.lon)
        b.minLat = Math.min(b.minLat, p.lat); b.maxLat = Math.max(b.maxLat, p.lat)
    }
    return b
}
// Centre and zoom that show a bounding box inside w x h pixels.
function fitView(b, w, h) {
    var cLon = (b.minLon + b.maxLon) / 2, cLat = (b.minLat + b.maxLat) / 2
    var zoom = MAX_ZOOM
    for (var z = MAX_ZOOM; z >= MIN_ZOOM; z--) {
        var dx = Math.abs(worldX(b.maxLon, z) - worldX(b.minLon, z))
        var dy = Math.abs(worldY(b.minLat, z) - worldY(b.maxLat, z))
        if (dx <= w * 0.9 && dy <= h * 0.9) { zoom = z; break }
        zoom = MIN_ZOOM
    }
    return { lon: cLon, lat: cLat, zoom: zoom }
}

// Accent-free lower case for matching: "Éléonore" -> "eleonore".
function fold(s) {
    var t = String(s || "")
    if (t.normalize) t = t.normalize("NFD")          // an engine without normalize keeps accents
    return t.replace(/[\u0300-\u036f]/g, "").toLowerCase().trim()
}
// Search ranking. places: [{name, kind, lon, lat}] (kind e.g. "city", "street", "poi").
// Score: exact name 0, name starts with query 1, a word in the name starts with query 2, contains 3.
// Ties: bigger places (city, town, village first), then shorter names, then alphabetical.
var KIND_RANK = { city: 0, town: 1, village: 2, suburb: 3, street: 4, poi: 5 }
function searchPlaces(places, query, limit) {
    var q = fold(query)
    if (!q || !places) return []
    var hits = []
    for (var i = 0; i < places.length; i++) {
        var p = places[i]
        var n = fold(p.name)
        if (!n) continue
        var score = -1
        if (n === q) score = 0
        else if (n.indexOf(q) === 0) score = 1
        else if ((" " + n.replace(/[-,.()\/]/g, " ")).indexOf(" " + q) >= 0) score = 2
        else if (n.indexOf(q) >= 0) score = 3
        if (score < 0) continue
        hits.push({ place: p, score: score, kind: KIND_RANK[p.kind] !== undefined ? KIND_RANK[p.kind] : 6 })
    }
    hits.sort(function (a, b) {
        if (a.score !== b.score) return a.score - b.score
        if (a.kind !== b.kind) return a.kind - b.kind
        if (a.place.name.length !== b.place.name.length) return a.place.name.length - b.place.name.length
        return a.place.name < b.place.name ? -1 : a.place.name > b.place.name ? 1 : 0
    })
    var out = hits.map(function (h) { return h.place })
    return limit ? out.slice(0, limit) : out
}

// Pack index: the JSON list published with the releases.
// Each pack: { id, name, region, bytes, sha256, url, version }. Returns the valid packs only.
function validPacks(index) {
    var list = index && index.packs ? index.packs : []
    var out = []
    for (var i = 0; i < list.length; i++) {
        var p = list[i]
        if (!p || !p.id || !/^[a-z0-9-]+$/.test(p.id) || !p.url || !/^https:\/\//.test(p.url)) continue
        if (!(p.bytes > 0)) continue
        out.push({ id: p.id, name: p.name || p.id, region: p.region || "", bytes: p.bytes, sha256: p.sha256 || "",
                   url: p.url, version: p.version || "" })
    }
    return out
}
// True when the index offers a newer build of an installed pack. local: {id, date: "YYYY-MM-DD"} from pack.json,
// remote: {id, version: "YYYY-MM-DD"} from the index. Dates compare as text; a missing date counts as old.
function hasUpdate(local, remote) {
    if (!local || !remote || local.id !== remote.id) return false
    var l = String(local.date || ""), r = String(remote.version || "")
    return r !== "" && r > l
}
// "95 MB", "1.2 GB" for a download size.
function sizeLabel(bytes) {
    if (!(bytes >= 0)) return ""
    if (bytes < 1e6) return Math.max(1, Math.round(bytes / 1e3)) + " KB"
    if (bytes < 1e9) return Math.round(bytes / 1e6) + " MB"
    return (bytes / 1e9).toFixed(1).replace(/\.0$/, "") + " GB"
}
// Pack the view is in: the first installed pack whose box holds the centre, or -1.
function packForPoint(packs, lon, lat) {
    for (var i = 0; i < packs.length; i++) {
        var b = packs[i].box
        if (b && lon >= b.minLon && lon <= b.maxLon && lat >= b.minLat && lat <= b.maxLat) return i
    }
    return -1
}

// Bookmarks: [{name, pack, lon, lat, zoom}] (pack = the region id), newest last, at most 50. Pure: returns new lists.
function addBookmark(list, b) {
    var out = (list || []).filter(function (x) { return !(Math.abs(x.lat - b.lat) < 1e-5 && Math.abs(x.lon - b.lon) < 1e-5) })
    out.push({ name: String(b.name || "Place"), pack: b.pack || "", lon: b.lon, lat: b.lat, zoom: clampZoom(b.zoom || 14) })
    return out.slice(-50)
}
function removeBookmark(list, i) { return (list || []).filter(function (x, k) { return k !== i }) }
function renameBookmark(list, i, name) {
    return (list || []).map(function (x, k) { return k === i ? { name: name || x.name, pack: x.pack, lon: x.lon, lat: x.lat, zoom: x.zoom } : x })
}

if (typeof module !== "undefined") module.exports = { TILE: TILE, MIN_ZOOM: MIN_ZOOM, MAX_ZOOM: MAX_ZOOM, clamp: clamp, clampZoom: clampZoom,
    worldX: worldX, worldY: worldY, lonOfX: lonOfX, latOfY: latOfY, project: project, unproject: unproject, panCenter: panCenter,
    metersPerPixel: metersPerPixel, scaleBar: scaleBar, distanceLabel: distanceLabel, haversine: haversine, bearingName: bearingName,
    boundsOf: boundsOf, fitView: fitView, fold: fold, searchPlaces: searchPlaces, validPacks: validPacks, sizeLabel: sizeLabel, hasUpdate: hasUpdate,
    packForPoint: packForPoint, addBookmark: addBookmark, removeBookmark: removeBookmark, renameBookmark: renameBookmark }

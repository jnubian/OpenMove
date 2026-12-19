import QtQuick
import Rmshell 1.0
import "MapsLib.js" as M
// Maps: offline OpenStreetMap packs, one per region, downloaded on request from the release index.
// Home lists the packs found on the tablet (<home>/maps/*/pack.json, no network needed) and saved places;
// the map is drawn by MapView (C++, tiled pack) and moves on drag (redrawn on release) with +/- and arrow
// buttons; Search finds places in the open region; Save keeps a spot.
// Map data © OpenStreetMap contributors (ODbL).
Item {
    id: mp
    anchors.fill: parent
    readonly property string indexUrl: "https://github.com/InstantlyMoist/OpenMove/releases/download/maps-1/packs.json"
    readonly property int pageSize: 4

    property string screen: "home"              // home | map | search | download | saved
    property string openId: ""                  // the pack on the map
    property real vLon: 6.13
    property real vLat: 49.61
    property real vZoom: 13
    property int pg: 0                          // paging for the current list
    property var results: []
    property string msg: ""
    property var installed: []                  // ids of packs whose map file is on the tablet
    property var localPacks: []                 // [{id, name, bytes, date, box}] read from <folder>/*/pack.json
    property var bookmarks: []
    property int bmPage: 0
    property var packs: M.validPacks(index.data)
    readonly property string folder: mv.mapsFolder
    readonly property bool hasInstalled: installed.length > 0

    Component.onCompleted: {
        bookmarks = JSON.parse(sys.readData("maps") || "{}").bookmarks || []
        index.load()
        refresh()
        // screenshot hook: app:Maps#map opens the first installed region
        if (root.page.indexOf("#map") > 0 && installed.length) openPack(installed[0])
        if (root.page.indexOf("#download") > 0) screen = "download"
        if (root.page.indexOf("#search") > 0) screen = "search"   // for screenshots
    }
    Component.onDestruction: { if (dl.running) dl.cancel() }

    function saveBookmarks() { sys.writeData("maps", JSON.stringify({ bookmarks: bookmarks })) }
    function refresh() {
        var list = mv.installedPacks(), got = []
        for (var i = 0; i < list.length; i++) got.push(list[i].id)
        localPacks = list
        installed = got
    }
    function packById(id) { for (var i = 0; i < packs.length; i++) if (packs[i].id === id) return packs[i]; return null }
    function localById(id) { for (var i = 0; i < localPacks.length; i++) if (localPacks[i].id === id) return localPacks[i]; return null }
    function nameOf(id) { var l = localById(id); if (l) return l.name; var p = packById(id); return p ? p.name : id }
    function openPack(id, lon, lat, zoom) {
        openId = id
        mv.packDir = folder + "/" + id
        if (lon !== undefined) { vLon = lon; vLat = lat; vZoom = zoom }
        else if (mv.loaded && mv.box.minLon !== undefined) {
            var v = M.fitView(mv.box, 858, 1060); vLon = v.lon; vLat = v.lat; vZoom = Math.min(v.zoom, 14)
        }
        screen = "map"
    }
    function zoomBy(d) { vZoom = M.clampZoom(vZoom + d) }
    function panPx(dx, dy) { var c = M.panCenter(vLon, vLat, dx, dy, vZoom); vLon = c.lon; vLat = c.lat }
    function runSearch() {
        results = mv.search(kb.text, 60, vLon, vLat)
        pg = 0
        msg = kb.text.trim() === "" ? "" : (results.length ? "" : root.t("Nothing found in %1 for \"%2\". Try a shorter word.", nameOf(openId), kb.text))
    }
    function nearestName() {
        var best = mv.nearestName(vLon, vLat)
        return best !== "" ? best : root.t("Spot %1", bookmarks.length + 1)
    }
    function pageItems(list) { return list.slice(pg * pageSize, pg * pageSize + pageSize) }
    function pageCount(list) { return Math.max(1, Math.ceil(list.length / pageSize)) }

    MapView { id: mv; visible: mp.screen === "map"; x: 0; y: 230; width: 858; height: 1060
              centerLon: mp.vLon; centerLat: mp.vLat; zoom: mp.vZoom }

    FileDownload { id: dl
        property string pack: ""
        onFinished: (ok, text) => {
            if (ok) { var info = mp.packById(pack); mv.writePackInfo(pack, info ? info.name : pack, info ? info.version : ""); mp.msg = root.t("Downloaded %1.", mp.nameOf(pack)); mp.refresh() }
            else mp.msg = root.t("The download did not finish (%1). Check the Wi-Fi and tap Download again to carry on.", text)
        } }
    // the index of available regions, cached so the list still shows offline
    Net { id: index; url: mp.indexUrl; cacheName: "maps-index" }

    // ───────── HOME: installed regions, saved places ─────────
    Item {
        visible: mp.screen === "home"
        anchors.fill: parent
        AppHeader { id: hd; title: root.t("Maps"); note: root.t("OFFLINE") }
        Text {
            id: intro; x: 40; y: 150; width: 778; wrapMode: Text.WordWrap
            font.family: root.sans; font.pixelSize: root.fs(28); color: "black"
            text: mp.hasInstalled
                  ? root.t("Tap a region to open its map. Downloaded maps work without Wi-Fi.")
                  : root.t("No maps on the tablet yet. Tap Download maps, pick a region and it is saved here for offline use.")
        }
        Text { id: note; x: 40; y: 150 + intro.height + 16; width: 778; wrapMode: Text.WordWrap
               visible: mp.msg !== ""; font.family: root.sans; font.pixelSize: root.fs(24); color: root.accent; text: mp.msg }

        Text { id: regionsHead; visible: mp.localPacks.length > 0; x: 40; y: note.y + (note.visible ? note.height + 24 : 0) + 4; font.family: root.sans; font.pixelSize: root.fs(22)
               font.weight: Font.Bold; font.letterSpacing: 3; color: "#777"; text: root.t("REGIONS ON THIS TABLET") }
        Column {
            id: regionList; x: 40; y: regionsHead.y + (regionsHead.visible ? 44 : 0); width: 778; spacing: 14
            Repeater {
                model: mp.localPacks
                Row {
                    spacing: 14
                    Btn { width: 560; height: 92; label: root.t("Open %1", modelData.name) + "  ·  " + M.sizeLabel(modelData.bytes); size: 30; filled: true; onClicked: mp.openPack(modelData.id) }
                    Btn { width: 204; height: 92; label: root.t("Remove"); size: 28; dim: false
                          onClicked: { var nm = modelData.name; if (modelData.id) LineProcess.removePath(mp.folder + "/" + modelData.id); mp.msg = root.t("Removed %1.", nm); mp.refresh() } }
                }
            }
        }
        Btn { id: dlBtn; x: 40; y: regionList.y + regionList.height + 30; width: 778; height: 92; size: 30
              label: root.t("Download maps"); onClicked: { mp.pg = 0; mp.screen = "download" } }
        Text {
            id: savedHead; x: 40; y: dlBtn.y + dlBtn.height + 36; font.family: root.sans; font.pixelSize: root.fs(22)
            font.weight: Font.Bold; font.letterSpacing: 3; color: "#777"; text: root.t("SAVED PLACES")
            visible: mp.bookmarks.length > 0
        }
        Column {
            x: 40; y: savedHead.y + 44; width: 778; spacing: 14; visible: mp.bookmarks.length > 0
            Repeater {
                model: Math.max(0, Math.min(4, mp.bookmarks.length - mp.bmPage * 4))
                Row {
                    spacing: 14
                    readonly property int bi: mp.bookmarks.length - 1 - (mp.bmPage * 4 + index)
                    Btn { width: 640; height: 88; size: 28; label: mp.bookmarks[parent.bi].name + "  ·  " + mp.nameOf(mp.bookmarks[parent.bi].pack || "")
                          onClicked: { var b = mp.bookmarks[parent.bi]; mp.openPack(b.pack, b.lon, b.lat, b.zoom) } }
                    Btn { width: 124; height: 88; size: 24; label: root.t("Delete"); dim: true
                          onClicked: { mp.bookmarks = M.removeBookmark(mp.bookmarks, parent.bi); mp.saveBookmarks()
                                       if (mp.bmPage * 4 >= mp.bookmarks.length) mp.bmPage = Math.max(0, Math.ceil(mp.bookmarks.length / 4) - 1) } }
                }
            }
        }
        Row {
            x: 40; y: 1400; spacing: 14; visible: mp.bookmarks.length > 4
            Btn { width: 382; height: 70; size: 24; label: root.t("‹ Newer"); dim: mp.bmPage === 0; onClicked: if (mp.bmPage > 0) mp.bmPage-- }
            Btn { width: 382; height: 70; size: 24; label: root.t("Older ›"); dim: (mp.bmPage + 1) * 4 >= mp.bookmarks.length; onClicked: if ((mp.bmPage + 1) * 4 < mp.bookmarks.length) mp.bmPage++ }
        }
        Text { x: 40; y: 1500; width: 778; font.family: root.sans; font.pixelSize: root.fs(18); color: "#777"
               text: root.t("Map data © OpenStreetMap contributors (ODbL).") }
    }

    // ───────── DOWNLOAD: the regions on offer ─────────
    Item {
        visible: mp.screen === "download"
        anchors.fill: parent
        AppHeader { title: root.t("Maps"); note: root.t("DOWNLOAD") }
        Btn { x: 40; y: 140; width: 778; height: 84; size: 26; label: root.t("‹ Back to my maps"); onClicked: mp.screen = "home" }
        Text { id: dlIntro; x: 40; y: 244; width: 778; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26)
               text: mp.packs.length ? root.t("Pick a region. Each one is saved on the tablet, so you can use it without Wi-Fi. A download can be paused and carried on later.")
                                      : root.t("The list of regions could not be loaded. Connect to Wi-Fi and try again.") }
        Text { x: 40; y: dlIntro.y + dlIntro.height + 14; width: 778; wrapMode: Text.WordWrap; visible: mp.msg !== ""
               font.family: root.sans; font.pixelSize: root.fs(24); color: root.accent; text: mp.msg }
        Column {
            x: 40; y: 470; width: 778; spacing: 18
            Repeater {
                model: mp.pageItems(mp.packs)
                Rectangle {
                    width: 778; height: 200; radius: 14; border.width: 3; border.color: "black"
                    readonly property bool have: mp.installed.indexOf(modelData.id) >= 0
                    readonly property bool busy: dl.running && dl.pack === modelData.id
                    Text { x: 28; y: 22; width: 720; elide: Text.ElideRight; font.family: root.serif; font.pixelSize: root.fs(40); font.weight: Font.DemiBold
                           text: modelData.name }
                    Text { x: 28; y: 78; font.family: root.sans; font.pixelSize: root.fs(24); color: "#444"
                           text: M.sizeLabel(modelData.bytes) + (modelData.region ? "  ·  " + modelData.region : "") + (have ? "  ·  " + root.t("on the tablet") : "") }
                    Text { x: 28; y: 116; width: 720; font.family: root.sans; font.pixelSize: root.fs(22); color: "#777"; visible: busy
                           text: dl.total > 0 ? root.t("Downloading %1%", Math.round(dl.received / dl.total * 100)) : root.t("Downloading ...") }
                    Btn { x: 28; y: 110; width: 330; height: 80; size: 28; visible: !busy; dim: dl.running   // one download at a time
                          label: !have ? root.t("Download") : M.hasUpdate(mp.localById(modelData.id), modelData) ? root.t("Update") : root.t("Download again"); filled: !have
                          onClicked: { if (dl.running) { mp.msg = root.t("Wait for the current download to finish, or pause it."); return } mp.msg = ""; dl.pack = modelData.id; dl.start(modelData.url, mp.folder + "/" + modelData.id + "/map.omp", modelData.sha256) } }
                    Btn { x: 380; y: 110; width: 330; height: 80; size: 28; visible: busy; label: root.t("Pause"); onClicked: dl.cancel() }
                }
            }
        }
        Row {
            x: 40; y: 1420; spacing: 18; visible: mp.packs.length > mp.pageSize
            Btn { width: 250; height: 90; size: 28; label: root.t("‹ Prev"); dim: mp.pg === 0; onClicked: if (mp.pg > 0) mp.pg-- }
            Text { width: 200; height: 90; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   font.family: root.sans; font.pixelSize: root.fs(26); text: (mp.pg + 1) + " / " + mp.pageCount(mp.packs) }
            Btn { width: 250; height: 90; size: 28; label: root.t("Next ›"); dim: mp.pg >= mp.pageCount(mp.packs) - 1
                  onClicked: if (mp.pg < mp.pageCount(mp.packs) - 1) mp.pg++ }
        }
        Text { x: 40; y: 1530; width: 778; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(18); color: "#777"
               text: root.t("Maps come from OpenStreetMap, © OpenStreetMap contributors (ODbL). Downloads are large: use Wi-Fi.") }
    }

    // ───────── MAP: drawing, pan, zoom, search, save ─────────
    Item {
        id: mapScreen
        visible: mp.screen === "map"
        anchors.fill: parent
        Row {
            x: 24; y: 120; spacing: 12
            Btn { width: 190; height: 88; size: 28; label: root.t("‹ Maps"); onClicked: { mp.screen = "home"; mp.msg = "" } }
            Btn { width: 190; height: 88; size: 28; label: root.t("Search"); filled: true; onClicked: { kb.text = ""; mp.results = []; mp.msg = ""; mp.pg = 0; mp.screen = "search" } }
            Btn { width: 190; height: 88; size: 28; label: root.t("Save spot")
                  onClicked: { var b = M.addBookmark(mp.bookmarks, { name: mp.nearestName(), pack: mp.openId, lon: mp.vLon, lat: mp.vLat, zoom: mp.vZoom })
                               mp.bookmarks = b; mp.saveBookmarks(); mp.msg = root.t("Saved %1.", b[b.length - 1].name) } }
        }
        Rectangle { x: 24; y: 1170; width: 810; height: 56; color: "white"; border.width: 2; border.color: "#777"; visible: mp.msg !== ""
                    Text { anchors.fill: parent; anchors.leftMargin: 16; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
                           font.family: root.sans; font.pixelSize: root.fs(24); color: "black"; text: mp.msg } }
        // drag the map: it moves when the finger is lifted
        MouseArea {
            x: 0; y: 230; width: 858; height: 1060
            property real px: 0; property real py: 0
            onPressed: (m) => { px = m.x; py = m.y }
            onReleased: (m) => { var dx = m.x - px, dy = m.y - py; if (Math.abs(dx) + Math.abs(dy) > 12) mp.panPx(dx, dy) }
        }
        Btn { x: 724; y: 250; width: 110; height: 110; size: 56; label: "+"; onClicked: mp.zoomBy(1) }
        Btn { x: 724; y: 380; width: 110; height: 110; size: 56; label: "−"; onClicked: mp.zoomBy(-1) }
        Btn { x: 724; y: 510; width: 110; height: 110; size: 22; label: root.t("Centre")
              onClicked: { if (mv.loaded) { var v = M.fitView(mv.box, 858, 1060); mp.vLon = v.lon; mp.vLat = v.lat; mp.vZoom = Math.min(v.zoom, 14) } } }
        Row {
            x: 24; y: 1310; spacing: 12
            Btn { width: 150; height: 90; size: 34; label: "◀"; onClicked: mp.panPx(200, 0) }
            Btn { width: 150; height: 90; size: 34; label: "▲"; onClicked: mp.panPx(0, 200) }
            Btn { width: 150; height: 90; size: 34; label: "▼"; onClicked: mp.panPx(0, -200) }
            Btn { width: 150; height: 90; size: 34; label: "▶"; onClicked: mp.panPx(-200, 0) }
        }
        // distance scale and credit
        readonly property var scaleBar: M.scaleBar(mp.vLat, mp.vZoom, 240, root.imperial)
        Rectangle { x: 24; y: 1450; width: mapScreen.scaleBar.px; height: 10; color: "black" }
        Text { x: 24; y: 1462; font.family: root.sans; font.pixelSize: root.fs(24); color: "black"; text: mapScreen.scaleBar.label }
        Text { x: 24; y: 1530; width: 810; font.family: root.sans; font.pixelSize: root.fs(18); color: "#444"
               text: mp.nameOf(mp.openId) + "  ·  " + root.t("Map data © OpenStreetMap contributors") }
    }

    // ───────── SEARCH: type a place, pick it ─────────
    Item {
        visible: mp.screen === "search"
        anchors.fill: parent
        Btn { x: 24; y: 120; width: 250; height: 88; size: 28; label: root.t("‹ Map"); onClicked: mp.screen = "map" }
        Text { x: 300; y: 120; width: 534; height: 88; verticalAlignment: Text.AlignVCenter; font.family: root.sans; font.pixelSize: root.fs(26)
               color: "#444"; text: root.t("Type a town, street or place in %1, then tap Enter.", mp.nameOf(mp.openId)) }
        Rectangle { x: 24; y: 226; width: 810; height: 84; border.width: 3; border.color: "black"; radius: 12
                    Text { anchors.fill: parent; anchors.margins: 18; verticalAlignment: Text.AlignVCenter; font.family: root.sans; font.pixelSize: root.fs(34)
                           text: kb.text === "" ? root.t("Search…") : kb.text; color: kb.text === "" ? "#888" : "black" } }
        Text { x: 24; y: 330; width: 810; wrapMode: Text.WordWrap; visible: mp.msg !== ""; font.family: root.sans; font.pixelSize: root.fs(24); color: root.accent; text: mp.msg }
        Column {
            x: 24; y: 330; width: 810; spacing: 12
            Repeater {
                model: mp.pageItems(mp.results)
                Btn { width: 810; height: 92; size: 28; label: modelData.name + "  ·  " + root.t(modelData.kind)   // t: "city"  // t: "town"  // t: "village"  // t: "suburb"  // t: "street"  // t: "poi"
                      onClicked: { mp.vLon = modelData.lon; mp.vLat = modelData.lat; mp.vZoom = 15; mp.screen = "map" } }
            }
        }
        Row {
            x: 24; y: 330 + mp.pageSize * 104 + 10; spacing: 18; visible: mp.results.length > mp.pageSize   // above the keyboard
            Btn { width: 250; height: 90; size: 28; label: root.t("‹ Prev"); dim: mp.pg === 0; onClicked: if (mp.pg > 0) mp.pg-- }
            Text { width: 200; height: 90; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                   font.family: root.sans; font.pixelSize: root.fs(26); text: (mp.pg + 1) + " / " + mp.pageCount(mp.results) }
            Btn { width: 250; height: 90; size: 28; label: root.t("Next ›"); dim: mp.pg >= mp.pageCount(mp.results) - 1
                  onClicked: if (mp.pg < mp.pageCount(mp.results) - 1) mp.pg++ }
        }
        Keyboard { id: kb; visible: mp.screen === "search"; onEnter: mp.runSearch(); onHide: mp.screen = "map" }
    }
}

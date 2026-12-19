import QtQuick
// tiny JSON fetcher with an on-disk cache so pages show something offline
QtObject {
    id: net
    property string url
    property string cacheName
    property var data: null
    property string status: "loading"
    signal loaded
    property int reqId: 0
    function load() {
        var self = net
        if (!self) return
        if (self.data === null && self.cacheName) { try { var c = JSON.parse(sys.readData(self.cacheName) || "null"); if (c) { self.data = c; self.status = "cached" } } catch (e) {} }
        var x = new XMLHttpRequest(), id = ++self.reqId
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE || id !== self.reqId) return   // a newer load() replaced this one
            if (x.status === 200) {
                try { self.data = JSON.parse(x.responseText); self.status = "ok"; if (self.cacheName) sys.writeData(self.cacheName, x.responseText); self.loaded() } catch (e) { self.status = self.data ? "cached" : "error" }
            } else self.status = self.data ? "cached" : "error"
        }
        x.open("GET", self.url); x.setRequestHeader("Api-User-Agent", "rmshell/1.0"); x.send()
    }
}

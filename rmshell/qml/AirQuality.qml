import QtQuick
import "AirQualityLib.js" as AQ
Item {
    id: aq
    property int mi: 0                                  // selected metric (AQ.METRICS index)
    readonly property var metric: AQ.METRICS[mi]
    readonly property var hourly: feed.data && feed.data.hourly ? feed.data.hourly : null
    readonly property var times: hourly && hourly.time ? hourly.time : []
    readonly property int start: AQ.startIndex(times, root.now.getTime())
    readonly property var series: hourly && hourly[metric.key] ? hourly[metric.key] : []
    // the next 24 hourly values for the selected metric (null where there is no data)
    readonly property var vals: {
        var out = [];
        for (var i = 0; i < 24; i++) {
            var k = start + i;
            var v = start >= 0 && k < series.length ? series[k] : null;
            out.push(v === undefined ? null : v);
        }
        return out;
    }
    readonly property var nowVal: vals.length ? vals[0] : null
    readonly property var nowBand: metric.aqi ? AQ.band(nowVal) : null
    readonly property real peak: {
        var m = 0;
        for (var i = 0; i < vals.length; i++) if (vals[i] !== null && vals[i] > m) m = vals[i];
        return m
    }

    readonly property var loc: sys.config.location || ({})
    Net { id: feed; url: AQ.url(aq.loc.lat, aq.loc.lon); cacheName: "air_quality" }
    readonly property bool hasLoc: !!sys.config.location && !(sys.config.location.lat === 0 && sys.config.location.lon === 0)
    Component.onCompleted: if (hasLoc) feed.load()
    onMiChanged: chart.requestPaint()
    onValsChanged: chart.requestPaint()

    AppHeader { id: hd; title: root.t("Air Quality"); note: (feed.status === "cached" ? root.t("OFFLINE · ") : "") + (aq.loc.name || root.t("SET LOCATION IN SETTINGS")).toUpperCase() }
    Serif { visible: !aq.hasLoc; x: 0; y: 300; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.t("Set your location in Settings"); font.pixelSize: root.fs(40) }

    Row {
        id: mrow
        anchors.top: hd.bottom; anchors.topMargin: 12; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
        Repeater {
            model: AQ.METRICS.length
            Btn { width: 156; height: 74; size: 26; label: root.t(AQ.METRICS[index].label); filled: aq.mi === index
                  onClicked: aq.mi = index }
        }
    }

    Row {
        id: nowRow
        visible: aq.hasLoc
        anchors.top: mrow.bottom; anchors.topMargin: 22; anchors.left: parent.left; anchors.leftMargin: 40
        spacing: 26
        Text {
            text: AQ.fmt(aq.nowVal); font.family: root.serif; font.pixelSize: root.fs(124); font.weight: Font.DemiBold
            color: aq.nowBand ? aq.nowBand.color : "black"
            height: 124; verticalAlignment: Text.AlignVCenter
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: 6; width: 520
            Caps { text: root.t("%1 NOW", root.t(aq.metric.label)); color: "#666"; font.pixelSize: root.fs(20) }
            Serif { visible: aq.nowBand !== null; text: aq.nowBand ? root.t(aq.nowBand.name) : ""; font.pixelSize: root.fs(44); font.weight: Font.DemiBold
                    color: aq.nowBand ? aq.nowBand.color : "black" }
            Caps { text: root.t(aq.metric.unit).toUpperCase(); color: "#777"; font.pixelSize: root.fs(18); width: 500; elide: Text.ElideRight }
        }
    }

    Caps {
        id: pk
        visible: aq.hasLoc
        anchors.top: nowRow.bottom; anchors.topMargin: 18; anchors.left: parent.left; anchors.leftMargin: 40
        color: "#333"; font.pixelSize: root.fs(20)
        text: aq.start < 0 ? root.t("NO FORECAST FOR NOW") : root.t("NEXT 24 HOURS  ·  PEAK %1", AQ.fmt(aq.peak)) + (aq.metric.aqi && aq.peak > 0 ? " (" + root.t(AQ.band(aq.peak).name).toUpperCase() + ")" : "")
    }

    Canvas {
        id: chart
        visible: aq.hasLoc
        anchors.top: pk.bottom; anchors.topMargin: 14; anchors.left: parent.left
        width: 858; height: 560
        onPaint: {
            var c = getContext("2d"); c.reset()
            var L = 70, R = 840, T = 24, B = 470
            var v = aq.vals, n = v.length, mx = 0, i
            for (i = 0; i < n; i++) if (v[i] !== null && v[i] > mx) mx = v[i]
            var vmax = aq.metric.aqi ? Math.max(100, mx * 1.05) : Math.max(1, mx * 1.2)
            function Y(x) { return B - x / vmax * (B - T) }
            var bw = (R - L) / 24
            if (aq.metric.aqi) {
                // coloured EAQI bands behind the bars
                var lo = 0
                for (var b = 0; b < AQ.BANDS.length; b++) {
                    var hi = Math.min(AQ.BANDS[b].max, vmax)
                    if (hi > lo) {
                        c.globalAlpha = 0.13; c.fillStyle = AQ.BANDS[b].color
                        c.fillRect(L, Y(hi), R - L, Y(lo) - Y(hi)); c.globalAlpha = 1
                    }
                    lo = AQ.BANDS[b].max
                    if (lo >= vmax) break
                }
            }
            // grid and y labels
            c.font = "bold 18px '" + root.sans + "'"; c.textAlign = "right"; c.textBaseline = "middle"
            var ticks = [0, vmax / 2, vmax]
            for (i = 0; i < ticks.length; i++) {
                c.strokeStyle = i === 0 ? "#777" : "#ccc"; c.lineWidth = i === 0 ? 2 : 1
                c.beginPath(); c.moveTo(L, Y(ticks[i])); c.lineTo(R, Y(ticks[i])); c.stroke()
                c.fillStyle = "#666"; c.fillText(String(Math.round(ticks[i])), L - 12, Y(ticks[i]))
            }
            // bars
            for (i = 0; i < n; i++) {
                var x = L + i * bw + bw * 0.18, w = bw * 0.64
                var val = v[i]
                if (val === null) { c.fillStyle = "#999"; c.fillRect(x, B - 4, w, 4); continue }
                var bd = aq.metric.aqi ? AQ.band(val) : null
                c.fillStyle = bd ? bd.color : "#1f5fbf"
                c.fillRect(x, Y(val), w, B - Y(val))
                if (i === 0) { c.strokeStyle = "black"; c.lineWidth = 3; c.strokeRect(x - 2, Y(val) - 2, w + 4, B - Y(val) + 2) }
            }
            // hour labels every 3 hours (local time)
            c.textAlign = "center"; c.textBaseline = "top"; c.fillStyle = "#444"
            for (i = 0; i < n; i += 3) {
                var t = aq.start >= 0 && aq.start + i < aq.times.length ? new Date(AQ.utcMs(aq.times[aq.start + i])) : null
                c.fillText(t ? (root.clock24 ? (t.getHours() < 10 ? "0" : "") + t.getHours() + "h" : (t.getHours() % 12 || 12) + (t.getHours() < 12 ? "a" : "p")) : "", L + i * bw + bw / 2, B + 12)
            }
            if (aq.start < 0) { c.fillStyle = "#666"; c.textAlign = "center"; c.fillText(root.t("No forecast available right now"), (L + R) / 2, (T + B) / 2) }
        }
    }

    Row {
        id: legend
        visible: aq.hasLoc && aq.metric.aqi
        anchors.top: chart.bottom; anchors.topMargin: 10; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8
        Repeater {
            model: AQ.BANDS
            Item {
                height: 30; width: 30 + lbl.implicitWidth
                Rectangle { x: 0; y: 4; width: 22; height: 22; color: modelData.color }
                Caps { id: lbl; x: 30; height: 30; verticalAlignment: Text.AlignVCenter; text: modelData.name === "Extremely poor" ? root.t("X. poor") : root.t(modelData.name); color: "#333"; font.pixelSize: root.fs(18); font.letterSpacing: 0.5 }
            }
        }
    }

    Caps {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 34; anchors.horizontalCenter: parent.horizontalCenter
        color: "#999"; font.pixelSize: root.fs(18)
        text: feed.status === "error" ? root.t("COULD NOT REACH OPEN-METEO. NO SAVED FORECAST.") : root.t("HOURLY FORECAST · OPEN-METEO · TIMES IN LOCAL HOURS")
    }
}

import QtQuick
Item {
    id: cal
    property int offset: 0
    property var gAll: []
    property string gStatus: "loading"
    property double winLo: 0
    property double winHi: 0
    function pad2(n) { return (n < 10 ? "0" : "") + n }
    function dayKeyOf(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime() }
    function fmt12(t) { var p = t.split(":"); var h = parseInt(p[0]); var ap = h < 12 ? "AM" : "PM"; var h12 = h % 12 === 0 ? 12 : h % 12; return h12 + ":" + p[1] + " " + ap }
    function hasEvents(d) { var k = dayKeyOf(d); for (var i = 0; i < gAll.length; i++) if (gAll[i].t === k) return true; return false }
    function gMonth() { var r = []; for (var i = 0; i < gAll.length; i++) { var d = new Date(gAll[i].t); if (d.getFullYear() === first.getFullYear() && d.getMonth() === first.getMonth()) r.push(gAll[i]) } return r }
    property date selDate: new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate())
    property bool datePicked: false      // a date was tapped: list only that day, not the upcoming 8
    function isSelToday() { return dayKeyOf(selDate) === dayKeyOf(root.now) }
    function selText() { return Qt.formatDate(selDate, "ddd d MMM").toUpperCase() }
    function dayEvents(d) { var k = dayKeyOf(d), r = []; for (var i = 0; i < gAll.length; i++) if (gAll[i].t === k) r.push(gAll[i]); return r }
    function nextEvents(n) {
        var r = [], k = dayKeyOf(root.now)
        for (var i = 0; i < gAll.length && r.length < n; i++) {
            var ev = gAll[i]
            if (ev.t < k) continue
            if (ev.t === k && ev.time !== "") { var p = ev.time.split(":"); if (ev.t + (parseInt(p[0]) * 3600 + parseInt(p[1]) * 60) * 1000 < root.now.getTime()) continue }
            r.push(ev)
        }
        return r
    }
    function parseDtVal(v, params) {
        v = v.replace(/^\s+|\s+$/g, "")
        if (params.indexOf("VALUE=DATE") >= 0 || /^[0-9]{8}$/.test(v))
            return { d: new Date(parseInt(v.substring(0, 4)), parseInt(v.substring(4, 6)) - 1, parseInt(v.substring(6, 8))), time: "" }
        var m = v.match(/^([0-9]{4})([0-9]{2})([0-9]{2})(?:T([0-9]{2})([0-9]{2})([0-9]{2})?)?(Z)?$/)
        if (!m) return null
        var Y = parseInt(m[1]), Mo = parseInt(m[2]) - 1, D = parseInt(m[3])
        var hh = m[4] !== undefined ? parseInt(m[4]) : 0, mi = m[5] !== undefined ? parseInt(m[5]) : 0, ss = m[6] !== undefined ? parseInt(m[6]) : 0
        if (m[7] === "Z") { var du = new Date(Date.UTC(Y, Mo, D, hh, mi, ss)); return { d: du, time: pad2(du.getHours()) + ":" + pad2(du.getMinutes()) } }
        return { d: new Date(Y, Mo, D, hh, mi, ss), time: m[4] !== undefined ? pad2(hh) + ":" + pad2(mi) : "" }
    }
    function dAdd(d, days) { return new Date(d.getFullYear(), d.getMonth(), d.getDate() + days, d.getHours(), d.getMinutes(), d.getSeconds()) }
    function nthWeekday(year, month, wd, n) {
        if (n > 0) { var d = new Date(year, month, 1); return d.getDate() + ((wd - d.getDay() + 7) % 7) + (n - 1) * 7 }
        var last = new Date(year, month + 1, 0); return last.getDate() - ((last.getDay() - wd + 7) % 7) + (n + 1) * 7
    }
    function addOcc(list, map, dt, timeLabel, title) {
        var k = dayKeyOf(dt)
        if (k < winLo || k > winHi) return
        var key = k + "|" + timeLabel + "|" + title
        if (map[key]) return
        map[key] = true
        list.push({ t: k, time: timeLabel, title: title })
    }
    function expandInto(list, map, base, timeLabel, rrule, title) {
        if (!rrule) { addOcc(list, map, base, timeLabel, title); return }
        var rule = {}, parts = rrule.split(";"), i
        for (i = 0; i < parts.length; i++) { var kv = parts[i].split("="); if (kv.length === 2) rule[kv[0]] = kv[1] }
        var freq = rule.FREQ || ""
        var interval = rule.INTERVAL ? parseInt(rule.INTERVAL) : 1
        if (interval < 1) interval = 1
        var count = rule.COUNT ? parseInt(rule.COUNT) : -1
        var untilK = -1
        if (rule.UNTIL) { var u = parseDtVal(rule.UNTIL, ""); if (u) untilK = dayKeyOf(u.d) }
        var wdMap = { SU: 0, MO: 1, TU: 2, WE: 3, TH: 4, FR: 5, SA: 6 }
        var cnt = 0, guard = 0
        if (freq === "DAILY") {
            var cur = new Date(base.getTime())
            while (guard++ < 5000) {
                if (count >= 0 && cnt >= count) break
                if (untilK >= 0 && dayKeyOf(cur) > untilK) break
                if (dayKeyOf(cur) > winHi) break
                addOcc(list, map, cur, timeLabel, title); cnt++
                cur = dAdd(cur, interval)
            }
        } else if (freq === "WEEKLY") {
            var days = []
            if (rule.BYDAY) { var bs = rule.BYDAY.split(","); for (var b = 0; b < bs.length; b++) if (wdMap[bs[b]] !== undefined) days.push(wdMap[bs[b]]) }
            if (!days.length) days = [base.getDay()]
            days.sort(function(a, b) { return a - b })
            var wk0 = dAdd(base, -base.getDay()), wk, done = false, w = 0, j
            while (!done && guard++ < 1000) {
                wk = dAdd(wk0, w * 7 * interval); w++
                if (dayKeyOf(wk) > winHi) break
                for (j = 0; j < days.length; j++) {
                    var occ = dAdd(wk, days[j])
                    if (occ.getTime() < base.getTime()) continue
                    if (count >= 0 && cnt >= count) { done = true; break }
                    if (untilK >= 0 && dayKeyOf(occ) > untilK) { done = true; break }
                    addOcc(list, map, occ, timeLabel, title); cnt++
                }
            }
        } else if (freq === "YEARLY") {
            var months = rule.BYMONTH ? rule.BYMONTH.split(",").map(function(x) { return parseInt(x) - 1 }) : [base.getMonth()]
            for (var y = base.getFullYear(); guard++ < 300; y += interval) {
                if (new Date(y, 0, 1).getTime() > winHi && y > base.getFullYear()) break
                var dates = []
                for (var mi2 = 0; mi2 < months.length; mi2++) {
                    var mo = months[mi2], cand
                    if (rule.BYDAY && rule.BYMONTH) {
                        var tok = rule.BYDAY.split(",")
                        for (var t2 = 0; t2 < tok.length; t2++) {
                            var mm2 = tok[t2].match(/^(-?\d+)?([A-Z]{2})$/)
                            if (!mm2 || wdMap[mm2[2]] === undefined) continue
                            cand = new Date(y, mo, nthWeekday(y, mo, wdMap[mm2[2]], mm2[1] ? parseInt(mm2[1]) : 1), base.getHours(), base.getMinutes(), base.getSeconds())
                            if (cand.getMonth() === mo) dates.push(cand)
                        }
                    } else {
                        var dom2 = rule.BYMONTHDAY ? parseInt(rule.BYMONTHDAY.split(",")[0]) : base.getDate()
                        cand = new Date(y, mo, dom2, base.getHours(), base.getMinutes(), base.getSeconds())
                        if (cand.getMonth() === mo) dates.push(cand)
                    }
                }
                dates.sort(function(a, b) { return a.getTime() - b.getTime() })
                var stop = false
                for (var q = 0; q < dates.length; q++) {
                    var occ2 = dates[q]
                    if (occ2.getTime() < base.getTime()) continue
                    if (count >= 0 && cnt >= count) { stop = true; break }
                    if (untilK >= 0 && dayKeyOf(occ2) > untilK) { stop = true; break }
                    addOcc(list, map, occ2, timeLabel, title); cnt++
                }
                if (stop) break
            }
        } else {
            addOcc(list, map, base, timeLabel, title)
        }
    }
    function parseIcs(text) {
        var now = new Date()
        winLo = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 60).getTime()
        winHi = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 400).getTime()
        var raw = text.split(/\r\n|\n|\r/), lines = [], i
        for (i = 0; i < raw.length; i++) {
            var ln = raw[i]
            if ((ln.charAt(0) === " " || ln.charAt(0) === "\t") && lines.length) lines[lines.length - 1] += ln.substring(1)
            else lines.push(ln)
        }
        var list = [], map = {}, inEv = false, cur = null
        for (i = 0; i < lines.length; i++) {
            var line = lines[i]
            if (line === "BEGIN:VEVENT") { inEv = true; cur = {} }
            else if (line === "END:VEVENT") {
                if (inEv && cur && cur.dt) expandInto(list, map, cur.dt.d, cur.dt.time, cur.rrule || "", cur.title || "(no title)")
                inEv = false; cur = null
            } else if (inEv) {
                var ci = line.indexOf(":")
                if (ci < 0) continue
                var left = line.substring(0, ci), val = line.substring(ci + 1)
                var semi = left.indexOf(";")
                var name = semi < 0 ? left : left.substring(0, semi)
                var params = semi < 0 ? "" : left.substring(semi)
                if (name === "DTSTART") cur.dt = parseDtVal(val, params)
                else if (name === "SUMMARY") cur.title = val.replace(/\\n/g, " ").replace(/\\,/g, ",").replace(/\\;/g, ";").replace(/\\\\/g, "\\")
                else if (name === "RRULE") cur.rrule = val
            }
        }
        list.sort(function(a, b) { return a.t !== b.t ? a.t - b.t : (a.time < b.time ? -1 : a.time > b.time ? 1 : 0) })
        return list
    }
    function futureOnly(list) {
        var k = dayKeyOf(root.now), r = []
        for (var i = 0; i < list.length; i++) if (list[i].t >= k) r.push(list[i])
        return r
    }
    function loadGcal() {
        try { var c = JSON.parse(sys.readData("gcal-events") || "null"); if (c && c.length) {
            // Deduplicate gAll by title to avoid duplicate entries from the ICS feed
            // (e.g., same event listed multiple times). Keeps the first occurrence of
            // each unique title; different-year entries with the same title are
            // collapsed since they represent the same recurring event.
            var seen = {}; gAll = []
            for (var i = 0; i < c.length; i++) {
                var e = c[i]
                if (!e || e.title === undefined) continue
                var dk = e.t + "|" + (e.time || "") + "|" + e.title
                if (!seen[dk]) { seen[dk] = true; gAll.push(e) }
            }
            gStatus = "cached"
        } } catch (e) {}
        // Save deduplicated result so future launches don't re-process duplicates
        if (gAll && gAll.length) sys.writeData("gcal-events", JSON.stringify(gAll))
        fetchIcs()
    }
    function fetchIcs() {
        var x = new XMLHttpRequest()
        x.onreadystatechange = function() {
            if (x.readyState !== XMLHttpRequest.DONE) return
            if (x.status === 200) {
                try {
                    var ev = parseIcs(x.responseText)
                    // Deduplicate by title to avoid duplicate entries from the ICS feed
                    // (e.g., same event listed multiple times). Different-year entries
                    // with the same title are collapsed since they represent the same
                    // recurring event (e.g., birthdays in different years).
                    var seen = {}; var deduped = []
                    for (var i = 0; i < ev.length; i++) {
                        var e = ev[i]
                        if (!e || e.title === undefined) continue
                        var dk = e.t + "|" + (e.time || "") + "|" + e.title
                        if (!seen[dk]) { seen[dk] = true; deduped.push(e) }
                    }
                    gAll = deduped; gStatus = "ok"
                    if (deduped && deduped.length) sys.writeData("gcal-events", JSON.stringify(deduped))
                } catch (e) { if (!gAll.length) gStatus = "error" }
            } else if (!gAll.length) gStatus = "error"
        }
        x.open("GET", "https://calendar.google.com/calendar/ical/jonn%40yrbmag.com/private-a8c325b465b030f33c5add7831836a36/basic.ics")
        x.send()
    }
    Component.onCompleted: cal.loadGcal()
    Timer { interval: 3600000; repeat: true; running: true; onTriggered: cal.fetchIcs() }
    readonly property var allHols: {
        var r = cal.hol.slice(), i, d, seen = {}
        var todayK = dayKeyOf(root.now)
        for (i = 0; i < gAll.length; i++) {
            if (gAll[i].t < todayK) continue
            d = new Date(gAll[i].t)
            var monthDay = ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2)
            var key = monthDay + "|" + gAll[i].title
            if (!seen[key]) { seen[key] = true; r.push([d, (gAll[i].time ? cal.fmt12(gAll[i].time) + "  " : "") + gAll[i].title, "gcal"]) }
        }
        r.sort(function(x, y) { return x[0] - y[0] })
        return r
    }
    readonly property int monthKey: root.now.getFullYear() * 12 + root.now.getMonth()     // changes once a month, not every minute
    readonly property date first: new Date(Math.floor(monthKey / 12), monthKey % 12 + offset, 1)
    readonly property var hol: root.holidays(first.getFullYear())
    readonly property date gridStart: new Date(first.getFullYear(), first.getMonth(), 1 - ((first.getDay() - root.weekStart + 7) % 7))
    function holidayOf(d) { for (var i = 0; i < hol.length; i++) if (root.sameDay(hol[i][0], d)) return hol[i][1]; return "" }
    Header { id: chh; title: root.t("Calendar") }
    Item {
        id: monthBar
        anchors.top: chh.bottom; anchors.topMargin: 10; width: 858; height: 100
        Text { anchors.verticalCenter: parent.verticalCenter; text: root.fmtDate(cal.first, "MMMM"); font.family: root.serif; font.pixelSize: root.fs(76); font.weight: Font.DemiBold }
        Caps { anchors.right: navRow.left; anchors.rightMargin: 24; anchors.verticalCenter: parent.verticalCenter; text: cal.first.getFullYear(); color: "#777"; font.pixelSize: root.fs(22) }
        Row {
            id: navRow; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 12
            Button { width: 90; label: "‹"; size: 44; onClicked: { cal.offset--; cal.selDate = new Date(root.now.getFullYear(), root.now.getMonth() + cal.offset, 1) } }
            Button { width: 120; label: root.t("Today"); size: 26; onClicked: { cal.offset = 0; cal.selDate = new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate()) } }
            Button { width: 90; label: "›"; size: 44; onClicked: { cal.offset++; cal.selDate = new Date(root.now.getFullYear(), root.now.getMonth() + cal.offset, 1) } }
        }
    }
    Grid {
        id: monthGrid
        anchors.top: monthBar.bottom; anchors.topMargin: 24
        columns: 8
        Repeater {
            model: { var n = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"], r = ["WK"]; for (var i = 0; i < 7; i++) r.push(n[(root.weekStart + i) % 7]); return r }
            Item { width: index === 0 ? 74 : 112; height: 44
                   Caps { anchors.centerIn: parent; text: index === 0 ? root.t("WK") : root.loc.dayName((root.weekStart + index - 1) % 7, Locale.ShortFormat).toUpperCase(); font.pixelSize: root.fs(18); color: index === 0 ? "#777" : (modelData === "SAT" || modelData === "SUN" ? "#777" : "black") } }
        }
        Repeater {
            model: 6 * 8
            Item {
                readonly property int row: Math.floor(index / 8)
                readonly property int col: index % 8
                readonly property date d: new Date(cal.gridStart.getFullYear(), cal.gridStart.getMonth(), cal.gridStart.getDate() + row * 7 + Math.max(0, col - 1))
                readonly property bool inMonth: d.getMonth() === cal.first.getMonth()
                readonly property bool today: root.sameDay(d, root.now)
                readonly property string hname: col > 0 ? cal.holidayOf(d) : ""
                width: col === 0 ? 74 : 112; height: 118
                Rectangle { visible: col > 0; width: parent.width; height: 1; color: "#ccc" }
                Caps { visible: col === 0; anchors.centerIn: parent; text: root.isoWeek(new Date(d.getFullYear(), d.getMonth(), d.getDate() + (8 - root.weekStart) % 7)); color: "#777"; font.pixelSize: root.fs(18) }
                Rectangle {
                    visible: col > 0 && today
                    anchors.centerIn: parent; width: 84; height: 84; radius: 42; color: "black"
                }
                Rectangle { visible: col > 0 && !today && root.sameDay(d, cal.selDate); anchors.centerIn: parent; width: 84; height: 84; radius: 42; color: "transparent"; border.color: root.accent; border.width: 4 }
                MouseArea { visible: col > 0; anchors.fill: parent; onClicked: { cal.selDate = new Date(d.getFullYear(), d.getMonth(), d.getDate()); cal.datePicked = true }}
                Text {
                    visible: col > 0
                    anchors.centerIn: parent
                    text: d.getDate()
                    font.family: root.serif; font.pixelSize: root.fs(44); font.weight: today || hname || root.sameDay(d, cal.selDate) ? Font.DemiBold : Font.Normal
                    color: today ? "white" : !inMonth ? "#aaa" : hname ? root.accent : (d.getDay() === 0 || d.getDay() === 6 ? "#666" : "black")
                }
                Rectangle { visible: hname !== "" && inMonth && !today; width: 8; height: 8; radius: 4; color: root.accent
                            anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: cal.hasEvents(d) ? -10 : 0; anchors.bottom: parent.bottom; anchors.bottomMargin: 14 }
                Rectangle { visible: col > 0 && inMonth && !today && cal.hasEvents(d); width: 8; height: 8; radius: 4; color: "black"
                            anchors.horizontalCenter: parent.horizontalCenter; anchors.horizontalCenterOffset: hname !== "" ? 10 : 0; anchors.bottom: parent.bottom; anchors.bottomMargin: 14 }
            }
        }
    }
    Column {
        anchors.top: monthGrid.bottom; anchors.topMargin: 24; spacing: 12
        Rectangle { width: 858; height: 3; color: "black" }
        Caps { text: root.t("WEEK %1  ·  DAY %2 OF %3", root.isoWeek(root.now), root.dayOfYear(root.now), root.now.getFullYear() % 4 === 0 ? 366 : 365) }
        Repeater {
            model: cal.allHols.filter(function(h) { return h[0].getMonth() === cal.first.getMonth() })
            Row {
                spacing: 20
                Text { width: 140; text: root.fmtDate(modelData[0], "ddd d"); font.family: root.serif; font.pixelSize: root.fs(32); color: root.accent; font.weight: Font.DemiBold }
                Text { text: modelData[1]; font.family: root.serif; font.pixelSize: root.fs(32) }
            }
        }
        Row {
            spacing: 12
            Btn { width: 64; height: 52; size: 24; label: "‹"; onClicked: { cal.selDate = cal.dAdd(cal.selDate, -1); cal.datePicked = true } }
            Caps { anchors.verticalCenter: parent.verticalCenter; text: (cal.datePicked ? root.t("EVENTS · %1", cal.selText()) : root.t("NEXT 8 EVENTS")) + (cal.gStatus === "cached" ? " · " + root.t("SAVED") : (cal.gStatus === "error" && cal.gAll.length === 0 ? " · " + root.t("NO SIGNAL") : "")); color: "#777"; font.pixelSize: root.fs(20); font.letterSpacing: 3 }
            Btn { width: 64; height: 52; size: 24; label: "›"; onClicked: { cal.selDate = cal.dAdd(cal.selDate, 1); cal.datePicked = true } }
        }
        Repeater {
            model: cal.datePicked ? cal.dayEvents(cal.selDate).slice(0, 8) : cal.nextEvents(8)
            Row {
                spacing: 16
                Text { width: 130; text: modelData.time !== "" ? cal.fmt12(modelData.time) : "All day"; font.family: "Noto Sans"; font.pixelSize: root.fs(26); color: "#444"; font.weight: modelData.time !== "" ? Font.DemiBold : Font.Normal }
                Text { width: 708; elide: Text.ElideRight; text: modelData.title; font.family: root.serif; font.pixelSize: root.fs(29) }
            }
        }
        Caps { visible: cal.datePicked ? cal.dayEvents(cal.selDate).length === 0 : cal.nextEvents(10).length === 0; text: cal.datePicked ? "No events this day" : "No upcoming events"; color: "#777"; font.pixelSize: root.fs(22) }
    }
}

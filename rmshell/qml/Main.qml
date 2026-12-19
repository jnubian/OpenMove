// rmshell UI — e-ink first: high contrast, no animation, no scrolling, big targets.
import QtQuick
import Rmshell 1.0
import "QuotesData.js" as QD
import "Format.js" as F
import "Holidays.js" as H
import "Astro.js" as Astro
import "Sudoku.js" as Sudoku
import "Themes.js" as Th

Rectangle {
    id: root
    width: 954; height: 1696
    color: "white"

    property string page: startPage.indexOf("app:") === 0 ? startPage : (startPage.split(/[:#]/)[0] || "home")
    property date now: new Date()
    property double lastTick: Date.now()
    property double lastInput: Date.now()
    property double wokeAt: 0
    function fontOr(f, dflt) { return f && typeof fonts !== "undefined" && fonts.families.indexOf(f) >= 0 ? f : dflt }
    property int fontRev: 0
    function refreshFonts() { fontRev++ }
    readonly property string serif: { var r = fontRev; return fontOr(setting("fonts.serif", ""), "EB Garamond") }
    readonly property string sans: { var r = fontRev; return fontOr(setting("fonts.sans", ""), "Noto Sans") }

    function touch() { lastInput = Date.now() }
    // Settings › Apps & games: hidden apps (page ids) and the page shown at start
    function appHidden(p) { return setting("apps.hidden", []).indexOf(p) >= 0 }
    function lockEnabled() { return setting("power.lockOnWake", false) === true }
    function pinExists() { try { var c = JSON.parse(sys.readData("lockpin") || "null"); return !!(c && c.hash) } catch (e) { return false } }
    function lockActive() { return lockEnabled() }
    Component.onCompleted: {
        var sp = setting("apps.startPage", "home")
        if ((startPage === "" || startPage === "home") && sp !== "home") page = sp
        if (startPage.indexOf("#quick") >= 0) quick.open()          // screenshot hook: "home#quick"
        if (lockActive()) page = "app:LockPage"
        wxData = live.weather; aiData = live.ai; newsData = sys.headlines
    }

    // Services re-announce their data on every timer (headlines on each 30 s sys.refresh, weather every 5 min)
    // even when nothing changed. These copies only change when the content does, so the lists bound to them
    // are not rebuilt: a rebuilt list repaints its whole area on the e-ink panel.
    property var wxData: ({})
    property var aiData: []
    property var newsData: []
    property int newsPageNo: 0    // News list page, kept while the launcher runs: Back from an article returns to the same list page
    function sameOr(cur, next) { return JSON.stringify(cur) === JSON.stringify(next) ? cur : next }
    Connections {
        target: live
        function onWeatherChanged() { root.wxData = root.sameOr(root.wxData, live.weather) }
        function onAiChanged() { root.aiData = root.sameOr(root.aiData, live.ai) }
    }
    Connections {
        target: sys
        function onHeadlinesChanged() { root.newsData = root.sameOr(root.newsData, sys.headlines) }
    }

    // ── settings: sys.config (config.json) read/write by dotted path ─────────
    //   root.setting("power.autoSleep", 15)      value, or the default if unset
    //   root.setSetting("power.autoSleep", 30)   merges into config.json (arrays are replaced whole)
    function setting(path, dflt) {
        var o = sys.config, ks = path.split(".")
        for (var i = 0; i < ks.length; i++) { if (o === undefined || o === null) return dflt; o = o[ks[i]] }
        return o === undefined || o === null ? dflt : o
    }
    function setSetting(path, v) {
        var ks = path.split("."), m = {}, cur = m
        for (var i = 0; i < ks.length - 1; i++) { cur[ks[i]] = {}; cur = cur[ks[i]] }
        cur[ks[ks.length - 1]] = v
        sys.setConfig(m)
    }

    // ── staying awake ────────────────────────────────────────────────────────
    // Auto-sleep after power.autoSleep idle minutes (0 = never). These pages keep the tablet awake,
    // and any app can set root.appKeepAwake = true while it needs to (reset on every page change).
    readonly property var awakePages: ["timer", "editor", "app:Pomodoro", "app:Stopwatch", "app:DeskClock", "app:ChessClock", "app:Doom", "app:Gameboy"]
    property bool appKeepAwake: false
    property string browserGoto: ""        // set before go("app:Browser"): "portal" or an address to open
    function openBrowser(what) { browserGoto = what || ""; go("app:Browser") }
    onPageChanged: {
        appKeepAwake = false
        var hub = function (p) { return p === "home" || p.indexOf("apps") === 0 }
        if (!hub(page) && page !== "sleep" && hub(prevPage)) appFrom = prevPage === "home" ? "home" : "apps"
        prevPage = page
    }
    function mustStayAwake() {
        return awakePages.indexOf(page) >= 0 || appKeepAwake || player.state === "playing" || player.state === "loading" || web.running || llm.status === "thinking" || engine.busy
            || (sys.charging && !sys.lidClosed && setting("power.awakeCharging", false))
    }
    function go(p) { touch(); page = p }
    property date sleptAt: new Date()
    function goSleep() {
        quick.visible = false
        sleptAt = new Date()
        page = "sleep"
        sleepDelay.restart()            // let the sleep screen reach the glass first
    }
    function woke() {
        // opened by the pen magnet (same sensor) or a stray wake while the cover is shut: sleep on
        if (sys.lidClosed && setting("power.coverSleep", true)) { sys.suspend(); return }
        sleepDelay.stop(); sys.cancelSuspend()
        wokeAt = Date.now(); lastInput = Date.now()
        now = new Date()
        sys.refresh()
        page = lockActive() ? "app:LockPage" : "home"
    }

    Timer {                             // 1 s heartbeat: clock (per minute), wake + idle detection
        interval: 1000; running: true; repeat: true
        onTriggered: {
            var t = Date.now()
            if (t - root.lastTick > 5000 && root.page === "sleep") root.woke()
            root.lastTick = t
            var mins = root.setting("power.autoSleep", 15)
            if (mins > 0 && root.page !== "sleep" && sys.idleSeconds() >= mins * 60 && !root.mustStayAwake()) root.goSleep()
            var d = new Date()
            if (d.getMinutes() !== root.now.getMinutes() || d.getHours() !== root.now.getHours()) root.now = d
        }
    }
    Timer { interval: 30 * 1000; running: root.page !== "sleep" && root.page !== "editor"; repeat: true; onTriggered: sys.refresh() }
    Timer { id: sleepDelay; interval: 1500; onTriggered: sys.suspend() }

    Connections {
        target: sys
        function onLidChanged() {
            if (sys.lidClosed && root.setting("power.coverSleep", true) && root.page !== "sleep") root.goSleep()
            else if (!sys.lidClosed && root.page === "sleep") root.woke()
        }
        function onPowerPressed() {
            if (root.page === "sleep") root.woke()
            else if (Date.now() - root.wokeAt > 2500) root.goSleep()
        }
    }


    function ago(iso) { var tick = root.now; return live.ago(iso) }   // re-evaluated every minute
    // ── region formatting (Settings › Location & region). Use these instead of hard-coding units. ──
    readonly property bool clock24: setting("region.clock24", true)
    readonly property bool imperial: setting("region.units", "metric") === "imperial"
    readonly property int weekStart: setting("region.weekStart", 1)          // 0 Sunday, 1 Monday, 6 Saturday
    function clock(d) { return Qt.formatTime(d, F.clockPattern(clock24)) }
    function temp(c) { return F.temp(c, imperial) }
    function tempUnit() { return F.tempUnit(imperial) }
    function dist(km, digits) { return F.dist(km, imperial, digits) }
    function speed(kmh) { return F.speed(kmh, imperial) }
    function rain(mm) { return F.rain(mm, imperial) }
    function shortDate(d) { return Qt.formatDate(d, F.datePattern("short", setting("region.dateFormat", "dmy"))) }
    function longDate(d) { return Qt.formatDate(d, F.datePattern("long", setting("region.dateFormat", "dmy"))) }
    function fullDate(d) {              // date with the month spelled out (home masthead)
        return Qt.formatDate(d, F.datePattern("full", setting("region.dateFormat", "dmy")))
    }
    function hm(s) {                    // "07:45" (as delivered by the weather feed) in the chosen clock style
        var m = minutesOf(s)
        return m < 0 ? (s || "") : clock(new Date(2000, 0, 1, Math.floor(m / 60), m % 60))
    }
    function hourLabel(h) { return F.hourLabel(h, clock24) }   // "15" -> "15" or "3p"
    function distM(m) { return F.distM(m, imperial) }          // metres: short distances in m / ft, long ones in km / mi
    function statusLine() {
        var s = sys.battery >= 0 ? "Battery " + sys.battery + "%" + (sys.charging ? " · charging" : "") : ""
        return s + (s ? "   ·   " : "") + sys.network + (browser.portal ? "   ·   Wi-Fi needs a login" : "")
    }

    Loader {
        anchors.fill: parent
        anchors.margins: root.page === "editor" || root.page === "app:Doom" || root.page === "app:Gameboy" || root.themedPage ? 0 : 48
        sourceComponent: pageHost
    }

    // ── home ────────────────────────────────────────────────────────────────
    function caps(t) { return F.caps(t) }
    // home panels and region come from config.json (Settings app)
    //   home.top / home.bottom / home.favourites / home.clockStyle / home.show* ... (Settings › Home screen)
    readonly property string homeTop: setting("home.top", "headlines")
    readonly property string homeBottom: setting("home.bottom", "today")
    readonly property bool compactMast: setting("home.clockStyle", "big") === "compact"
    readonly property bool showWeather: setting("home.showWeather", true)
    readonly property bool showSun: setting("home.showSun", true)
    readonly property bool showDaylight: setting("home.showDaylight", true)
    readonly property bool showBattery: setting("home.showBattery", true)
    readonly property bool showNetwork: setting("home.showNetwork", true)
    readonly property bool showDayOfYear: setting("home.showDayOfYear", true)
    readonly property bool showMoon: setting("home.showMoon", true)
    readonly property bool showLightRow: setting("home.showLight", true)
    readonly property bool tileNumbers: setting("home.tileNumbers", true)
    readonly property int headlineCount: Math.max(1, Math.min(4, setting("home.headlineCount", 4)))
    readonly property var homeApps: {   // the nine favourite tiles: [{ label, page }], missing slots fall back to the defaults
        var f = setting("home.favourites", []), out = []
        for (var i = 0; i < 9; i++) {
            var e = f && f.length > i ? f[i] : null
            out.push(e && e.length >= 2 ? { label: String(e[0]), page: String(e[1]) } : { label: apps[i].label, page: apps[i].page })
        }
        return out
    }
    function nextHoliday(d) { return H.nextHoliday(sys.config.holidays || "none", d) }   // [date, name, "today" | "in N days"] within 60 days, or null
    readonly property color accent: "#d4141c"            // Gallery 3 colour panel: a few colours, used where they mean something
    readonly property color green: "#178a3c"
    readonly property color blue: "#1f5fbf"
    readonly property color amber: "#e09a00"
    readonly property color lightGreen: "#5fd17f"         // readable on the black masthead
    function tempColor(t) { return F.tempColor(t) }
    function minutesOf(hhmm) { return F.minutesOf(hhmm) }
    function dayOfYear(d) { return F.dayOfYear(d) }
    function moonAge(d) { return Astro.moonAge(d) }
    function moonName(a) { return Astro.moonName(a) }
    // --- compatibility with 0.10.1 QML (custom Main kept) ---
    readonly property real textScale: { var r = fontRev; return Math.max(0.7, Math.min(1.4, Number(setting("fonts.size", 1)) || 1)) }
    function fs(n, big) { return big ? Math.round(n * Math.min(1, textScale)) : n > 72 || textScale === 1 ? n : Math.round(n * textScale) }
    function t(s) {
        var out = String(s), a = [].slice.call(arguments, 1)
        for (var i = 0; i < a.length; i++) out = out.split("%" + (i + 1)).join(a[i])
        return out
    }
    property string appFrom: page === "home" ? "home" : "apps"
    property string prevPage: page
    function backTo(p) {
        if (page === "home" || page.indexOf("apps") === 0) return p
        return p === "apps" || p === "home" ? appFrom : p
    }
    function backLabel(p) { return backTo(p) === "home" ? root.t("‹ Home") : root.t("‹ Apps") }
    readonly property var loc: Qt.locale("en_US")
    function fmtDate(d, f) { return new Date(d).toLocaleString(loc, f === undefined ? "d MMMM yyyy" : f) }
    property int sdkHints: 0
    property var sdkNotes: []
    property bool sdkNotesOn: false
    function sdkNote(i, v) {}
    property int tmTotal: 1500
    property int tmRem: 1500
    property double tmEnd: 0
    property bool tmRunning: false

    readonly property var apps: [
        { n: "01", label: "Notes",      page: "notes" },
        { n: "02", label: "News",       page: "news" },
        { n: "03", label: "Weather",    page: "weather" },
        { n: "04", label: "Calendar",   page: "calendar" },
        { n: "05", label: "Timer",      page: "timer" },
        { n: "06", label: "Sudoku",     page: "sudoku" },
        { n: "07", label: "Calculator", page: "calc" },
        { n: "08", label: "System",     page: "system" },
        { n: "09", label: "All apps",   page: "apps" } ]
    readonly property var appTabs: [
        ["Apps", [
            ["Everyday", [["Notes", "notes"], ["Notebooks", "app:Notebooks"], ["Library", "app:EpubReader"], ["Chat (AI)", "app:Chat"], ["Music", "app:Music"], ["Radio", "app:Radio"], ["ON YRB RADIO", "app:OnYrbRadio"], ["Gopher", "app:Gopher"], ["Shopping", "app:Shopping"], ["Habits", "app:Habits"], ["Tally", "app:Tally"], ["Calculator", "calc"], ["Sensors", "app:Sensors"], ["Converter", "app:Converter"], ["Tip & Split", "app:TipSplit"], ["Currency", "app:Currency"], ["Graph", "app:Graph"], ["Flashcards", "app:Flashcards"], ["Typing", "app:TypingTrainer"], ["Recipes", "app:Recipes"], ["Maps", "app:Maps"], ["Tablet Link", "app:TabletLink"], ["Handwriting", "app:HandwritingPractice"]]],
            ["Time", [["Calendar", "calendar"], ["Timer", "timer"], ["Stopwatch", "app:Stopwatch"], ["Pomodoro", "app:Pomodoro"], ["World Clock", "app:WorldClock"], ["Countdowns", "app:Countdowns"], ["Desk Clock", "app:DeskClock"], ["Chess Clock", "app:ChessClock"]]],
            ["Calm", [["Journal", "app:Journal"], ["Breathe", "app:Breathe"], ["Quotes", "app:Quotes"], ["Dice & Coin", "app:Dice"], ["Oracle Ball", "app:OracleBall"], ["Settings", "app:Settings"], ["Themes", "app:Themes"], ["Fonts", "app:Fonts"], ["System", "system"], ["Sleep", "sleep"]]] ]],
        ["Know", [
            ["Live", [["News", "news"], ["Weather", "weather"], ["Air Quality", "app:AirQuality"]].concat(sys.config.nl112 ? [["112 Nearby", "p2000"]] : []).concat([["Markets", "app:Markets"], ["Earth Live", "app:EarthLive"], ["ISS", "app:ISS"], ["SHIPS", "app:SHIPS"], ["BBS", "app:BBS"], ["Launches", "app:SpaceLaunches"], ["Hacker News", "app:HackerNews"]])],
            ["Read & learn", [["Books", "app:Books"], ["Comics", "app:Comics"], ["KOReader", "app:Koreader"], ["Sheet Music", "app:SheetMusic"], ["Browser", "app:Browser"], ["Offline Wikipedia", "app:OfflineWiki"], ["Ask Wiki", "app:AskWiki"], ["Random Article", "app:RandomArticle"], ["On This Day", "app:OnThisDay"], ["Countries", "app:Countries"], ["History", "app:HistoryTimeline"], ["Inventions", "app:Inventions"], ["Dinosaurs", "app:Dinosaurs"], ["Solar System", "app:SolarSystem"], ["Night Sky", "app:NightSky"], ["Sun & Moon", "app:SunMoon"], ["Periodic Table", "app:PeriodicTable"], ["Math", "app:MathCheatSheet"]]],
            ["Survival", [["Survival Guide", "app:SurvivalGuide"], ["First Aid", "app:FirstAid"], ["Wild Edibles", "app:WildEdibles"], ["Field Nav", "app:FieldNav"], ["Knots", "app:KnotBook"], ["Morse Code", "app:MorseTrainer"], ["Radio Frequencies", "app:RadioFrequencies"]]] ]],
        ["Games", [
            ["Board", [["Chess", "app:ChessGame"], ["Chess Puzzles", "app:ChessPuzzles"], ["Shogi", "app:Shogi"], ["Xiangqi", "app:Xiangqi"], ["Draughts", "app:Draughts"], ["Checkers", "app:Checkers"], ["Backgammon", "app:BackgammonGame"], ["Go 9×9", "app:GoNine"], ["Go", "app:Go"], ["Mill", "app:Mill"], ["Mancala", "app:Mancala"], ["Reversi", "app:Reversi"], ["Hex", "app:HexConnect"], ["Walls", "app:Walls"], ["Breakthrough", "app:Breakthrough"], ["Konane", "app:Konane"], ["Four in a Row", "app:FourRow"], ["Gomoku", "app:Gomoku"], ["Fox & Geese", "app:FoxGeese"], ["Nim", "app:Nim"], ["Dots & Boxes", "app:DotsBoxes"], ["Sea Battle", "app:SeaBattle"], ["Noughts 3D", "app:Noughts3D"], ["Ult. Noughts", "app:UltimateNoughts"], ["Noughts", "app:Noughts"]]],
            ["Action & fun", [["Doom", "app:Doom"], ["Game Boy", "app:Gameboy"], ["NES", "app:NES"], ["Game Gear", "app:GameGear"], ["Delve", "app:Delve"], ["Text Adventures", "app:TextAdventures"], ["Adventure", "app:Adventure"], ["Story Time", "app:StoryTime"], ["Snake", "app:Snake"], ["Colour Echo", "app:ColourEcho"], ["Life", "app:Life"], ["Cell Rules", "app:CellRules"], ["Fractals", "app:Fractals"], ["Gear Draw", "app:GearDraw"], ["Pixel Art", "app:PixelArt"]]],
            ["Together", [["Play nearby", "app:Nearby"], ["Party nearby", "app:PartyNearby"], ["Draw Together", "app:DrawTogether"], ["Party Games", "app:PartyGames"]]] ]],
        ["Cards", [
            ["Card games", [["Hearts", "app:Hearts"], ["Crazy Eights", "app:CrazyEights"], ["Gin Rummy", "app:GinRummy"]]],
            ["Solitaire", [["Klondike", "app:Solitaire"], ["Spider", "app:Spider"], ["FreeCell", "app:FreeCell"], ["Yukon", "app:Yukon"], ["Forty Thieves", "app:FortyThieves"], ["Canfield", "app:Canfield"], ["Baker's Dozen", "app:BakersDozen"], ["Pyramid", "app:Pyramid"], ["Golf", "app:GolfSolitaire"], ["TriPeaks", "app:TriPeaks"], ["Accordion", "app:Accordion"], ["Clock", "app:ClockSolitaire"]]],
            ["Casino & dice", [["Blackjack", "app:Blackjack"], ["Hold'em", "app:Holdem"], ["Video Poker", "app:VideoPoker"], ["Roulette", "app:Roulette"], ["Craps", "app:Craps"], ["Keno", "app:Keno"], ["Chuck-a-Luck", "app:ChuckALuck"], ["Liar's Dice", "app:LiarsDice"], ["Yacht", "app:Yacht"], ["Farkle", "app:Farkle"], ["Pig", "app:Pig"]]] ]],
        ["Puzzles", [
            ["Number & grid", [["Sudoku", "sudoku"], ["Killer Sudoku", "app:KillerSudoku"], ["Kakuro", "app:KakuroGame"], ["Calcudoku", "app:Calcudoku"], ["Futoshiki", "app:Futoshiki"], ["Skyscrapers", "app:Skyscrapers"], ["Nonograms", "app:Nonogram"], ["Binary", "app:Binary"], ["Hitori", "app:Hitori"], ["Star Battle", "app:StarBattle"], ["Tents", "app:Tents"], ["Light Up", "app:LightUp"], ["Bridges", "app:Bridges"], ["Mines", "app:Mines"]]],
            ["Spatial & colour", [["Box Pusher", "app:BoxPusher"], ["Traffic Jam", "app:TrafficJam"], ["Pipes", "app:PipeFlow"], ["Water Sort", "app:WaterSort"], ["Maze", "app:MazeWalk"], ["Lights Out", "app:LightsOut"], ["2048", "app:Merge2048"], ["Colour Clear", "app:ColourClear"], ["Flood Fill", "app:FloodFill"], ["Knight's Tour", "app:KnightsTour"], ["Eight Queens", "app:EightQueens"], ["Hanoi", "app:Hanoi"], ["Slide Puzzle", "app:SlidePuzzle"], ["Peg Solitaire", "app:PegSolitaire"], ["Mahjong", "app:Mahjong"], ["Code Breaker", "app:CodeBreaker"], ["Memory", "app:Memory"]]] ]],
        ["Words", [
            ["Word games", [["Crossword", "app:Crossword"], ["Five Letters", "app:FiveLetters"], ["Word Hive", "app:WordHive"], ["Word Grid", "app:WordGrid"], ["Word Ladder", "app:WordLadder"], ["Jumble", "app:Jumble"], ["Cryptogram", "app:Cryptogram"], ["Word Chain", "app:WordChain"], ["Ghost", "app:Ghost"], ["Word Search", "app:WordSearch"], ["Hangman", "app:Hangman"]]],
            ["Quiz", [["Trivia", "app:Trivia"]]] ]] ]
    property int appsTab: startPage.indexOf("apps#") === 0 ? parseInt(startPage.split("#")[1]) || 0 : 0
    // The page shown: built-in pages live in their own files (the router table below); apps are loaded by name.
    // Files loaded this way see this file's ids (root, quick, ...) through the context, which is how apps use root.xxx.
    readonly property var pageFiles: ({ apps: "AppsPage", news: "NewsPage", notes: "NotesPage", weather: "WeatherPage", calendar: "CalendarPage",
        sudoku: "SudokuPage", editor: "EditorPage", timer: "TimerPage", calc: "CalcPage", system: "SystemPage", sleep: "SleepScreen",
        reader: "ReaderPage", p2000: "P2000Page" })
    function pageFile(p) {
        if (p.indexOf("app:") === 0) return p.slice(4).split("#")[0]
        var f = pageFiles[p] || "HomePage"
        if (f === "HomePage" && themeInfo.home) return "themes/" + theme + "/" + themeInfo.home.replace(/\.qml$/, "")
        if (f === "AppsPage" && themeInfo.apps) return "themes/" + theme + "/" + themeInfo.apps.replace(/\.qml$/, "")
        return f
    }
    // ── themes: the home screen and the Apps page can come from themes/<id>/ (see docs/themes.md) ──
    //   theme = "newspaper" (the built-in look) or an id from Themes.js; envTheme (RMSHELL_THEME) wins, for screenshots
    readonly property string theme: { var t = envTheme || setting("theme", "newspaper"); return Th.byId(t) ? t : "newspaper" }
    readonly property var themeInfo: Th.byId(theme) || ({})
    readonly property bool themedPage: pageFile(page).indexOf("themes/") === 0 && !themeFailed
    // ── hardware keys (Bluetooth/USB keyboards, page turners; keys.cpp) ──
    // text goes to the on-screen keyboard that is showing; otherwise arrows, Page Up/Down, Space and remote
    // buttons turn pages: apps that page listen with  Connections { target: root; function onPageTurn(d) {…} }
    property var activeKeyboard: null
    signal pageTurn(int dir)              // +1 next, -1 previous
    signal hardKey(string name)           // every named key, for apps that want more (games)
    Connections {
        target: keys
        function onText(ch) {
            root.touch()
            var k = root.activeKeyboard
            if (k && k.visible) k.insertRaw(ch)
            else if (ch === " ") root.pageTurn(1)
        }
        function onActivity() { root.touch() }
        function onKey(name) {
            root.touch()
            if (name === "back") {                // right mouse button / remote back: close the keyboard, else go home
                var kb = root.activeKeyboard
                if (kb && kb.visible) kb.hide(); else if (quick.visible) quick.visible = false; else if (root.page !== "home") root.go("home")
                return
            }
            var k = root.activeKeyboard
            if (k && k.visible) {
                if (name === "backspace") { k.back(); return }
                if (name === "enter") { k.enter(); return }
                if (name === "escape") { k.hide(); return }
            }
            root.hardKey(name)
            if (["next", "right", "down", "pagedown"].indexOf(name) >= 0) root.pageTurn(1)
            else if (["prev", "left", "up", "pageup"].indexOf(name) >= 0) root.pageTurn(-1)
            else if (name === "escape" && root.page !== "home") root.go("home")
        }
    }
    property bool themeFailed: false
    function setTheme(id) { themeFailed = false; setSetting("theme", id) }
    Component {
        id: pageHost
        Loader {
            source: Qt.resolvedUrl(root.pageFile(root.page) + ".qml")
            // a broken theme page falls back to the built-in one, so a theme can never lock you out
            onStatusChanged: if (status === Loader.Error && String(source).indexOf("/themes/") >= 0) { console.log("[rmshell] theme page failed: " + source); root.themeFailed = true; source = Qt.resolvedUrl((root.page === "apps" ? "AppsPage" : "HomePage") + ".qml") }
                             else if (status === Loader.Error) console.log("[rmshell] " + (root.page.indexOf("app:") === 0 ? "app" : "page") + " failed: " + root.page)
        }
    }

    // ── reader: summary first, then the full article when it arrives ────────
    property var reader: ({ title: "", source: "", summary: "", link: "" })
    property string readerBack: "home"
    function openReader(title, source, summary, link) {
        reader = { title: title, source: source, summary: summary, link: link }
        readerBack = page === "reader" ? "home" : page
        go("reader")
    }

    // ── notes: which note the editor opens ──────────────────────────────────
    property string noteId: startPage.split(":")[1] || ""
    function openNote(id) { noteId = id; go("editor") }

    // ── helpers kept on root for apps (thin wrappers over Format.js / Holidays.js / Sudoku.js / Astro.js) ──
    function rainSummary(steps) { return F.rainSummary(steps, hm) }

    function isoWeek(d) { return F.isoWeek(d) }
    function easter(y) { return H.easter(y) }
    function nthWeekday(y, m, wd, n) { return H.nthWeekday(y, m, wd, n) }
    // Public holidays for the region chosen in Settings (config.json "holidays": nl, uk, us, de, fr, be, ca, au, ie, es, it, at, ch or none)
    function holidays(y) { return H.holidays(sys.config.holidays || "none", y) }
    function sameDay(a, b) { return F.sameDay(a, b) }

    // ── sudoku (state lives on root so it survives leaving the page) ────────
    property var sdkSol: []
    property var sdkGiven: []
    property var sdkVal: []
    property var sdkWrong: []
    property int sdkSel: -1
    property int sdkLevel: 1
    readonly property var sdkLevels: [["Easy", 40], ["Medium", 32], ["Hard", 27]]
    function sdkNew() {
        var g = Sudoku.generate(sdkLevels[sdkLevel][1])
        sdkSol = g.sol; sdkGiven = g.puz; sdkVal = g.puz.slice(); sdkWrong = []; sdkSel = -1
    }
    function sdkPut(i, v) {                      // set cell i (pen input); preset cells can't be changed
        if (i < 0 || i > 80 || sdkGiven[i]) return
        var a = sdkVal.slice(); a[i] = v; sdkVal = a; sdkWrong = []
    }
    function sdkSet(v) { sdkPut(sdkSel, v) }
    function sdkSolved() { return Sudoku.solved(sdkVal, sdkSol) }

    // ── quick settings: swipe down from the top-right corner ────────────────
    MouseArea {
        id: quickSwipe
        z: 900
        visible: !quick.visible && root.page !== "sleep" && root.page !== "editor" && root.page !== "app:Doom" && root.page !== "app:Gameboy"
        x: root.width - 360; y: 0; width: 360; height: 46
        property real y0: 0
        onPressed: function (m) { y0 = m.y }
        onReleased: function (m) { if (m.y - y0 > 60 && root.page !== "app:LockPage") { root.touch(); quick.open() } }
    }
    // a file arrived over Bluetooth (a phone shared a picture): a short note at the top
    Rectangle {
        id: btNote; z: 900; visible: false
        anchors.horizontalCenter: parent.horizontalCenter; y: 24; width: 860; height: 88; radius: 16; color: "black"
        property string file: ""
        Text { anchors.centerIn: parent; width: 820; elide: Text.ElideMiddle; horizontalAlignment: Text.AlignHCenter; color: "white"
               font.family: root.sans; font.pixelSize: 28; font.weight: Font.DemiBold; text: "Received over Bluetooth: " + btNote.file }
        MouseArea { anchors.fill: parent; onClicked: btNote.visible = false }
        Timer { id: btNoteT; interval: 6000; onTriggered: btNote.visible = false }
        Connections { target: bt; function onFileReceived(path) { btNote.file = path.split("/").pop(); btNote.visible = true; btNoteT.restart() } }
    }
    // mouse cursor (keys.cpp): an arrow with a white edge so it shows on black and on white
    Canvas {
        z: 2000; width: 30; height: 44; visible: keys.cursorShown
        x: keys.cursorX; y: keys.cursorY
        onPaint: {
            var c = getContext("2d"); c.reset()
            c.beginPath(); c.moveTo(2, 2); c.lineTo(2, 36); c.lineTo(11, 28); c.lineTo(17, 41); c.lineTo(23, 38); c.lineTo(17, 26); c.lineTo(28, 26); c.closePath()
            c.fillStyle = "black"; c.fill(); c.lineWidth = 3; c.strokeStyle = "white"; c.stroke()
        }
    }
    Loader { id: quickL; z: 1000; anchors.fill: parent; source: "QuickSettings.qml" }   // the swipe-down overlay (opened with quick.open())
    readonly property var quick: quickL.item
    // "Clean screen": flash black then white so the e-paper does a full refresh (clears ghosting)
    Rectangle { id: cleanRect; z: 1100; anchors.fill: parent; color: "black"; visible: false }
    SequentialAnimation {
        id: cleanFlash
        ScriptAction { script: { cleanRect.color = "black"; cleanRect.visible = true } }
        PauseAnimation { duration: 600 }
        ScriptAction { script: cleanRect.color = "white" }
        PauseAnimation { duration: 600 }
        ScriptAction { script: cleanRect.visible = false }
    }

    // background calendar fetcher: keeps data/gcal-events fresh (hourly) for the home Today row
    Loader { source: Qt.resolvedUrl("CalendarPage.qml"); visible: false; anchors.fill: parent }
}

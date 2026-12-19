.pragma library
// The home screen themes. Each theme lives in themes/<id>/ with its own Home.qml and Apps.qml
// (either may be left out: the built-in page is used then) and preview.png for the picker.
// "newspaper" is the built-in look (HomePage.qml, AppsPage.qml). See docs/themes.md.
// names and blurbs are shown with root.t (Themes.qml)
// t: "Newspaper"
// t: "The standard look: black masthead, headlines, numbered index"
// t: "Desktop 95"
// t: "Grey bevels, a teal desktop and a taskbar, like a 1995 PC"
// t: "Millennium"
// t: "Glossy blue taskbar and green hills, early-2000s desktop"
// t: "Pocket"
// t: "A 1990s handheld organiser: LCD green and pixel type"
// t: "Sakura"
// t: "Manga panels, screentone and cherry blossom"
// t: "Whiskers"
// t: "Cats everywhere: paw prints, cat-ear tiles, a sleepy tabby"
// t: "Terminal"
// t: "Green phosphor on black, a shell prompt for every app"
// t: "One-Bit"
// t: "Pure black and white, dithered, 1984 computer style"
// t: "Bauhaus"
// t: "Primary colours, big type and a strict grid"
// t: "Field Notes"
// t: "Lined paper, handwriting, tape and doodles"
// t: "Tiles"
// t: "Big flat colour tiles with live info"
var THEMES = [
    { id: "newspaper",  name: "Newspaper",  blurb: "The standard look: black masthead, headlines, numbered index" },
    { id: "desktop95",  name: "Desktop 95", blurb: "Grey bevels, a teal desktop and a taskbar, like a 1995 PC",   home: "Home.qml", apps: "Apps.qml" },
    { id: "millennium", name: "Millennium", blurb: "Glossy blue taskbar and green hills, early-2000s desktop",    home: "Home.qml", apps: "Apps.qml" },
    { id: "pocket",     name: "Pocket",     blurb: "A 1990s handheld organiser: LCD green and pixel type",        home: "Home.qml", apps: "Apps.qml" },
    { id: "sakura",     name: "Sakura",     blurb: "Manga panels, screentone and cherry blossom",                 home: "Home.qml", apps: "Apps.qml" },
    { id: "whiskers",   name: "Whiskers",   blurb: "Cats everywhere: paw prints, cat-ear tiles, a sleepy tabby",  home: "Home.qml", apps: "Apps.qml" },
    { id: "terminal",   name: "Terminal",   blurb: "Green phosphor on black, a shell prompt for every app",       home: "Home.qml", apps: "Apps.qml" },
    { id: "onebit",     name: "One-Bit",    blurb: "Pure black and white, dithered, 1984 computer style",         home: "Home.qml", apps: "Apps.qml" },
    { id: "bauhaus",    name: "Bauhaus",    blurb: "Primary colours, big type and a strict grid",                 home: "Home.qml", apps: "Apps.qml" },
    { id: "fieldnotes", name: "Field Notes", blurb: "Lined paper, handwriting, tape and doodles",                 home: "Home.qml", apps: "Apps.qml" },
    { id: "tiles",      name: "Tiles",      blurb: "Big flat colour tiles with live info",                        home: "Home.qml", apps: "Apps.qml" }
]
function byId(id) { for (var i = 0; i < THEMES.length; i++) if (THEMES[i].id === id) return THEMES[i]; return null }
if (typeof module !== "undefined") module.exports = { THEMES: THEMES, byId: byId }

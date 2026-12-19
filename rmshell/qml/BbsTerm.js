.pragma library
// Minimal ANSI/VT terminal for BBS sessions: a rows x cols character grid
// with cursor moves, erase ops and CP437 box-drawing. Colours are ignored
// (the tablet is e-ink).
var ROWS = 46
var COLS = 80
// CP437 codes 128..255 as Unicode (the classic BBS character set)
var CP437 = "ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜ¢£¥₧ƒáíóúñÑªº¿⌐¬½¼¡«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀αßΓπΣσµτΦΘΩδ∞φε∩≡±≥≤⌠⌡÷≈°∙·√ⁿ²■ "

function init(rowsN) {
    var s = { rowsN: Math.max(8, rowsN || ROWS), rows: [], r: 0, c: 0, st: 0, buf: "", sr: 0, sc: 0 }
    for (var i = 0; i < s.rowsN; i++) s.rows.push("")
    return s
}
function scroll(s) {
    s.rows.shift()
    s.rows.push("")
}
function put(s, ch) {
    if (s.c >= COLS) { s.c = 0; s.r++; if (s.r >= s.rowsN) { s.r = s.rowsN - 1; scroll(s) } }
    var row = s.rows[s.r]
    while (row.length < s.c) row += " "
    s.rows[s.r] = row.substring(0, s.c) + ch + row.substring(s.c + 1)
    s.c++
}
function pad(row) { while (row.length < COLS) row += " "; return row }
function csi(s, fin, prm) {
    var p = prm.split(";").map(function (v) { return parseInt(v) || 0 })
    var n = p[0] || 1
    if (fin === "H" || fin === "f") {
        s.r = Math.max(0, Math.min(s.rowsN - 1, (p[0] || 1) - 1))
        s.c = Math.max(0, Math.min(COLS - 1, (p[1] || 1) - 1))
    } else if (fin === "A") s.r = Math.max(0, s.r - n)
    else if (fin === "B") s.r = Math.min(s.rowsN - 1, s.r + n)
    else if (fin === "C") s.c = Math.min(COLS - 1, s.c + n)
    else if (fin === "D") s.c = Math.max(0, s.c - n)
    else if (fin === "G") s.c = Math.max(0, Math.min(COLS - 1, n - 1))
    else if (fin === "d") s.r = Math.max(0, Math.min(s.rowsN - 1, n - 1))
    else if (fin === "J") {
        if (prm === "1") { for (var i = 0; i < s.r; i++) s.rows[i] = ""; s.rows[s.r] = pad(s.rows[s.r]).substring(0, s.c) }
        else if (prm === "2" || prm === "3") { for (var j = 0; j < s.rowsN; j++) s.rows[j] = "" }
        else { s.rows[s.r] = pad(s.rows[s.r]).substring(0, s.c); for (var k = s.r + 1; k < s.rowsN; k++) s.rows[k] = "" }
    } else if (fin === "K") {
        if (prm === "1") s.rows[s.r] = pad(s.rows[s.r]).substring(0, s.c) + s.rows[s.r].substring(s.c)
        else if (prm === "2") s.rows[s.r] = ""
        else s.rows[s.r] = pad(s.rows[s.r]).substring(0, s.c)
    } else if (fin === "s") { s.sr = s.r; s.sc = s.c }
    else if (fin === "u") { s.r = s.sr; s.c = s.sc }
    // m (colour), h/l (modes), r (scroll region) and the rest: ignored
}
function feed(s, str) {
    for (var i = 0; i < str.length; i++) {
        var ch = str[i], code = str.charCodeAt(i)
        if (s.st === 1) {                       // after ESC
            if (ch === "[") { s.st = 2; s.buf = "" }
            else if (ch === "]") s.st = 3      // OSC: skip to BEL
            else s.st = 0
            continue
        }
        if (s.st === 2) {                      // CSI
            if (code >= 0x40 && code <= 0x7e) { csi(s, ch, s.buf); s.st = 0; s.buf = "" }
            else s.buf += ch
            continue
        }
        if (s.st === 3) { if (ch === "\u0007" || code === 0x9c) s.st = 0; continue }
        if (ch === "\u001b") { s.st = 1; continue }
        if (ch === "\r") { s.c = 0; continue }
        if (ch === "\n") { s.r++; if (s.r >= s.rowsN) { s.r = s.rowsN - 1; scroll(s) } continue }
        if (ch === "\b") { if (s.c > 0) s.c--; continue }
        if (ch === "\t") { s.c = Math.min(COLS - 1, (Math.floor(s.c / 8) + 1) * 8); continue }
        if (ch === "\u0007") continue
        if (code < 32) continue
        if (code >= 128 && code <= 255) { put(s, CP437[code - 128] || " "); continue }
        if (code === 0xfffd) { put(s, "\u00b7"); continue }   // undecodable byte
        put(s, ch)
    }
    return s
}
function render(s) {
    var out = []
    for (var i = 0; i < s.rowsN; i++) out.push(pad(s.rows[i]).replace(/[ ]+$/, ""))
    return out.join("\n")
}

.pragma library
// Project Gutenberg helpers: catalogue URLs, plain-text cleaning and reader pagination.
// Project Gutenberg's own OPDS (Atom) catalogue: fast and official (Gutendex was unreachable).
var POPULAR_URL = "https://www.gutenberg.org/ebooks/search.opds/?sort_order=downloads";
function searchUrl(q) { return "https://www.gutenberg.org/ebooks/search.opds/?query=" + encodeURIComponent(q) }
function unxml(t) {
    return String(t || "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'")
        .replace(/&#(\d+);/g, function (m, n) { return String.fromCharCode(+n) }).replace(/&amp;/g, "&").replace(/\s+/g, " ").trim();
}
// OPDS feed -> [{id, title, author, url}]; skips the "Authors"/"Subjects" navigation entries.
function summarizeOpds(xml) {
    var out = [], parts = String(xml || "").split("<entry>");
    for (var i = 1; i < parts.length; i++) {
        var e = parts[i], m = /<id>[^<]*\/ebooks\/(\d+)\.opds<\/id>/.exec(e);
        if (!m) continue;
        var t = /<title>([^<]*)<\/title>/.exec(e), a = /<content[^>]*>([^<]*)<\/content>/.exec(e);
        var id = +m[1];
        out.push({ id: id, title: unxml(t ? t[1] : "Untitled") || "Untitled", author: unxml(a ? a[1] : "") || "Unknown author",
                   url: "https://www.gutenberg.org/cache/epub/" + id + "/pg" + id + ".txt" });
    }
    return out;
}

// Gutendex result -> small record for lists and the library.
function summarize(results) {
    return (results || []).map(function (b) {
        var a = b.authors && b.authors.length ? b.authors[0].name : "Unknown author";
        return { id: b.id, title: String(b.title || "Untitled").replace(/\s+/g, " ").trim(), author: a, url: textUrl(b.formats) };
    }).filter(function (b) { return b.url });
}
// Prefer the UTF-8 plain-text edition, then any other plain-text edition.
function textUrl(formats) {
    if (!formats) return "";
    var keys = Object.keys(formats);
    for (var i = 0; i < keys.length; i++) if (/^text\/plain;.*utf-8/i.test(keys[i])) return formats[keys[i]];
    for (var j = 0; j < keys.length; j++) if (/^text\/plain/i.test(keys[j])) return formats[keys[j]];
    return "";
}
// Strip the Gutenberg licence header/footer and re-flow lines into paragraphs ("\n\n" between).
function clean(raw) {
    var t = String(raw || "").replace(/^﻿/, "").replace(/\r\n?/g, "\n");
    var s = t.search(/\*\*\*\s*START OF (THE|THIS) PROJECT GUTENBERG/i);
    if (s >= 0) { var nl = t.indexOf("\n", s); t = t.slice(nl < 0 ? s : nl + 1) }
    var e = t.search(/\*\*\*\s*END OF (THE|THIS) PROJECT GUTENBERG/i);
    if (e >= 0) t = t.slice(0, e);
    var paras = t.split(/\n\s*\n/), out = [];
    for (var i = 0; i < paras.length; i++) {
        var p = paras[i].replace(/\s*\n\s*/g, " ").replace(/[ \t]+/g, " ").trim();
        if (p) out.push(p);
    }
    return out.join("\n\n");
}
// Split cleaned text into pages of at most n characters and about LINES rendered lines, on word boundaries.
// Paragraph breaks ("\n\n") are kept and never start a page. A paragraph costs ceil(len/CPL) lines plus a gap line.
var MARK = "\u0001";
var PAGEV = 2;           // pagination version: stored with library entries so old page numbers can be migrated
var CPL = 55, LINES = 24;
function paginate(text, n) {
    var toks = String(text || "").replace(/\n\n/g, " " + MARK + " ").split(" ").filter(function (w) { return w.length });
    var pages = [], cur = "", base = 0, plen = 0;
    for (var i = 0; i < toks.length; i++) {
        var w = toks[i];
        if (w === MARK) {
            if (cur.length && cur.slice(-2) !== "\n\n") {
                var nb = base + Math.ceil(plen / CPL) + 1;
                if (cur.length + 2 > n || nb >= LINES) { pages.push(cur); cur = ""; base = 0 } else { cur += "\n\n"; base = nb }
                plen = 0;
            }
            continue;
        }
        var sep = cur.length && cur.slice(-2) !== "\n\n" ? " " : "";
        var nl = plen + (plen ? 1 : 0) + w.length;
        if (cur.length && (cur.length + sep.length + w.length > n || base + Math.ceil(nl / CPL) > LINES)) {
            pages.push(cur.replace(/\n+$/, "")); cur = w; base = 0; plen = w.length;
        } else { cur += sep + w; plen = nl }
    }
    if (cur.length) pages.push(cur.replace(/\n+$/, ""));
    return pages.length ? pages : [""];
}

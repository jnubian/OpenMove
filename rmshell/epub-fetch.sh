#!/bin/sh
# EPUB fetcher daemon for the EpubReader app: lists the stock reMarkable
# library and extracts EPUB text (rmshell QML cannot unzip or list files).
#   data/epub-ctl.json    line 1: "lib" or "open <path>"; line 2: sequence
#   data/epub-lib.json    one document per line: "<epub|pdf>|<name>|<path>"
#   data/epub-result.json line 1 sequence, line 2 title, line 3 chunk count
#   data/epub-r<N>.json   text chunks of the opened book
D=/home/root/rmshell/data
CTL=$D/epub-ctl.json
X=/home/root/.local/share/remarkable/xochitl
LAST=""
mkdir -p "$D"
echo "epub-fetch daemon started"
list_lib() {
    mkdir -p "$D/covers"
    for f in "$X"/*.epub; do
        [ -f "$f" ] || continue
        b=$(basename "$f")
        id=${b%%.*}
        nm=""
        [ -f "$X/$id.metadata" ] && nm=$(sed -n 's/.*"visibleName"[[:space:]]*:[[:space:]]*"\(.*\)".*/\1/p' "$X/$id.metadata" | sed -n '1p')
        # estimated pages: uncompressed size of the XHTML parts from the zip listing
        L=$(unzip -l "$f" 2>/dev/null)
        # a missing or bare-number name is not a title: use the EPUB's own dc:title
        if [ -z "$nm" ] || [ "$nm" = "$id" ] || echo "$nm" | grep -qE '^[0-9 ._-]+$'; then
            opfe=$(echo "$L" | awk 'tolower($4) ~ /\.opf$/ { print $4; exit }')
            if [ -n "$opfe" ]; then
                ot=$(unzip -p "$f" "$opfe" 2>/dev/null | awk '{ if (match($0, /<dc:title[^>]*>[^<]*<\/dc:title>/)) { t = substr($0, RSTART, RLENGTH); sub(/<dc:title[^>]*>/, "", t); sub(/<\/dc:title>/, "", t); print t; exit } }')
                [ -n "$ot" ] && nm=$ot
            fi
        fi
        [ -n "$nm" ] || nm=$id
        # drop a leading series number ("019 - Fear Cay" -> "Fear Cay") so the list sorts alphabetically
        nn=$(echo "$nm" | sed -e 's/^[0-9][0-9]*[[:space:]]*-[[:space:]]*//')
        [ -n "$nn" ] && nm=$nn
        sz=$(echo "$L" | awk '/\.(xhtml|html|htm)$/ { s += $1 } END { print s + 0 }')
        pp=$(( (sz + 2399) / 2400 ))
        # cover image, extracted once and cached
        cov=""
        for ce in jpg jpeg png; do [ -f "$D/covers/$id.$ce" ] && cov="$D/covers/$id.$ce" && break; done
        if [ -z "$cov" ]; then
            entry=$(echo "$L" | awk 'tolower($4) ~ /cover/ && tolower($4) ~ /\.(jpe?g|png)$/ { print $4; exit }')
            [ -n "$entry" ] || entry=$(echo "$L" | awk 'tolower($4) ~ /\.(jpe?g|png)$/ { print $4; exit }')
            if [ -n "$entry" ]; then
                rm -rf /tmp/cov.$$; mkdir -p /tmp/cov.$$
                unzip -o -q "$f" "$entry" -d /tmp/cov.$$ 2>/dev/null
                ext=${entry##*.}
                if [ -f "/tmp/cov.$$/$entry" ]; then mv "/tmp/cov.$$/$entry" "$D/covers/$id.$ext"; cov="$D/covers/$id.$ext"; fi
                rm -rf /tmp/cov.$$
            fi
        fi
        printf 'epub|%s|%s|%d|%s\n' "$nm" "$f" "$pp" "$cov"
    done | sort -t'|' -k2 > "$D/epub-lib.json.tmp"
    mv "$D/epub-lib.json.tmp" "$D/epub-lib.json"
}
extract_book() {
    P=$1
    W=/tmp/epub.$$
    rm -rf "$W"; mkdir -p "$W"
    unzip -o -q "$P" -d "$W" 2>/dev/null
    OPFREL=$(sed -n 's/.*full-path="\([^"]*\)".*/\1/p' "$W/META-INF/container.xml" 2>/dev/null | sed -n '1p')
    OPF="$W/$OPFREL"
    BASE=$(dirname "$OPFREL")
    TITLE=""; AUTHOR=""
    if [ -f "$OPF" ]; then
        TITLE=$(awk '{ if (match($0, /<dc:title[^>]*>[^<]*<\/dc:title>/)) { t = substr($0, RSTART, RLENGTH); sub(/<dc:title[^>]*>/, "", t); sub(/<\/dc:title>/, "", t); print t; exit } }' "$OPF")
        AUTHOR=$(awk '{ if (match($0, /<dc:creator[^>]*>[^<]*<\/dc:creator>/)) { t = substr($0, RSTART, RLENGTH); sub(/<dc:creator[^>]*>/, "", t); sub(/<\/dc:creator>/, "", t); print t; exit } }' "$OPF")
    fi
    [ -n "$TITLE" ] || TITLE=$(basename "$P")
    # manifest id -> href, spine order
    awk '{
        while (match($0, /<item [^>]*>/)) {
            tag = substr($0, RSTART, RLENGTH); $0 = substr($0, RSTART + RLENGTH)
            id = ""; href = ""
            if (match(tag, /id="[^"]*"/)) id = substr(tag, RSTART + 4, RLENGTH - 5)
            if (match(tag, /href="[^"]*"/)) href = substr(tag, RSTART + 6, RLENGTH - 7)
            if (id != "" && href != "") print id " " href
        }
    }' "$OPF" > /tmp/man.$$ 2>/dev/null
    sed -n 's/.*<itemref[^>]*idref="\([^"]*\)".*/\1/p' "$OPF" > /tmp/spine.$$ 2>/dev/null
    : > /tmp/flist.$$
    if [ -s /tmp/spine.$$ ] && [ -s /tmp/man.$$ ]; then
        while read sid; do
            hr=$(grep "^$sid " /tmp/man.$$ | cut -d' ' -f2- | sed -n '1p')
            [ -n "$hr" ] && echo "$W/$BASE/$hr" >> /tmp/flist.$$
        done < /tmp/spine.$$
    fi
    if [ ! -s /tmp/flist.$$ ]; then
        find "$W" -name "*.xhtml" -o -name "*.html" -o -name "*.htm" 2>/dev/null | sort > /tmp/flist.$$
    fi
    : > /tmp/txt.$$
    while read fx; do
        case "$fx" in *.xhtml|*.html|*.htm|*.xml) [ -f "$fx" ] || continue
            awk '{
                l = $0
                gsub(/<[Bb][Rr][ \/][^>]*>/, "\n", l)
                gsub(/<\/[Pp]>/, "\n\n", l)
                gsub(/<\/[Hh][1-6]>/, "\n\n", l)
                gsub(/<\/[Dd][Ii]v>/, "\n", l)
                gsub(/<[^>]*>/, "", l)
                print l
            }' "$fx" >> /tmp/txt.$$ ;;
        esac
    done < /tmp/flist.$$
    sed -e 's/&amp;/\&/g' -e 's/&lt;/</g' -e 's/&gt;/>/g' -e 's/&quot;/"/g' \
        -e "s/&#39;/'/g" -e 's/&#8217;/'"'"'/g' -e 's/&#8220;/"/g' -e 's/&#8221;/"/g' \
        -e 's/&#8212;/-/g' -e 's/&nbsp;/ /g' -e 's/&#[0-9]*;//g' /tmp/txt.$$ \
        | awk 'BEGIN { b = 0 } /^[ \t]*$/ { b++; if (b == 1) print ""; next } { b = 0; print }' > /tmp/txt2.$$
    # do not repeat an author that is already part of the title
    if [ -n "$AUTHOR" ]; then
        case "$TITLE" in *"$AUTHOR"*) TL=$TITLE ;; *) TL="$TITLE - $AUTHOR" ;; esac
    else
        TL=$TITLE
    fi
    awk -v D="$D" -v Q="$2" -v TI="$TL" '
        BEGIN { chunk = 0; n = 0; size = 0 }
        {
            l = length($0) + 1
            if (n == 0 || size + l > 2400) {
                if (n > 0) close(out)
                chunk++; n = 0; size = 0
                out = sprintf("%s/epub-r%d.json", D, chunk)
            }
            print $0 > out; n++; size += l
        }
        END {
            if (chunk == 0) { chunk = 1; print "" > (D "/epub-r1.json") }
            close(out)
            printf "%s\n%s\n%d\n", Q, TI, chunk > (D "/epub-result.json.tmp")
        }' /tmp/txt2.$$
    mv "$D/epub-result.json.tmp" "$D/epub-result.json"
    rm -rf "$W" /tmp/man.$$ /tmp/spine.$$ /tmp/flist.$$ /tmp/txt.$$ /tmp/txt2.$$
}
while :; do
    sleep 2
    [ -f "$CTL" ] || continue
    CMD=$(sed -n '1p' "$CTL")
    SEQ=$(sed -n '2p' "$CTL")
    [ -n "$SEQ" ] || continue
    [ "$SEQ" = "$LAST" ] && continue
    LAST=$SEQ
    case "$CMD" in
        lib*) list_lib ;;
        open\ *) extract_book "$(echo "$CMD" | cut -d' ' -f2-)" "$SEQ" ;;
    esac
done

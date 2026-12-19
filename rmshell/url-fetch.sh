#!/bin/sh
# Generic URL downloader daemon for OpenMove QML: polls data/fetch-request.json
# and writes data/fetch-result.json. Uses wget (follows redirects).
D=/home/root/rmshell/data
REQ=$D/fetch-request.json
field() { sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$REQ" 2>/dev/null | head -n 1; }
req_t() { sed -n 's/.*"t"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' "$REQ" 2>/dev/null | head -n 1; }
result() {
    printf '{"t":%s,"ok":%s,"msg":"%s"}\n' "$T" "$1" "$2" > "$D/fetch-result.json.tmp"
    mv "$D/fetch-result.json.tmp" "$D/fetch-result.json"
}
LAST=$(req_t); [ -n "$LAST" ] || LAST=0
echo "url-fetch daemon started (last_t=$LAST)"
while :; do
    sleep 2
    NEWT=$(req_t); [ -n "$NEWT" ] || continue; [ "$NEWT" = "$LAST" ] && continue
    LAST=$NEWT; T=$NEWT
    URL=$(field url); DEST=$(field dest)
    if [ -z "$URL" ] || [ -z "$DEST" ]; then result false "bad request"; continue; fi
    mkdir -p "$(dirname "$DEST")"
    if wget -q -T 90 -O "$DEST.tmp" "$URL" 2>/tmp/fetch-err.$$ && [ -s "$DEST.tmp" ]; then
        mv "$DEST.tmp" "$DEST"; result true "downloaded"
    else
        rm -f "$DEST.tmp"; MSG=$(tail -n 1 /tmp/fetch-err.$$ 2>/dev/null | tr -d '"\\' | cut -c1-120)
        result false "${MSG:-download failed}"
    fi
    rm -f /tmp/fetch-err.$$
done

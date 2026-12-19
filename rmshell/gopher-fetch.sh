#!/bin/sh
# Gopher fetcher daemon: polls data/gopher-request.json, fetches with nc,
# writes plain-text chunk files data/gopher-r<N>.json (lines split at <=2400
# bytes per chunk; .json name because sys.readData appends .json) and a small
# manifest data/gopher-result.json {t, chunks} or {t, error}.
D=/home/root/rmshell/data
REQ=$D/gopher-request.json
field() { sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$REQ" 2>/dev/null | head -n 1; }
req_t() { sed -n 's/.*"t"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' "$REQ" 2>/dev/null | head -n 1; }
manifest_err() {
    printf '{"t":%s,"error":"%s"}\n' "$T" "$1" > "$D/gopher-result.json.tmp"
    mv "$D/gopher-result.json.tmp" "$D/gopher-result.json"
}
LAST=$(req_t); [ -n "$LAST" ] || LAST=0
echo "gopher-fetch daemon started (last_t=$LAST)"
while :; do
    sleep 2
    NEWT=$(req_t); [ -n "$NEWT" ] || continue; [ "$NEWT" = "$LAST" ] && continue
    LAST=$NEWT; T=$NEWT
    HOST=$(field host); PORT=$(field port); SEL=$(field sel); QUERY=$(field query)
    [ -n "$PORT" ] || PORT=70
    [ -n "$HOST" ] || { manifest_err "bad host"; continue; }
    if [ -n "$QUERY" ]; then REQSEL=$(printf '%s\t%s' "$SEL" "$QUERY"); else REQSEL=$SEL; fi
    BODY=/tmp/gopher-body.$$
    { printf '%s\r\n' "$REQSEL" | nc "$HOST" "$PORT" > "$BODY" 2>/dev/null; } &
    NPID=$!
    i=0; while kill -0 $NPID 2>/dev/null && [ $i -lt 20 ]; do sleep 1; i=$((i + 1)); done
    kill $NPID 2>/dev/null; wait $NPID 2>/dev/null
    if [ ! -s "$BODY" ]; then
        manifest_err "no response from $HOST:$PORT"
        rm -f "$BODY"; continue
    fi
    awk -v D="$D" -v T="$T" '
        BEGIN { chunk = 0; n = 0; size = 0 }
        {
            sub(/\r$/, "")
            l = length($0) + 1
            if (n == 0 || size + l > 2400) {
                if (n > 0) close(out)
                chunk++; n = 0; size = 0
                out = sprintf("%s/gopher-r%d.json", D, chunk)
            }
            print $0 > out; n++; size += l
        }
        END {
            if (chunk == 0) { chunk = 1; out = sprintf("%s/gopher-r%d.json", D, chunk); print "" > out }
            close(out)
            printf "{\"t\":%s,\"chunks\":%d}\n", T, chunk > (D "/gopher-result.json.tmp")
        }' "$BODY"
    mv "$D/gopher-result.json.tmp" "$D/gopher-result.json"
    rm -f "$BODY"
done

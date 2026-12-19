#!/bin/sh
# KOReader switch daemon: polls data/koreader-request.json; on a new request,
# hands the screen back to the stock interface with xovi started (so the
# AppLoad sidebar entry with KOReader is available).
D=/home/root/rmshell/data
REQ=$D/koreader-request.json
req_t() { sed -n 's/.*"t"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' "$REQ" 2>/dev/null | head -n 1; }
result() {
    printf '{"t":%s,"ok":%s}\n' "$T" "$1" > "$D/koreader-result.json.tmp"
    mv "$D/koreader-result.json.tmp" "$D/koreader-result.json"
}
LAST=$(req_t); [ -n "$LAST" ] || LAST=0
echo "koreader-switch daemon started (last_t=$LAST)"
while :; do
    sleep 2
    NEWT=$(req_t); [ -n "$NEWT" ] || continue; [ "$NEWT" = "$LAST" ] && continue
    LAST=$NEWT; T=$NEWT
    mkdir -p /run/rmshell; touch /run/rmshell/allow-xochitl
    if /home/root/xovi/start >/home/root/koreader-switch.log 2>&1; then
        result true
    else
        result false
    fi
done

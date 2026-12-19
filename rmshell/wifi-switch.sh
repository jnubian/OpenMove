#!/bin/sh
# OpenMove Wi-Fi helper daemon: polls data/wifi-request.json every 2 s and acts on
# new requests (the QML side cannot run commands directly; sys.restartService only
# starts hard-coded services, so this daemon is started by systemd at boot).
# Modes: "list" (scan -> data/wifi-list.json), "connect" (switch to saved/open SSID).
# Always writes data/wifi-result.json with the request timestamp echoed back.
D=/home/root/rmshell/data
REQ=$D/wifi-request.json
san() { printf '%s' "$1" | tr -d '"\\' | tr '\n' ' '; }
field() { sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$REQ" 2>/dev/null | head -n 1; }
req_t() { sed -n 's/.*"t"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' "$REQ" 2>/dev/null | head -n 1; }

wlan_ip() { ip -4 addr show wlan0 2>/dev/null | grep ' inet ' | sed -n '1s/.*inet \([0-9.]*\).*/\1/p'; }
active_ssid() { nmcli -t -f IN-USE,SSID dev wifi list 2>/dev/null | grep '^\*' | head -n 1 | cut -d: -f2-; }

gen_list() {
    SAVED=$(nmcli -t -f NAME connection show 2>/dev/null)
    printf '[' > "$D/wifi-list.json.tmp"
    FIRST=1
    nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY dev wifi list 2>/dev/null | head -n 8 | while IFS=: read -r INUSE SSID_L SIG SECDNS; do
        [ -n "$SSID_L" ] || continue
        CUR=false; [ "$INUSE" = "*" ] && CUR=true
        SAV=false; printf '%s\n' "$SAVED" | grep -Fxq "$SSID_L" && SAV=true
        S=$(san "$SSID_L"); SEC=$(san "$SECDNS")
        [ "$FIRST" = 1 ] || printf ','
        FIRST=0
        printf '{"s":"%s","sig":%s,"cur":%s,"saved":%s,"sec":"%s"}' "$S" "$SIG" "$CUR" "$SAV" "$SEC"
    done >> "$D/wifi-list.json.tmp"
    printf ']' >> "$D/wifi-list.json.tmp"
    mv "$D/wifi-list.json.tmp" "$D/wifi-list.json"
}

result() {
    # $1=ok(true/false) $2=msg ; uses globals MODE, T
    printf '{"mode":"%s","ok":%s,"msg":"%s","active":"%s","ip":"%s","t":%s}' \
        "$(san "$MODE")" "$1" "$(san "$2")" "$(san "$(active_ssid)")" "$(wlan_ip)" "$T" > "$D/wifi-result.json.tmp"
    mv "$D/wifi-result.json.tmp" "$D/wifi-result.json"
}

process() {
    echo "wifi-switch: mode=$MODE ssid=$SSID t=$T"
    case "$MODE" in
        connect)
            [ -n "$SSID" ] || { result false "No network chosen"; return; }
            if nmcli -t -f NAME connection show 2>/dev/null | grep -Fxq "$SSID"; then
                nmcli connection up "$SSID" >/dev/null 2>&1
            else
                nmcli dev wifi connect "$SSID" >/dev/null 2>&1
            fi
            sleep 2
            gen_list
            if [ "$(active_ssid)" = "$SSID" ]; then
                result true "Connected to $SSID"
            else
                result false "Could not connect to $SSID"
            fi
            ;;
        *)
            gen_list
            result true "Networks updated"
            ;;
    esac
}

LAST=$(req_t); [ -n "$LAST" ] || LAST=0
echo "wifi-switch daemon started (last_t=$LAST)"
while :; do
    sleep 2
    NEWT=$(req_t)
    [ -n "$NEWT" ] || continue
    [ "$NEWT" = "$LAST" ] && continue
    LAST=$NEWT
    T=$NEWT
    MODE=$(field mode)
    SSID=$(field ssid)
    process
done

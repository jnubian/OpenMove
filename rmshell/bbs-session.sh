#!/bin/sh
# BBS session daemon: drives busybox telnet for the BBS app (rmshell QML cannot
# start processes itself, so it talks to this daemon through files).
#   data/bbs-ctl.json   line 1: "connect <host> <port>" or "disconnect"; line 2: sequence
#   data/bbs-key-seq.json / bbs-key-text.json   keystroke chunk waiting to be sent
#   data/bbs-ack.json   sequence of the last chunk sent (the app waits for this)
#   data/bbs-status.json  "connected" | "closed"
#   data/bbs-out.json   raw telnet output (truncated at every connect)
D=/home/root/rmshell/data
CTL=$D/bbs-ctl.json
KSEQ=$D/bbs-key-seq.json
KTXT=$D/bbs-key-text.json
ACK=$D/bbs-ack.json
ST=$D/bbs-status.json
OUT=$D/bbs-out.json
FIFO=/tmp/bbs-in.fifo
LAST_CTL=""
LAST_KEY=""
TPID=""
mkdir -p "$D"
echo "bbs-session daemon started"
while :; do
    sleep 1
    if [ -f "$CTL" ]; then
        CL=$(sed -n '1p' "$CTL")
        CSEQ=$(sed -n '2p' "$CTL")
        if [ -n "$CSEQ" ] && [ "$CSEQ" != "$LAST_CTL" ]; then
            LAST_CTL=$CSEQ
            case "$CL" in
                connect\ *)
                    HOST=$(echo "$CL" | awk '{print $2}')
                    PORT=$(echo "$CL" | awk '{print $3}')
                    [ -n "$PORT" ] || PORT=23
                    [ -n "$TPID" ] && { kill $TPID 2>/dev/null; exec 3>&-; wait $TPID 2>/dev/null; TPID=""; }
                    rm -f "$FIFO"; mkfifo "$FIFO" 2>/dev/null
                    : > "$OUT"
                    if [ -n "$HOST" ]; then
                        telnet "$HOST" "$PORT" < "$FIFO" > "$OUT" 2>&1 &
                        TPID=$!
                        exec 3> "$FIFO"
                        LAST_KEY=$(sed -n '1p' "$KSEQ" 2>/dev/null)
                        echo connected > "$ST"
                    fi
                    ;;
                disconnect*)
                    [ -n "$TPID" ] && { kill $TPID 2>/dev/null; exec 3>&-; wait $TPID 2>/dev/null; TPID=""; }
                    echo closed > "$ST"
                    ;;
            esac
        fi
    fi
    if [ -n "$TPID" ]; then
        if ! kill -0 "$TPID" 2>/dev/null; then
            TPID=""; exec 3>&- 2>/dev/null; echo closed > "$ST"
        fi
        KS=$(sed -n '1p' "$KSEQ" 2>/dev/null)
        if [ -n "$KS" ] && [ "$KS" != "$LAST_KEY" ]; then
            LAST_KEY=$KS
            cat "$KTXT" >&3 2>/dev/null
            echo "$KS" > "$ACK"
            : > "$KTXT"
        fi
    fi
done

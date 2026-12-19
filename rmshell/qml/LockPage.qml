import QtQuick

// PIN lock screen for OpenMove (shown on wake/boot when power.lockOnWake is on).
// First use (no PIN stored) runs setup: enter + confirm. The PIN is stored
// only as a salted SHA-256 hash in data/lockpin.json (via sys.writeData).
// Recovery (owner, via SSH): remove data/lockpin.json or set power.lockOnWake=false.
Item {
    id: lk
    width: 858
    property var pinData: null
    property string stage: "enter"
    property string pending: ""
    property string msg: ""
    property string entry: ""
    property var nowSec: new Date()
    Timer { interval: 1000; repeat: true; running: true; onTriggered: lk.nowSec = new Date() }
    readonly property bool setup: pinData === null

    function sha256hex(input) {
        var str;
        try { str = unescape(encodeURIComponent(input)); } catch (e) { str = input; }
        function rotr(x, n) { return (x >>> n) | (x << (32 - n)); }
        var primes = [], cand = 2;
        while (primes.length < 64) {
            var prime = true;
            for (var d = 2; d * d <= cand; d++) if (cand % d === 0) { prime = false; break; }
            if (prime) primes.push(cand);
            cand++;
        }
        var K = [], H = [];
        for (var i = 0; i < 64; i++) {
            K.push(Math.floor((Math.pow(primes[i], 1/3) % 1) * 4294967296) | 0);
            if (i < 8) H.push(Math.floor((Math.sqrt(primes[i]) % 1) * 4294967296) | 0);
        }
        var bitLen = str.length * 8;
        str += "\x80";
        while (str.length % 64 !== 56) str += "\x00";
        var words = [];
        for (var i = 0; i < str.length; i++) words[i >> 2] |= (str.charCodeAt(i) & 255) << ((3 - (i % 4)) * 8);
        words.push(Math.floor(bitLen / 4294967296) | 0, bitLen | 0);
        for (var j = 0; j < words.length; j += 16) {
            var w = words.slice(j, j + 16);
            var a = H[0], b = H[1], c = H[2], d = H[3], e = H[4], f = H[5], g = H[6], h = H[7];
            for (var t = 0; t < 64; t++) {
                if (t >= 16) {
                    var w15 = w[t - 15], w2 = w[t - 2];
                    var s0 = rotr(w15, 7) ^ rotr(w15, 18) ^ (w15 >>> 3);
                    var s1 = rotr(w2, 17) ^ rotr(w2, 19) ^ (w2 >>> 10);
                    w[t] = (w[t - 16] + s0 + w[t - 7] + s1) | 0;
                }
                var S1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
                var ch = (e & f) ^ (~e & g);
                var t1 = (h + S1 + ch + K[t] + w[t]) | 0;
                var S0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
                var maj = (a & b) ^ (a & c) ^ (b & c);
                var t2 = (S0 + maj) | 0;
                h = g; g = f; f = e; e = (d + t1) | 0;
                d = c; c = b; b = a; a = (t1 + t2) | 0;
            }
            H[0] = (H[0] + a) | 0; H[1] = (H[1] + b) | 0; H[2] = (H[2] + c) | 0; H[3] = (H[3] + d) | 0;
            H[4] = (H[4] + e) | 0; H[5] = (H[5] + f) | 0; H[6] = (H[6] + g) | 0; H[7] = (H[7] + h) | 0;
        }
        var out = "";
        for (var i = 0; i < 8; i++) {
            var hex = (H[i] >>> 0).toString(16);
            while (hex.length < 8) hex = "0" + hex;
            out += hex;
        }
        return out;
    }
    function loadPin() {
        try { var c = JSON.parse(sys.readData("lockpin") || "null"); pinData = (c && c.hash) ? c : null } catch (e) { pinData = null }
    }
    function dotsFor(s) { var o = ""; for (var i = 0; i < s.length; i++) o += "●"; return o }
    function tapDigit(d) {
        if (entry.length >= 16) return
        entry += d; msg = ""
        if (setup) {
            if (stage === "confirm" && entry.length >= pending.length) submit()
        } else if (pinData && entry.length >= 4 && sha256hex(pinData.salt + entry) === pinData.hash) {
            entry = ""; root.go("home")
        }
    }
    function tapBack() { entry = entry.slice(0, -1); msg = "" }
    function titleText() {
        if (setup) return stage === "enter" ? "Set a passcode" : "Confirm passcode"
        return "Enter passcode"
    }
    function submit() {
        var p = entry
        if (!p.length) return
        if (setup) {
            if (stage === "enter") {
                if (p.length < 4) { msg = "Use at least 4 characters"; entry = ""; return }
                pending = p; stage = "confirm"; msg = ""; entry = ""; return
            }
            if (p === pending) {
                var salt = "", hexd = "0123456789abcdef", i
                for (i = 0; i < 10; i++) salt += hexd.charAt(Math.floor(Math.random() * 16))
                salt += Date.now().toString(16)
                pinData = { salt: salt, hash: sha256hex(salt + p) }
                sys.writeData("lockpin", JSON.stringify(pinData))
                entry = ""; pending = ""; stage = "enter"; msg = ""
                root.go("home")
            } else {
                stage = "enter"; pending = ""; entry = ""; msg = "Passcodes did not match — try again"
            }
            return
        }
        if (sha256hex(pinData.salt + p) === pinData.hash) { entry = ""; root.go("home") }
        else { msg = "Wrong passcode"; entry = "" }
    }
    Component.onCompleted: lk.loadPin()

    Column {
        anchors.top: parent.top; anchors.topMargin: 150; anchors.horizontalCenter: parent.horizontalCenter
        width: 858; spacing: 24
        Text {
            width: parent.width; horizontalAlignment: Text.AlignHCenter
            text: Qt.formatTime(lk.nowSec, root.clock24 ? "HH:mm:ss" : "h:mm:ss AP")
            font.family: root.serif; font.pixelSize: 72; font.weight: Font.DemiBold; color: "black"
        }
        Text {
            width: parent.width; horizontalAlignment: Text.AlignHCenter
            text: lk.titleText()
            font.family: root.serif; font.pixelSize: 48; font.weight: Font.DemiBold; color: "black"
        }
        Text {
            width: parent.width; horizontalAlignment: Text.AlignHCenter
            text: entry.length ? lk.dotsFor(entry) : "○ ○ ○ ○ ○ ○"
            font.family: "Noto Sans"; font.pixelSize: 36; color: entry.length ? "black" : "#999"
        }
        Text {
            width: parent.width; horizontalAlignment: Text.AlignHCenter
            visible: lk.msg !== ""
            text: lk.msg
            font.family: "Noto Sans"; font.pixelSize: 24; color: root.accent
        }
    }

    Btn {
        id: actionBtn
        anchors.bottom: pinPad.top; anchors.bottomMargin: 20; anchors.horizontalCenter: parent.horizontalCenter
        width: 320
        label: lk.setup ? (lk.stage === "enter" ? "Continue" : "Set passcode") : "Unlock"
        dim: entry.length === 0
        onClicked: lk.submit()
    }
    Column {
        id: pinPad
        anchors.bottom: parent.bottom; anchors.bottomMargin: 30; anchors.horizontalCenter: parent.horizontalCenter
        spacing: 16
        Repeater {
            model: [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]]
            Row {
                spacing: 16
                Repeater {
                    model: modelData
                    Rectangle {
                        width: 200; height: 110; radius: 14
                        color: digitMa.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                        Text { anchors.centerIn: parent; text: modelData; font.family: "Noto Sans"; font.weight: Font.DemiBold; font.pixelSize: 48 }
                        MouseArea { id: digitMa; anchors.fill: parent; onClicked: lk.tapDigit(modelData) }
                    }
                }
            }
        }
        Row {
            spacing: 16
            Rectangle {
                width: 200; height: 110; radius: 14
                color: clearMa.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                Text { anchors.centerIn: parent; text: "CLEAR"; font.family: "Noto Sans"; font.weight: Font.DemiBold; font.pixelSize: 28 }
                MouseArea { id: clearMa; anchors.fill: parent; onClicked: { lk.entry = ""; lk.msg = "" } }
            }
            Rectangle {
                width: 200; height: 110; radius: 14
                color: zeroMa.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                Text { anchors.centerIn: parent; text: "0"; font.family: "Noto Sans"; font.weight: Font.DemiBold; font.pixelSize: 48 }
                MouseArea { id: zeroMa; anchors.fill: parent; onClicked: lk.tapDigit("0") }
            }
            Rectangle {
                width: 200; height: 110; radius: 14
                color: delMa.pressed ? "#ddd" : "white"; border.width: 3; border.color: "black"
                Text { anchors.centerIn: parent; text: "DEL"; font.family: "Noto Sans"; font.weight: Font.DemiBold; font.pixelSize: 28 }
                MouseArea { id: delMa; anchors.fill: parent; onClicked: lk.tapBack(); onPressAndHold: delRep.start(); onReleased: delRep.stop(); onCanceled: delRep.stop() }
            }
        }
        Timer { id: delRep; interval: 120; repeat: true; running: false; onTriggered: lk.tapBack() }
    }
}

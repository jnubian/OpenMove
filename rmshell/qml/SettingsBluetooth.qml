import QtQuick
// Settings › Bluetooth: turn the radio on and off, pair and manage keyboards, page turners, phones and
// headphones, and make the tablet visible so a phone can pair and send pictures. bt.on in config.json.
Column {
    id: sb
    width: 858; spacing: 20
    readonly property bool on: bt.state === "on"
    readonly property var mine: bt.devices.filter(function (d) { return d.paired })
    readonly property var nearby: bt.devices.filter(function (d) { return !d.paired })
    property int nearPage: 0
    readonly property int perPage: 6
    onNearbyChanged: nearPage = Math.min(nearPage, Math.max(0, Math.ceil(nearby.length / perPage) - 1))
    function glyph(k) { return ({ keyboard: "⌨", audio: "♫", phone: "☎", computer: "▣", mouse: "◉", gamepad: "✚" })[k] || "•" }
    function kindName(k) { return root.t(({ keyboard: "keyboard or remote", audio: "audio", phone: "phone", computer: "computer", mouse: "mouse", gamepad: "game controller" })[k] || "device") }
    // t: "keyboard or remote"  // t: "audio"  // t: "phone"  // t: "computer"  // t: "mouse"  // t: "game controller"  // t: "device"
    Component.onDestruction: if (bt.scanning) bt.scan(false)
    // screenshot/test hook: app:Settings#Bluetooth+on turns the radio on and searches
    Component.onCompleted: if (root.page.indexOf("+on") > 0 && bt.state === "off") bt.setOn(true)
    Connections { target: bt; enabled: root.page.indexOf("+on") > 0; function onStateChanged() { if (bt.state === "on") bt.scan(true) } }

    Text { visible: !bt.available; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(26)
           text: root.t("This tablet has no Bluetooth radio.") }

    Row {
        visible: bt.available; spacing: 18
        Btn { width: 420; height: 96; size: 30; filled: sb.on || bt.state === "starting"
              label: bt.state === "starting" ? root.t("Starting…") : bt.state === "stopping" ? root.t("Stopping…") : sb.on ? root.t("Bluetooth: on") : root.t("Bluetooth: off")
              onClicked: { var v = !(sb.on || bt.state === "starting"); root.setSetting("bt.on", v); bt.setOn(v) } }
        Btn { width: 420; height: 96; size: 26; visible: sb.on; filled: bt.discoverable
              label: bt.discoverable ? root.t("Visible to phones") : root.t("Make visible (3 min)")
              onClicked: bt.setDiscoverable(!bt.discoverable) }
    }
    Text { visible: bt.available && !sb.on && bt.state !== "starting"; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#555"
           text: root.t("Off by default to save battery. Turn it on to use a Bluetooth keyboard, a page turner, or to receive pictures from a phone. Unofficial: reMarkable ships the radio switched off.") }

    // what to do now: the pairing code, or the last result
    Rectangle {
        visible: bt.prompt !== ""; width: 858; height: visible ? promptText.height + 40 : 0; radius: 14; color: "black"
        Text { id: promptText; x: 24; y: 20; width: 810; wrapMode: Text.WordWrap; color: "white"
               font.family: root.sans; font.pixelSize: root.fs(36); font.weight: Font.Bold; text: root.t(bt.prompt) }
        // t: "Type %1 on %2, then press Enter"
        // t: "Check that %1 shows %2 and accept it there"
    }
    Text { visible: bt.message !== "" && bt.prompt === ""; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(24)
           font.weight: Font.DemiBold; text: root.t(bt.message); color: bt.message.indexOf("Couldn't") === 0 || bt.message.indexOf("Failed") === 0 ? root.accent : "black" }

    // messages from bt.cpp (bt.message):
    // t: "Bluetooth didn't start (no adapter after 20 s)"
    // t: "This tablet has no Bluetooth radio"
    // t: "Couldn't load the Bluetooth driver"
    // t: "Bluetooth didn't switch on. Turn it off and on again, or restart the tablet."
    // t: "The audio add-on isn't installed"
    // t: "Playing…"
    // t: "Played. Did you hear it?"
    // t: "Couldn't play: audio didn't start; turn Bluetooth off and on"
    // t: "Couldn't play: connect headphones or a speaker first"
    // t: "Couldn't play: %1"
    // t: "Couldn't pair: %1"
    // t: "Couldn't connect: %1"
    // t: "Failed: %1"
    // t: "Pairing with %1…"
    // t: "Paired. Connecting…"
    // t: "Connecting to %1…"
    // t: "Connected to %1"
    // t: "Disconnected"
    // t: "Forgot it"
    // ── paired ──
    Caps { visible: sb.on; text: root.t("MY DEVICES"); color: "#777"; font.pixelSize: root.fs(18) }
    Text { visible: sb.on && sb.mine.length === 0; width: 858; font.family: root.serif; font.pixelSize: root.fs(28); color: "#777"; text: root.t("Nothing paired yet.") }
    Repeater {
        model: sb.on ? sb.mine : []
        Item {
            width: 858; height: 92
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc" }
            Text { width: 56; anchors.verticalCenter: parent.verticalCenter; text: sb.glyph(modelData.kind); font.family: "Noto Sans"; font.pixelSize: 38 }
            Column {
                x: 62; anchors.verticalCenter: parent.verticalCenter; width: 440
                Text { width: parent.width; elide: Text.ElideRight; text: modelData.name; font.family: root.serif; font.pixelSize: root.fs(34); font.weight: Font.DemiBold }
                Text { text: (modelData.connected ? root.t("Connected") : bt.pairing === modelData.address ? root.t("Connecting…") : root.t("Not connected")) + " · " + sb.kindName(modelData.kind)
                       font.family: root.sans; font.pixelSize: root.fs(19); color: modelData.connected ? root.green : "#777" }
            }
            Btn { x: 512; anchors.verticalCenter: parent.verticalCenter; width: 190; height: 72; size: 24
                  label: modelData.connected ? root.t("Disconnect") : root.t("Connect")
                  onClicked: modelData.connected ? bt.disconnectDevice(modelData.address) : bt.connectDevice(modelData.address) }
            Btn { x: 716; anchors.verticalCenter: parent.verticalCenter; width: 142; height: 72; size: 24; label: root.t("Forget")
                  onClicked: bt.forget(modelData.address) }
        }
    }

    // ── nearby ──
    Item {
        visible: sb.on; width: 858; height: 72
        Caps { anchors.verticalCenter: parent.verticalCenter; text: bt.scanning ? root.t("NEARBY  ·  SEARCHING") : root.t("NEARBY"); color: "#777"; font.pixelSize: root.fs(18) }
        Btn { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 240; height: 72; size: 26; filled: bt.scanning
              label: bt.scanning ? root.t("Stop") : root.t("Search"); onClicked: { sb.nearPage = 0; bt.scan(!bt.scanning) } }
    }
    Text { visible: sb.on && sb.nearby.length === 0; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#555"
           text: bt.scanning ? root.t("Looking… Put the device in pairing mode (usually: hold its Bluetooth or power button until a light blinks).")
                             : root.t("Tap Search, put the device in pairing mode, then tap it here.") }
    Repeater {
        model: sb.on ? sb.nearby.slice(sb.nearPage * sb.perPage, sb.nearPage * sb.perPage + sb.perPage) : []
        Item {
            width: 858; height: 84
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ccc" }
            Text { width: 56; anchors.verticalCenter: parent.verticalCenter; text: sb.glyph(modelData.kind); font.family: "Noto Sans"; font.pixelSize: 34; color: "#444" }
            Text { x: 62; width: 560; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                   text: modelData.name; font.family: root.serif; font.pixelSize: root.fs(32) }
            Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                   text: bt.pairing === modelData.address ? root.t("PAIRING…") : root.t("PAIR ›"); font.family: root.sans; font.pixelSize: root.fs(20); font.weight: Font.Bold; font.letterSpacing: 2 }
            MouseArea { anchors.fill: parent; onClicked: { root.touch(); bt.pair(modelData.address) } }
        }
    }
    Row {
        visible: sb.on && sb.nearby.length > sb.perPage; spacing: 18
        Btn { width: 200; height: 72; size: 24; label: root.t("‹ Prev"); dim: sb.nearPage === 0; onClicked: if (sb.nearPage > 0) sb.nearPage-- }
        Text { width: 160; height: 72; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; font.family: root.sans; font.pixelSize: root.fs(24)
               text: (sb.nearPage + 1) + " / " + Math.ceil(sb.nearby.length / sb.perPage) }
        Btn { width: 200; height: 72; size: 24; label: root.t("Next ›"); dim: (sb.nearPage + 1) * sb.perPage >= sb.nearby.length
              onClicked: if ((sb.nearPage + 1) * sb.perPage < sb.nearby.length) sb.nearPage++ }
    }

    // headphone audio is an optional download (music, radio, browser sound)
    Caps { visible: bt.available; text: root.t("HEADPHONE AUDIO"); color: "#777"; font.pixelSize: root.fs(18) }
    Text { visible: bt.available; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(22); color: "#444"
           text: (bt.audio ? root.t("Installed. Music, Radio and the browser play on Bluetooth headphones or a speaker.")
                           : root.t("Music, Radio and browser sound on Bluetooth headphones or a speaker need a separate download (about 55 MB, 165 MB on the tablet)."))
                 + (bt.audioProgress !== "" ? "\n" + root.t(bt.audioProgress) : "") }
    // t: "Looking for the download…"
    // t: "No audio download found for this version of OpenMove."
    // t: "Couldn't fetch the checksum: %1"
    // t: "The release has a broken checksum file."
    // t: "Can't write to %1"
    // t: "Downloading %1 of %2 MB"
    // t: "Downloading %1 MB"
    // t: "Download failed: %1"
    // t: "The download is damaged (checksum mismatch). Nothing was installed. Try again."
    // t: "Unpacking…"
    // t: "Couldn't unpack the download: %1"
    // t: "Headphone audio is installed."
    // t: "Removing…"
    // t: "Headphone audio is removed."
    // t: "Couldn't remove it: audio is still in use. Try again in a moment."
    Row {
        visible: bt.available; spacing: 18
        Btn { visible: !bt.audio; width: 420; height: 80; size: 26; filled: true; dim: bt.audioBusy
              label: bt.audioBusy ? root.t("Installing…") : root.t("Install headphone audio"); onClicked: if (!bt.audioBusy) bt.installAudio() }
        Btn { visible: bt.audio && sb.on; width: 420; height: 80; size: 24; label: root.t("♫  Test sound")
              onClicked: bt.say("Hello. This is your reMarkable, speaking over Bluetooth.") }
        Btn { visible: bt.audio; width: 420; height: 80; size: 24; dim: bt.audioBusy; label: root.t("Remove headphone audio")
              onClicked: if (!bt.audioBusy) bt.removeAudio() }
    }
    Rectangle { visible: sb.on; width: 858; height: 2; color: "black" }
    Text {
        visible: sb.on; width: 858; wrapMode: Text.WordWrap; font.family: root.sans; font.pixelSize: root.fs(21); color: "#444"; lineHeight: 1.1
        text: root.t("Keyboards type into any text field (layout: Keyboard & input). Page turners and remotes turn pages in Books, the Browser, News and the reader.") + "\n"
            + root.t("Pictures: tap Make visible, then share a photo to “reMarkable Move” from an Android phone. It lands in your pictures for the sleep screen. iPhones can't send files over Bluetooth: use the Phone page instead.")
            + (keys.devices.length ? "\n" + root.t("Keys from: %1", keys.devices.join(", ")) : "")
    }
}

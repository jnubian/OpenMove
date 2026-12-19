import QtQuick
// Settings: a list of categories; each category is its own file, Settings<Name>.qml, loaded below
// the header. Values live in /home/root/rmshell/config.json (root.setting / root.setSetting).
// "app:Settings#power" opens a category directly.
Item {
    id: sg
    // category names and descriptions are translated where shown (the first column is the id)
    // t: "Language"
    // t: "English, Nederlands, Deutsch, Français, Español…"
    // t: "Home screen"
    // t: "Theme, fonts, panels, favourite apps, clock"
    // t: "Power & sleep"
    // t: "Auto-sleep, cover, CPU speed, Wi-Fi"
    // t: "Location & region"
    // t: "City, time zone, units, holidays, currency"
    // t: "Apps & games"
    // t: "Start page, hidden apps, game options"
    // t: "Keyboard & input"
    // t: "Keyboard layout and touch options"
    // t: "Bluetooth"
    // t: "Keyboards, page turners, phones, headphones"
    // t: "News"
    // t: "Sources, headlines, 112 Nearby"
    // t: "Phone page"
    // t: "Add feeds, list items, notes and books from a phone"
    // t: "Offline AI"
    // t: "Model, answer length, style"
    // t: "Data & about"
    // t: "Storage, reset app data, version"
    readonly property var cats: [
        ["Network", "Wi-Fi & network", "Current network, signal, switch saved networks"],
        ["Language", "Language", "English, Nederlands, Deutsch, Français, Español…"],
        ["Home", "Home screen", "Theme, fonts, panels, favourite apps, clock"],
        ["Power", "Power & sleep", "Auto-sleep, cover, CPU speed, Wi-Fi"],
        ["Region", "Location & region", "City, time zone, units, holidays, currency"],
        ["Apps", "Apps & games", "Start page, hidden apps, game options"],
        ["Input", "Keyboard & input", "Keyboard layout and touch options"],
        ["Bluetooth", "Bluetooth", "Keyboards, page turners, phones, headphones"],
        ["News", "News", "Sources, headlines, 112 Nearby"],
        ["Web", "Phone page", "Add feeds, list items, notes and books from a phone"],
        ["AI", "Offline AI", "Model, answer length, style"],
        ["Data", "Data & about", "Storage, reset app data, version"]
    ]
    property string cat: ""
    Component.onCompleted: {
        var h = root.page.split("#")[1] || ""
        for (var i = 0; i < cats.length; i++) if (cats[i][0].toLowerCase() === h.toLowerCase().split("+")[0]) cat = cats[i][0]
        if (root.setting("updates.check", false) && Date.now() - root.setting("updates.lastCheck", 0) > 7 * 86400000) sys.checkUpdate()
    }
    function title() { for (var i = 0; i < cats.length; i++) if (cats[i][0] === cat) return root.t(cats[i][1]); return root.t("Settings") }
    // "Check for updates weekly" (updates.check, off by default): look when Settings opens if the last
    // check is a week old, and show a small notice. Nothing is downloaded or installed.
    readonly property string updAvail: root.setting("updates.check", false) ? root.setting("updates.available", "") : ""
    Connections {
        target: sys
        function onUpdateInfo(info) {
            root.setSetting("updates.lastCheck", info.error ? Date.now() - 6 * 86400000 : Date.now())   // failed: try again in a day
            if (info.error) return
            root.setSetting("updates.available", info.newer ? info.latest : "")
        }
    }
    function has(c) { return sys.fileExists(Qt.resolvedUrl("Settings" + c + ".qml")) }

    Item {
        id: hd; width: 858; height: 120
        Btn { id: bk; label: sg.cat ? root.t("‹ Settings") : root.backLabel("apps"); width: 220; anchors.verticalCenter: parent.verticalCenter
              onClicked: sg.cat ? sg.cat = "" : root.go(root.backTo("apps")) }
        Text { anchors.left: bk.right; anchors.leftMargin: 28; anchors.verticalCenter: parent.verticalCenter
               text: sg.title(); font.family: root.serif; font.pixelSize: root.fs(58); font.weight: Font.DemiBold }
    }

    Column {
        id: catList
        visible: sg.cat === ""
        y: hd.height + 10; width: 858
        Repeater {
            model: sg.cats
            Item {
                visible: sg.has(modelData[0])
                width: 858; height: visible ? 128 : 0
                Rectangle { width: 858; height: 2; color: "black" }
                Text { x: 0; y: 22; text: root.t(modelData[1]); font.family: root.serif; font.pixelSize: root.fs(44); font.weight: Font.DemiBold }
                Text { x: 0; y: 80; text: root.t(modelData[2]); font.family: root.serif; font.pixelSize: root.fs(26); color: "#666" }
                Text { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: "›"; font.pixelSize: root.fs(60); font.family: root.serif }
                MouseArea { anchors.fill: parent; onClicked: { root.touch(); sg.cat = modelData[0] } }
            }
        }
    }

    Serif { visible: sg.cat === "" && sg.updAvail !== ""; y: catList.y + catList.height + 10; width: 858; wrapMode: Text.WordWrap
            font.pixelSize: root.fs(26); color: "#444"; text: root.t("Update %1 is available. See Data & about.", sg.updAvail) }

    // the category page fills the space under the header
    Loader {
        y: hd.height + 10; width: 858; height: sg.height - y
        source: sg.cat ? "Settings" + sg.cat + ".qml" : ""
    }
}

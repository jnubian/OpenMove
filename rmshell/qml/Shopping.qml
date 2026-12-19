import QtQuick
Item {
    id: sh
    readonly property var base: ["Milk", "Bread", "Eggs", "Cheese", "Butter", "Yoghurt", "Coffee", "Tea", "Fruit", "Bananas", "Apples", "Vegetables",
                                  "Tomatoes", "Onions", "Potatoes", "Pasta", "Rice", "Chicken", "Mince", "Fish", "Sauce", "Cereal", "Peanut butter", "Water",
                                  "Juice", "Beer", "Snacks", "Chocolate", "Toilet paper", "Kitchen roll", "Soap", "Shampoo", "Toothpaste", "Detergent", "Bin bags", "Batteries"]
    property var need: ({})
    // t: "Milk"  // t: "Bread"  // t: "Eggs"  // t: "Cheese"  // t: "Butter"  // t: "Yoghurt"  // t: "Coffee"  // t: "Tea"  // t: "Fruit"
    // t: "Bananas"  // t: "Apples"  // t: "Vegetables"  // t: "Tomatoes"  // t: "Onions"  // t: "Potatoes"  // t: "Pasta"  // t: "Rice"
    // t: "Chicken"  // t: "Mince"  // t: "Fish"  // t: "Sauce"  // t: "Cereal"  // t: "Peanut butter"  // t: "Water"  // t: "Juice"  // t: "Beer"
    // t: "Snacks"  // t: "Chocolate"  // t: "Toilet paper"  // t: "Kitchen roll"  // t: "Soap"  // t: "Shampoo"  // t: "Toothpaste"
    // t: "Detergent"  // t: "Bin bags"  // t: "Batteries"
    readonly property var items: base.concat(Object.keys(need).filter(function (k) { return base.indexOf(k) < 0 }))   // plus items added from the phone page
    readonly property int count: Object.keys(need).length
    function toggle(n) { var o = JSON.parse(JSON.stringify(need)); if (o[n]) delete o[n]; else o[n] = true; need = o; sys.writeData("shopping", JSON.stringify(o)) }
    function reload() { try { need = JSON.parse(sys.readData("shopping") || "{}") } catch (e) { need = {} } }
    Component.onCompleted: reload()
    Connections { target: web; function onDataChanged(n) { if (n === "shopping") sh.reload() } }
    AppHeader { id: hd; title: root.t("Shopping"); note: sh.count ? root.t("%1 TO GET", sh.count) : root.t("LIST EMPTY") }
    Serif { id: hint; anchors.top: hd.bottom; anchors.topMargin: 6; width: 858; wrapMode: Text.WordWrap; color: "#777"; font.pixelSize: root.fs(28)
            text: root.t("Tap what you need. Tap again in the shop when it's in the basket.") }
    Flickable {
        anchors.top: hint.bottom; anchors.topMargin: 20; width: 858; height: clr.y - y - 12
        contentWidth: width; contentHeight: gr.height; clip: true; boundsBehavior: Flickable.StopAtBounds
    Grid {
        id: gr; columns: 3; spacing: 12
        Repeater { model: sh.items
            Rectangle { width: (858 - 24) / 3; height: 92; radius: 12; border.width: 3
                readonly property bool on: sh.need[modelData] === true
                color: on ? "black" : "white"
                Text { anchors.centerIn: parent; text: root.t(modelData); font.family: root.serif; font.pixelSize: root.fs(36); font.weight: parent.on ? Font.DemiBold : Font.Normal
                       color: parent.on ? "white" : "black" }
                MouseArea { anchors.fill: parent; onClicked: sh.toggle(modelData) } } }
    }
    }
    Btn { id: clr; anchors.bottom: parent.bottom; width: 858; label: root.t("Clear the list"); dim: sh.count === 0
          onClicked: { sh.need = {}; sys.writeData("shopping", "{}") } }
}

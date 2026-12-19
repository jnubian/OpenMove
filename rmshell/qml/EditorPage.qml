import QtQuick
import Rmshell 1.0
Item {
    Row {
        id: bar
        x: 3; y: 6; spacing: 3
        Tool { width: 100; label: root.t("‹ Notes"); onClicked: { canvas.close(); root.go("notes") } }
        Tool { width: 84; label: root.t("Pen"); active: canvas.tool === "pen"; onClicked: canvas.tool = "pen" }
        Tool { width: 100; label: root.t("Eraser"); active: canvas.tool === "eraser"; onClicked: canvas.tool = "eraser" }
        Tool { width: 92; label: [root.t("Fine"), root.t("Medium"), root.t("Bold")][canvas.size]; onClicked: canvas.size = (canvas.size + 1) % 3 }
        Tool { width: 90; label: root.t("Undo"); enabled2: canvas.canUndo; onClicked: canvas.undo() }
        Tool { width: 90; label: root.t("Redo"); enabled2: canvas.canRedo; onClicked: canvas.redo() }
        Tool { width: 56; label: "‹"; enabled2: canvas.page > 0; onClicked: canvas.gotoPage(canvas.page - 1) }
        Item {
            width: 76; height: 84
            Text { anchors.centerIn: parent; text: (canvas.page + 1) + "/" + canvas.pageCount; font.family: root.sans; font.pixelSize: root.fs(26); font.weight: Font.DemiBold }
        }
        Tool { width: 56; label: "›"; enabled2: canvas.page < canvas.pageCount - 1; onClicked: canvas.gotoPage(canvas.page + 1) }
        Tool { width: 56; label: "+"; onClicked: canvas.addPage() }
        Tool { id: sendBtn; width: 88; label: sendMsg !== "" ? sendMsg : root.t("Send"); property string sendMsg: ""
               onClicked: { var e = canvas.sendToLibrary(); sendMsg = e === "" ? root.t("Sent") : root.t("Failed"); sendReset.restart() }
               Timer { id: sendReset; interval: 3000; onTriggered: sendBtn.sendMsg = "" } }
    }
    Rectangle { id: rule; anchors.top: bar.bottom; anchors.topMargin: 6; width: parent.width; height: 2; color: "black" }
    InkCanvas {
        id: canvas
        anchors.top: rule.bottom; anchors.bottom: parent.bottom; width: parent.width
        Component.onCompleted: Qt.callLater(function() { canvas.open(root.noteId) })
    }
    Item {                                      // pen calibration (first use)
        anchors.fill: canvas
        visible: canvas.calibrationStep >= 0
        Rectangle { anchors.fill: parent; color: "white" }
        Column {
            anchors.centerIn: parent; spacing: 16; width: 760
            Text { text: root.t("Set up the pen"); font.family: root.serif; font.pixelSize: root.fs(64); font.weight: Font.DemiBold; anchors.horizontalCenter: parent.horizontalCenter }
            Text { width: parent.width; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                   text: root.t("Tap the centre of the circle with the pen tip (%1 of 2).", canvas.calibrationStep + 1)
                   font.family: root.sans; font.pixelSize: root.fs(30) }
        }
        Item {
            property point c: canvas.calibrationTarget(Math.max(0, canvas.calibrationStep))
            x: c.x - 50; y: c.y - 50; width: 100; height: 100
            Rectangle { anchors.fill: parent; radius: 50; color: "white"; border.color: "black"; border.width: 4 }
            Rectangle { anchors.centerIn: parent; width: 100; height: 3; color: "black" }
            Rectangle { anchors.centerIn: parent; width: 3; height: 100; color: "black" }
        }
    }
}

import QtQuick
Item {
    id: rp
    property string body: root.reader.summary
    property string state2: root.reader.link ? "loading" : "summary"
    property int pageNo: 0
    Connections { target: root; function onPageTurn(d) { rp.pageNo = Math.max(0, Math.min(rp.pages - 1, rp.pageNo + d)) } }   // page turners and keyboards (Main.qml)
    readonly property int lineH: 52
    // whole lines per page, measured as on page 1 (which has the title above it) so every page has the same size
    property real top0: 0
    readonly property int pageH: Math.max(lineH, Math.floor((rp.height - rnav.height - 20 - top0) / lineH) * lineH)
    Connections { target: bodyArea; function onYChanged() { if (rp.pageNo === 0) rp.top0 = bodyArea.y } }
    readonly property int pages: Math.max(1, Math.ceil(bodyText.contentHeight / Math.max(1, pageH)))
    Component.onCompleted: {
        // "reader#demo" (README screenshots): open the top headline and summarise it with the local AI
        if (startPage === "reader#demo" && !root.reader.link && sys.headlines.length) {
            var h = sys.headlines[0]; root.reader = { title: h.title, source: h.feed, summary: h.summary || "", link: h.link || "" }
            demoSum.start()
        }
        if (root.reader.link) live.fetchArticle(root.reader.link)
    }
    Timer { id: demoSum; interval: 8000; onTriggered: rp.summarise() }
    property string aiSum: ""
    property bool aiBusy: false
    function summarise() {
        if (aiBusy) { llm.stop(); aiBusy = false; return }
        aiSum = ""; aiBusy = true
        var sample = (" " + rp.body.slice(0, 1500) + " ").toLowerCase(), nl = 0, en = 0
        ;[" de ", " het ", " een ", " van ", " en ", " niet ", " zijn "].forEach(function(w) { nl += sample.split(w).length - 1 })
        ;[" the ", " and ", " of ", " to ", " is ", " was ", " that "].forEach(function(w) { en += sample.split(w).length - 1 })
        var prompt = nl > en ? "Je vat nieuwsartikelen samen in 2 of 3 korte, eenvoudige zinnen in het Nederlands. Geen inleiding."
                             : "You summarise news articles in 2 or 3 short, plain English sentences. No preamble."
        llm.ask([{ role: "system", content: prompt },
                 { role: "user", content: root.reader.title + "\n\n" + rp.body.slice(0, 2400) }], 160, 0.3)
    }
    Connections {
        target: llm
        function onToken(t) { if (rp.aiBusy) rp.aiSum += t }
        function onFinished(t) { rp.aiBusy = false }
        function onFailed(e) { if (rp.aiBusy) { rp.aiSum = root.t("AI unavailable: %1", e); rp.aiBusy = false } }
    }
    Connections {
        target: live
        function onArticleReady(url, text, ok) {
            if (url !== root.reader.link) return
            if (ok) { rp.body = text; rp.state2 = "full"; rp.pageNo = 0 }
            else rp.state2 = "failed"
        }
    }
    Item {
        id: rh; width: parent.width; height: 120
        Button { id: rback; label: root.t("‹ Back"); width: 220; anchors.verticalCenter: parent.verticalCenter; onClicked: root.go(root.readerBack) }
        Text { anchors.left: rback.right; anchors.leftMargin: 30; anchors.verticalCenter: parent.verticalCenter
               text: root.reader.source.toUpperCase(); font.family: root.sans; font.pixelSize: root.fs(24); font.weight: Font.Bold; font.letterSpacing: 2; color: "#555" }
        Button { visible: llm.available && rp.state2 !== "loading"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 230
                 label: rp.aiBusy ? root.t("Stop") : root.t("AI summary"); onClicked: { rp.pageNo = 0; rp.summarise() } }
    }
    Text {
        id: rtitle; anchors.top: rh.bottom; anchors.topMargin: 16; width: parent.width
        visible: rp.pageNo === 0; height: visible ? implicitHeight : 0
        wrapMode: Text.WordWrap; maximumLineCount: 4; elide: Text.ElideRight
        text: root.reader.title; font.family: root.serif; font.pixelSize: root.fs(50); font.weight: Font.DemiBold
    }
    Text {
        id: rstatus; anchors.top: rtitle.bottom; anchors.topMargin: 10; width: parent.width
        visible: rp.pageNo === 0 && rp.state2 !== "full" && rp.state2 !== "summary"; height: visible ? 32 : 0
        text: rp.state2 === "loading" ? root.t("Loading the full article…") : root.t("Couldn't load the full article; showing the summary.")
        font.family: root.sans; font.pixelSize: root.fs(24); color: "#555"
    }
    Rectangle {
        id: aiBox; anchors.top: rstatus.bottom; anchors.topMargin: 16; width: parent.width
        visible: rp.pageNo === 0 && (rp.aiBusy || rp.aiSum !== ""); height: visible ? aiText.height + 40 : 0
        color: "#eef3fb"; radius: 14; border.width: 3; border.color: root.blue
        Text { id: aiText; x: 20; y: 20; width: parent.width - 40; wrapMode: Text.WordWrap; font.family: root.serif; font.pixelSize: root.fs(31)
               text: rp.aiSum || (llm.status === "loading" ? root.t("Waking up the AI…") : root.t("Reading the article…")); color: rp.aiSum ? "black" : "#555" }
        Text { anchors.right: parent.right; anchors.rightMargin: 14; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; text: root.t("AI · MAY BE WRONG")
               font.family: root.sans; font.pixelSize: root.fs(18); font.weight: Font.Bold; font.letterSpacing: 2; color: root.blue }
    }
    Item {
        id: bodyArea; clip: true
        anchors.top: aiBox.bottom; anchors.topMargin: 24; anchors.bottom: rnav.top; anchors.bottomMargin: 20
        width: parent.width
        Item {
            width: parent.width; height: rp.pageH; clip: true
            Text {
                id: bodyText; width: parent.width; y: -rp.pageNo * rp.pageH
                wrapMode: Text.WordWrap; text: rp.body
                font.family: root.serif; font.pixelSize: root.fs(31)
                lineHeightMode: Text.FixedHeight; lineHeight: rp.lineH
            }
        }
    }
    Row {
        id: rnav; anchors.bottom: parent.bottom; spacing: 22
        Button { label: root.t("‹ Prev"); width: 260; onClicked: rp.pageNo = Math.max(0, rp.pageNo - 1) }
        Text { text: (rp.pageNo + 1) + " / " + rp.pages; font.family: root.sans; font.pixelSize: root.fs(32); width: 294; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter }
        Button { label: root.t("Next ›"); width: 260; onClicked: rp.pageNo = Math.min(rp.pages - 1, rp.pageNo + 1) }
    }
}

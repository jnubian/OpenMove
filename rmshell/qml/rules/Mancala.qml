import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Mancala is a family of ancient seed-sowing games. This is the common version called Kalah (6 pits, 4 seeds each). Collect more seeds in your store than the tablet."),
        "",
        root.t("<b>Setup.</b> Each player has six pits on their side and one big store. You own the bottom row and the store on the <b>right</b>. The tablet owns the top row and the store on the <b>left</b>. Every pit starts with 4 seeds."),
        "",
        root.t("<b>Sowing.</b> On your turn, pick one of your pits that has seeds. Lift all seeds out and drop them one at a time into the following pits, going <b>anticlockwise</b>: along your row to the right, into your own store, then along the opponent's row (right to left), and so on around. You do not drop seeds into the opponent's store; skip it. With 13 or more seeds you go all the way round, and the pit you started from receives a seed like any other."),
        "",
        root.t("<b>Extra turn.</b> If your last seed lands in your own store, you move again."),
        "",
        root.t("<b>Capture.</b> If your last seed lands in an <i>empty pit on your own side</i> and the pit directly opposite (on the other row) contains seeds, you capture those seeds plus your last seed, and put them all in your store. If the opposite pit is empty, nothing is captured and the seed stays."),
        "",
        root.t("<b>End of game.</b> The game ends as soon as all six pits on one side are empty. The other player then moves all seeds left on their own side into their own store. The player with more seeds in their store wins. With 48 seeds, 24-24 is a draw."),
        "",
        root.t("<b>How to play here.</b>"),
        root.t("• On your turn, tap one of your bottom pits (blue outline, number 1 to 6 from left to right). Empty pits can't be chosen."),
        root.t("• The tablet answers after a moment. The pit where the last seed landed is shaded amber, and the line at the top tells you what happened: which pit was sown, any capture, and extra turns."),
        root.t("• The numbers in the stores show the seed totals."),
        root.t("• Tap Easy / Normal / Hard to set the opponent's strength. <b>New game</b> restarts. Wins, losses and draws are remembered."),
        root.t("• You always move first."),
        "",
        root.t("<b>Tips.</b>"),
        root.t("• Pits near your store are valuable for extra turns: the pit with N seeds that sits exactly N pits from your store gives a free move. The rightmost pit needs 1 seed, the next needs 2, and so on."),
        root.t("• Chains of extra turns are strong: play the pit nearest the store first, then the next."),
        root.t("• Keep seeds in your leftmost pits when you can: they make big captures from the opponent's side and are slower to give away."),
        root.t("• Watch the opponent's empty pits opposite your full pits: they may capture them.")
    ].join("\n")
}

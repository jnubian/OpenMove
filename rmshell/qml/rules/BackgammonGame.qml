import QtQuick
Item {
    // one key per paragraph or bullet; AppHeader shows the joined text
    property string text: [
        root.t("<b>Goal.</b> Move all 15 of your checkers around the board into your home board and bear them off (remove them) before the opponent does. You are white, the tablet is black."),
        "",
        root.t("<b>Board.</b> 24 points (triangles) in four quarters of 6, with a middle bar. You move from your starting side round to your home quarter, the bottom-right, then off. Black moves the opposite way."),
        "",
        root.t("<b>Setup.</b> Each side starts with 2 checkers on the 24-point, 5 on the 13-point, 3 on the 8-point and 5 on the 6-point (counted from the player's own point of view)."),
        "",
        root.t("<b>Turn.</b> Roll two dice. Move checkers by the number on each die, one die per move. You may move one checker both numbers or two different checkers. Doubles give four moves of that number. You must use as many dice as you can; if only one die can be played you must play the larger one. If you cannot move at all you lose the turn."),
        "",
        root.t("<b>Blocking and hitting.</b> You may land on an empty point, on one of your own, or on a point holding a single enemy checker (a blot). Landing on a blot <b>hits</b> it and it goes onto the bar. A point with two or more enemy checkers is blocked."),
        "",
        root.t("<b>The bar.</b> If you have checkers on the bar you must re-enter them first, moving in from the opponent's home board by the die value, before moving anything else."),
        "",
        root.t("<b>Bearing off.</b> Only when all 15 of your checkers are in your home board can you start bearing off. A die matching a checker's distance removes it. If there is no checker that far away, a larger die may remove the checker on the highest occupied point."),
        "",
        root.t("<b>Winning.</b> The first to bear off all 15 wins. This app counts a single point per win and has no doubling cube, gammons or backgammons."),
        "",
        root.t("<b>How to play here.</b> Tap Roll. Tap a checker you want to move (it highlights) and then tap an amber target marker. Tap the bar to select a hit checker. Tap the \"Bear off\" box when a bear-off is legal. Only legal checkers and moves can be selected, and the app forces you to use the maximum number of dice. \"Undo\" resets your move for the turn. The header and a line above the board show \"pips\" (distance remaining) and checkers off. Dice that are used turn faded. The tablet rolls and moves automatically. After a game \"New game\" starts again."),
        "",
        root.t("<b>Tips.</b> Make points (two or more checkers together) to block the opponent. Avoid leaving single checkers within reach of the opponent. Use the pip count to see who is ahead in the race.")
    ].join("\n")
}

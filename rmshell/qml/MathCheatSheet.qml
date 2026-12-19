import QtQuick
Item {
    id: mc
    property int sheetIdx: -1           // -1 = menu, else index into sheets
    readonly property var sheets: [
        { t: root.t("Algebra"), figs: [],
          rows: [
            [root.t("Quadratic formula, for ax² + bx + c = 0"), "x = (−b ± √(b² − 4ac)) / 2a"],
            [root.t("Discriminant Δ"), "Δ = b² − 4ac   (Δ > 0: two real roots · Δ = 0: one · Δ < 0: none real)"],
            [root.t("Difference of squares"), "a² − b² = (a − b)(a + b)"],
            [root.t("Perfect squares"), "(a ± b)² = a² ± 2ab + b²"],
            [root.t("Sum and difference of cubes"), "a³ ± b³ = (a ± b)(a² ∓ ab + b²)"],
            [root.t("Exponent rules"), "aᵐ · aⁿ = aᵐ⁺ⁿ    (aᵐ)ⁿ = aᵐⁿ    a⁰ = 1    a⁻ⁿ = 1 / aⁿ"],
            [root.t("Logarithm rules"), "log(xy) = log x + log y    log(x / y) = log x − log y    log(xⁿ) = n log x"],
            [root.t("Change of base"), "logₐ x = ln x / ln a"],
            [root.t("Slope of a line through two points"), "m = (y₂ − y₁) / (x₂ − x₁)     y = mx + b     y − y₁ = m(x − x₁)"],
            [root.t("Distance and midpoint"), "d = √((x₂ − x₁)² + (y₂ − y₁)²)     midpoint = ((x₁ + x₂)/2, (y₁ + y₂)/2)"]
          ] },
        { t: root.t("Geometry"), figs: ["tri", "circle", "rect"],
          rows: [
            [root.t("Triangle area"), "A = ½ · base · height"],
            [root.t("Heron's formula, for sides a, b, c"), "s = (a + b + c) / 2     A = √(s(s − a)(s − b)(s − c))"],
            [root.t("Pythagoras (right triangle, c = hypotenuse)"), "a² + b² = c²"],
            [root.t("Rectangle and square"), "A = l · w      P = 2(l + w)      square: A = s²"],
            [root.t("Parallelogram and trapezoid"), "A = base · h      trapezoid: A = ½(a + b) · h"],
            [root.t("Circle"), "A = πr²     C = 2πr = πd"],
            [root.t("Sector with angle θ in degrees"), "arc = (θ / 360) · 2πr     area = (θ / 360) · πr²"],
            [root.t("Sphere and cylinder"), "sphere: V = ⁴⁄₃πr³, A = 4πr²     cylinder: V = πr²h"],
            [root.t("Cone"), "V = ⅓ πr²h     slant height ℓ = √(r² + h²)"]
          ] },
        { t: root.t("Trigonometry"), figs: ["tri"],
          rows: [
            [root.t("SOH-CAH-TOA (right triangle, angle θ)"), "sin θ = opposite / hypotenuse    cos θ = adjacent / hypotenuse    tan θ = opposite / adjacent"],
            [root.t("Pythagorean identity"), "sin²θ + cos²θ = 1      1 + tan²θ = sec²θ      tan θ = sin θ / cos θ"],
            [root.t("Radians"), "π rad = 180°     radians = degrees × π / 180     arc length s = rθ"],
            [root.t("Law of sines"), "a / sin A = b / sin B = c / sin C"],
            [root.t("Law of cosines"), "c² = a² + b² − 2ab cos C"],
            [root.t("Angle sums"), "sin(A ± B) = sin A cos B ± cos A sin B     cos(A ± B) = cos A cos B ∓ sin A sin B"],
            [root.t("Double angle"), "sin 2θ = 2 sin θ cos θ     cos 2θ = cos²θ − sin²θ = 1 − 2 sin²θ"],
            [root.t("Periods"), "sin and cos repeat every 2π     tan repeats every π"]
          ] },
        { t: root.t("Calculus"), figs: [],
          rows: [
            [root.t("Derivative (definition)"), "f′(x) = lim (h → 0) [f(x + h) − f(x)] / h"],
            [root.t("Power rule"), "d/dx xⁿ = n xⁿ⁻¹"],
            [root.t("Sum, constant multiple"), "(f + g)′ = f′ + g′     (cf)′ = c f′"],
            [root.t("Product and quotient"), "(fg)′ = f′g + fg′     (f / g)′ = (f′g − fg′) / g²"],
            [root.t("Chain rule"), "d/dx f(g(x)) = f′(g(x)) · g′(x)"],
            [root.t("Common derivatives"), "(eˣ)′ = eˣ     (ln x)′ = 1/x     (sin x)′ = cos x     (cos x)′ = −sin x"],
            [root.t("Common integrals (+ C)"), "∫ xⁿ dx = xⁿ⁺¹ / (n + 1)  (n ≠ −1)     ∫ 1/x dx = ln|x|     ∫ eˣ dx = eˣ"],
            [root.t("Trig integrals (+ C)"), "∫ sin x dx = −cos x     ∫ cos x dx = sin x     ∫ sec²x dx = tan x"],
            [root.t("Fundamental theorem"), "∫ₐᵇ f(x) dx = F(b) − F(a), where F′ = f"],
            [root.t("Trapezoid rule, n strips of width h"), "∫ f ≈ (h/2)[f₀ + 2f₁ + … + 2fₙ₋₁ + fₙ]"]
          ] },
        { t: root.t("Statistics"), figs: [],
          rows: [
            [root.t("Mean"), "x̄ = Σx / n"],
            [root.t("Median and mode"), root.t("Median: middle value when sorted (average the two middle values if n is even). Mode: most common value.")],
            [root.t("Range"), "range = largest − smallest"],
            [root.t("Variance and standard deviation"), "population: σ² = Σ(x − x̄)² / n     sample: s² = Σ(x − x̄)² / (n − 1)     σ = √σ²"],
            [root.t("z-score"), "z = (x − μ) / σ"],
            [root.t("Normal distribution"), root.t("About 68% of values lie within 1σ, 95% within 2σ and 99.7% within 3σ of the mean.")],
            [root.t("Probability"), "P(A) = favourable / total     P(A or B) = P(A) + P(B) − P(A and B)"],
            [root.t("Conditional and independent events"), "P(A | B) = P(A and B) / P(B)     independent: P(A and B) = P(A) P(B)"],
            [root.t("Bayes' theorem"), "P(A | B) = P(B | A) P(A) / P(B)"],
            [root.t("Counting"), "Permutations nPr = n! / (n − r)!     Combinations nCr = n! / (r!(n − r)!)"]
          ] },
        { t: root.t("Unit circle"), figs: ["unit"],
          rows: [
            [root.t("Angle θ (degrees / radians)"), "0° = 0    30° = π/6    45° = π/4    60° = π/3    90° = π/2"],
            [root.t("0° and 90°"), "sin 0 = 0, cos 0 = 1, tan 0 = 0      sin 90° = 1, cos 90° = 0, tan 90° undefined"],
            ["30°", "sin 30° = 1/2     cos 30° = √3/2     tan 30° = √3/3"],
            ["45°", "sin 45° = √2/2     cos 45° = √2/2     tan 45° = 1"],
            ["60°", "sin 60° = √3/2     cos 60° = 1/2     tan 60° = √3"],
            [root.t("Other quadrants"), "Use symmetry: sin(180° − θ) = sin θ, cos(180° − θ) = −cos θ, sin(θ + 180°) = −sin θ"]
          ] }
    ]
    readonly property var cur: sheetIdx >= 0 ? sheets[sheetIdx] : null

    onSheetIdxChanged: cv.requestPaint()

    AppHeader { id: hd; title: root.t("Math"); note: mc.cur ? mc.cur.t.toUpperCase() : root.t("CHEAT SHEET") }

    // ---- sheet picker ----
    Grid {
        visible: mc.sheetIdx < 0; anchors.top: hd.bottom; anchors.topMargin: 40; anchors.horizontalCenter: parent.horizontalCenter
        columns: 2; spacing: 24
        Repeater {
            model: mc.sheets
            Btn { width: 400; height: 220; size: 40; label: modelData.t; onClicked: mc.sheetIdx = index }
        }
    }

    // ---- a sheet ----
    Item {
        visible: mc.sheetIdx >= 0; anchors.top: hd.bottom; anchors.topMargin: 12; width: 858; height: 1300

        Canvas {
            id: cv
            width: 858; height: mc.cur && mc.cur.figs.length ? 230 : 0; visible: height > 0
            onPaint: {
                var c = getContext("2d"); c.reset()
                var f = mc.cur ? mc.cur.figs : []
                c.fillStyle = "white"; c.fillRect(0, 0, width, height)
                for (var i = 0; i < f.length; i++) {
                    var slot = width / f.length
                    var ox = slot * i + (slot - 280) / 2
                    if (f[i] === "unit") drawUnit(c, ox, 10)
                    else drawFig(c, f[i], ox, 10)
                }
            }
            function drawFig(c, k, ox, oy) {
                c.strokeStyle = "black"; c.fillStyle = "black"; c.lineWidth = 3
                c.font = "26px '" + root.sans + "'"; c.textAlign = "center"
                if (k === "tri") {
                    var A = [ox + 30, oy + 170], B = [ox + 250, oy + 170], C = [ox + 30, oy + 30]
                    c.beginPath(); c.moveTo(A[0], A[1]); c.lineTo(B[0], B[1]); c.lineTo(C[0], C[1]); c.closePath(); c.stroke()
                    c.beginPath(); c.moveTo(A[0] + 16, A[1]); c.lineTo(A[0] + 16, A[1] - 16); c.lineTo(A[0], A[1] - 16); c.stroke()
                    c.fillText(root.t("adjacent"), (A[0] + B[0]) / 2, oy + 200)
                    c.textAlign = "left"; c.fillText(root.t("opp."), ox + 40, (A[1] + C[1]) / 2 + 8)
                    c.textAlign = "left"; c.fillText(root.t("hyp."), (B[0] + C[0]) / 2 + 12, (B[1] + C[1]) / 2 - 6)
                    c.textAlign = "left"; c.fillStyle = root.blue; c.fillText("θ", B[0] - 36, B[1] - 12); c.fillStyle = "black"
                } else if (k === "circle") {
                    var cx = ox + 140, cy = oy + 100, r = 82
                    c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.stroke()
                    var ang = -Math.PI / 6
                    c.beginPath(); c.moveTo(cx, cy); c.lineTo(cx + r * Math.cos(ang), cy + r * Math.sin(ang)); c.stroke()
                    c.beginPath(); c.arc(cx, cy, 4, 0, Math.PI * 2); c.fill()
                    c.fillText("r", cx + r * 0.5 * Math.cos(ang), cy + r * 0.5 * Math.sin(ang) - 8)
                    c.fillText("d = 2r", cx, oy + 205)
                } else if (k === "rect") {
                    c.strokeRect(ox + 40, oy + 50, 200, 110)
                    c.fillText("w", ox + 140, oy + 190)
                    c.fillText("l", ox + 262, oy + 110)
                    c.fillText("P = 2(l + w)", ox + 140, oy + 16 + 14)
                } else if (k === "trap") {
                    c.beginPath(); c.moveTo(ox + 80, oy + 50); c.lineTo(ox + 200, oy + 50); c.lineTo(ox + 250, oy + 170); c.lineTo(ox + 30, oy + 170); c.closePath(); c.stroke()
                    c.fillText("a", ox + 140, oy + 40); c.fillText("b", ox + 140, oy + 200)
                }
            }
            function drawUnit(c, ox, oy) {
                var cx = ox + 140, cy = oy + 110, r = 96
                c.strokeStyle = "#999"; c.lineWidth = 2
                c.beginPath(); c.moveTo(cx - r - 14, cy); c.lineTo(cx + r + 14, cy); c.moveTo(cx, cy - r - 14); c.lineTo(cx, cy + r + 14); c.stroke()
                c.strokeStyle = "black"; c.lineWidth = 3
                c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.stroke()
                var degs = [0, 30, 45, 60, 90]
                c.font = "22px '" + root.sans + "'"; c.fillStyle = root.blue
                for (var i = 0; i < degs.length; i++) {
                    var t = degs[i] * Math.PI / 180
                    var x = cx + r * Math.cos(t), y = cy - r * Math.sin(t)
                    c.beginPath(); c.arc(x, y, 6, 0, Math.PI * 2); c.fill()
                    c.textAlign = "left"; c.fillText(degs[i] + "°", x + 8, y - 8)
                }
                c.fillStyle = "black"; c.textAlign = "center"
                c.fillText("(1, 0)", cx + r + 10, cy + 26)
            }
        }

        Column {
            y: cv.height + 16; width: 858; spacing: 0
            Repeater {
                model: mc.cur ? mc.cur.rows : []
                Item {
                    width: 858; height: rowH.height + fm.height + 26
                    Caps { id: rowH; x: 29; width: 800; text: modelData[0].toUpperCase(); color: root.blue; font.pixelSize: root.fs(18); font.letterSpacing: 2; wrapMode: Text.WordWrap }
                    Text { id: fm; x: 29; y: rowH.height + 6; width: 800; wrapMode: Text.WordWrap
                           font.family: "Noto Sans"; font.pixelSize: 29; lineHeight: 1.15; text: modelData[1] }
                    Rectangle { x: 29; y: parent.height - 2; width: 800; height: 1; color: "#ddd" }
                }
            }
        }

        Row {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 40; anchors.horizontalCenter: parent.horizontalCenter; spacing: 14
            Btn { width: 250; label: root.t("‹ Prev"); dim: mc.sheetIdx === 0; onClicked: mc.sheetIdx = Math.max(0, mc.sheetIdx - 1) }
            Btn { width: 200; label: root.t("Sheets"); onClicked: mc.sheetIdx = -1 }
            Btn { width: 250; label: root.t("Next ›"); dim: mc.sheetIdx >= mc.sheets.length - 1; onClicked: mc.sheetIdx = Math.min(mc.sheets.length - 1, mc.sheetIdx + 1) }
        }
    }
}

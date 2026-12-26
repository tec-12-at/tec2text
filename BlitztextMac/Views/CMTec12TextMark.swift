import SwiftUI

// [CM-CUSTOM F7] Eigene Erweiterung, nicht Teil von Upstream (cmagnussen/blitztext-app).
// Doku: docs/custom/CUSTOM_FEATURES.md
//
// Tec12Text-Bildzeichen (App-Icon C „Sprechblase“) und die Markenzeile oben im Popover.
// scripts/cm-branding.py ersetzt beim Build `BrandRow()` („Blitztext by Blackboat“) durch
// `CMTec12TextBrandRow()`. Ohne Branding-Build (CM_BRANDING=0) bleibt diese Datei ungenutzt.
//
// Farben nach TecOneTwo CI-Kurzmanual V1.1: Türkis #2FB0B5, Petrolgrau #263E46.
// Geometrie identisch mit docs/custom/branding/tec2text-icon/AppIcon-master.svg
// (Koordinatensystem 168 × 168).

enum CMTec12TextColors {
    /// CI Türkis #2FB0B5
    static let tuerkis = Color(red: 47 / 255, green: 176 / 255, blue: 181 / 255)
    /// CI Petrolgrau #263E46
    static let petrol = Color(red: 38 / 255, green: 62 / 255, blue: 70 / 255)
}

/// App-Icon C als Vektor: türkise Fläche, Sprechblase in Petrol, weiße Pegelbalken.
/// Unter 40 pt drei kräftige Balken statt fünf, damit es scharf bleibt (wie AppIcon-32.svg).
struct CMTec12TextMark: View {
    var size: CGFloat = 26

    var body: some View {
        Canvas { context, canvasSize in
            let s = canvasSize.width / 168
            func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
                CGRect(x: x * s, y: y * s, width: w * s, height: h * s)
            }
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }

            context.fill(
                Path(roundedRect: rect(0, 0, 168, 168), cornerRadius: 38 * s, style: .continuous),
                with: .color(CMTec12TextColors.tuerkis)
            )

            var bubble = Path(roundedRect: rect(26, 40, 116, 80), cornerRadius: 16 * s, style: .circular)
            bubble.move(to: point(80, 119))
            bubble.addLine(to: point(54, 142))
            bubble.addLine(to: point(54, 119))
            bubble.closeSubpath()
            context.fill(bubble, with: .color(CMTec12TextColors.petrol))

            let compact = size < 40
            let bars: [(x: CGFloat, top: CGFloat, bottom: CGFloat)] = compact
                ? [(60, 72, 88), (84, 62, 98), (108, 72, 88)]
                : [(56, 72, 88), (70, 62, 98), (84, 68, 92), (98, 58, 102), (112, 70, 90)]
            var barPath = Path()
            for bar in bars {
                barPath.move(to: point(bar.x, bar.top))
                barPath.addLine(to: point(bar.x, bar.bottom))
            }
            context.stroke(
                barPath,
                with: .color(.white),
                style: StrokeStyle(lineWidth: (compact ? 13 : 8) * s, lineCap: .round)
            )
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Ersatz für `BrandRow` („Blitztext by Blackboat“): Bildzeichen, „Tec12Text“, „by TecOneTwo“.
struct CMTec12TextBrandRow: View {
    var body: some View {
        HStack(spacing: 9) {
            CMTec12TextMark(size: 26)
            VStack(alignment: .leading, spacing: 0) {
                Text("Tec12Text")
                    .font(.ui(15, .bold))
                Text("by TecOneTwo")
                    .font(.ui(11))
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Tec12Text by TecOneTwo")
    }
}

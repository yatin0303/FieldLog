import SwiftUI

/// A small storefront for the daily summary and the empty list.
struct Storefront: View {
    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 160, y: size.height / 110)
            let deep = Color.rgb(0x17343D)
            let glass = Color.rgb(0x88C8C0)
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color, _ radius: CGFloat = 0) {
                let rect = CGRect(x: x, y: y, width: w, height: h)
                context.fill(Path(roundedRect: rect, cornerRadius: radius), with: .color(color))
            }

            box(101, 5, 42, 42, .sand, 21)
            box(7, 93, 148, 6, deep.opacity(0.16), 3)
            box(13, 48, 25, 37, .seaGreen, 13)
            box(24, 64, 3, 31, deep, 2)
            box(126, 65, 24, 29, .seaGreen, 12)
            box(117, 77, 21, 17, .coral, 9)
            box(35, 35, 91, 59, .cream, 3)
            box(32, 91, 97, 5, deep, 2)
            box(40, 18, 81, 17, deep, 4)
            box(66, 24, 29, 4, .cream, 2)
            box(43, 54, 26, 37, deep, 2)
            box(47, 58, 18, 23, glass, 1)
            box(60, 72, 3, 3, .cream, 2)
            box(76, 54, 42, 29, deep, 2)
            box(79, 57, 36, 23, glass)
            box(95, 56, 3, 25, deep)
            box(73, 82, 48, 4, .seaGreen, 2)
            for index in 0..<8 {
                let x = 28 + CGFloat(index) * 13
                let top = 40 + CGFloat(index) * 10
                let color = index.isMultiple(of: 2) ? Color.coral : Color.cream
                let stripe = Path { p in
                    p.move(to: CGPoint(x: top, y: 31))
                    p.addLine(to: CGPoint(x: top + 10, y: 31))
                    p.addLine(to: CGPoint(x: x + 13, y: 44))
                    p.addLine(to: CGPoint(x: x, y: 44))
                    p.closeSubpath()
                }
                context.fill(stripe, with: .color(color))
                box(x, 40, 13, 10, index.isMultiple(of: 2) ? deep : .apricot, 5)
            }
        }
        .aspectRatio(160 / 110, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

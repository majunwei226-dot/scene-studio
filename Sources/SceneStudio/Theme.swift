import SwiftUI

extension Color {
    private static func gray(_ value: Int) -> NSColor {
        let v = CGFloat(value) / 255
        return NSColor(srgbRed: v, green: v, blue: v, alpha: 1)
    }

    private static func adaptive(_ light: Int, _ dark: Int, darkAlpha: CGFloat = 1) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? gray(dark).withAlphaComponent(darkAlpha) : gray(light)
        })
    }

    static let rail = adaptive(249, 24)
    static let track = adaptive(241, 45)
    static let selected = adaptive(255, 63)
    static let accentBlue = Color(red: 0.24, green: 0.78, blue: 1)
    static let page = adaptive(255, 18)
    static let panel = adaptive(255, 29)
    static let ink = adaptive(10, 250)
    static let mutedInk = adaptive(115, 163)
    static let line = adaptive(229, 255, darkAlpha: 0.10)
    static let subtle = adaptive(245, 37)
    static let action = adaptive(23, 229)
    static let onAction = adaptive(255, 0)
    static let errorInk = Color(.sRGB, red: 231/255, green: 0, blue: 11/255)
}

extension View {
    func surface(_ fill: Color = .panel, raised: Bool = false, border: Color = .line) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return background(shape.fill(fill)
            .shadow(color: .black.opacity(raised ? 0.045 : 0), radius: 3, y: 2))
            .overlay(shape.strokeBorder(border, lineWidth: 1).allowsHitTesting(false))
    }
}

struct StudioButton: ButtonStyle {
    var primary = false
    @Environment(\.isEnabled) private var enabled
    @ViewState private var hover = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(primary ? Color.onAction : .ink)
            .frame(height: 36)
            .padding(.horizontal, primary ? 16 : 0)
            .contentShape(Rectangle())
            .surface(primary ? .action : (hover ? .subtle : .panel), border: primary ? .clear : .line)
            .opacity(!enabled ? 0.55 : configuration.isPressed ? 0.7 : hover && primary ? 0.88 : 1)
            .onHover { hover = $0 }
    }
}

// Use SwiftUI's property wrapper even on SDKs that also declare a State macro.
// Standalone Command Line Tools may ship without the SwiftUIMacros plugin.
typealias ViewState<Value> = SwiftUI.State<Value>

struct SettingsGlyph: View {
    var body: some View {
        Canvas { context, _ in
            var path = Path()
            for (x, y) in [(CGFloat(7), CGFloat(6)), (CGFloat(13), CGFloat(14))] {
                let radius: CGFloat = 2.6
                path.move(to: CGPoint(x: 1.5, y: y))
                path.addLine(to: CGPoint(x: x - radius, y: y))
                path.addEllipse(in: CGRect(x: x - radius, y: y - radius,
                                           width: radius * 2, height: radius * 2))
                path.move(to: CGPoint(x: x + radius, y: y))
                path.addLine(to: CGPoint(x: 18.5, y: y))
            }
            context.stroke(path, with: .color(.ink), style: StrokeStyle(lineWidth: 1.65, lineCap: .round))
        }
        .frame(width: 20, height: 20)
    }
}

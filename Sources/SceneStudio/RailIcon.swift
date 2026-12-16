import SwiftUI

enum RailSymbol {
    case home, compass, tools, heart, folder, settings
}

struct RailIcon: View {
    let symbol: RailSymbol

    var body: some View {
        Canvas { context, _ in
            let ink = GraphicsContext.Shading.color(.ink)
            let pen = StrokeStyle(lineWidth: 1.65, lineCap: .round, lineJoin: .round)
            var p = Path()
            switch symbol {
            case .home:
                p.move(to: CGPoint(x: 2.5, y: 9))
                p.addQuadCurve(to: CGPoint(x: 3.8, y: 6.3), control: CGPoint(x: 2.5, y: 7.4))
                p.addLine(to: CGPoint(x: 8.1, y: 2.7))
                p.addQuadCurve(to: CGPoint(x: 11.9, y: 2.7), control: CGPoint(x: 10, y: 1.1))
                p.addLine(to: CGPoint(x: 16.2, y: 6.3))
                p.addQuadCurve(to: CGPoint(x: 17.5, y: 9), control: CGPoint(x: 17.5, y: 7.4))
                p.addLine(to: CGPoint(x: 17.5, y: 15.6))
                p.addQuadCurve(to: CGPoint(x: 15, y: 18), control: CGPoint(x: 17.5, y: 18))
                p.addLine(to: CGPoint(x: 5, y: 18))
                p.addQuadCurve(to: CGPoint(x: 2.5, y: 15.6), control: CGPoint(x: 2.5, y: 18))
                p.closeSubpath()
                p.move(to: CGPoint(x: 10, y: 17.8))
                p.addLine(to: CGPoint(x: 10, y: 14))
            case .compass:
                p.addEllipse(in: CGRect(x: 1.8, y: 1.8, width: 16.4, height: 16.4))
                var compass = Path()
                compass.addLines([CGPoint(x: 14.9, y: 5.1), CGPoint(x: 11.9, y: 11.9),
                                  CGPoint(x: 5.1, y: 14.9), CGPoint(x: 8.1, y: 8.1)])
                compass.closeSubpath()
                compass.addEllipse(in: CGRect(x: 9, y: 9, width: 2, height: 2))
                context.fill(compass, with: ink, style: FillStyle(eoFill: true))
            case .tools:
                for point in [CGPoint(x: 2, y: 2), CGPoint(x: 11, y: 2), CGPoint(x: 2, y: 11)] {
                    p.addEllipse(in: CGRect(origin: point, size: CGSize(width: 7, height: 7)))
                }
                p.move(to: CGPoint(x: 14.5, y: 10.6))
                p.addQuadCurve(to: CGPoint(x: 18.6, y: 14.6), control: CGPoint(x: 15.6, y: 13.5))
                p.addQuadCurve(to: CGPoint(x: 14.5, y: 18.7), control: CGPoint(x: 15.6, y: 15.7))
                p.addQuadCurve(to: CGPoint(x: 10.4, y: 14.6), control: CGPoint(x: 13.4, y: 15.7))
                p.addQuadCurve(to: CGPoint(x: 14.5, y: 10.6), control: CGPoint(x: 13.4, y: 13.5))
                context.fill(p, with: ink)
                return
            case .heart:
                p.move(to: CGPoint(x: 10, y: 17.5))
                p.addCurve(to: CGPoint(x: 2, y: 7.5), control1: CGPoint(x: 8, y: 16.5), control2: CGPoint(x: 2, y: 12))
                p.addCurve(to: CGPoint(x: 10, y: 5.1), control1: CGPoint(x: 2, y: 2.7), control2: CGPoint(x: 7.5, y: 1.5))
                p.addCurve(to: CGPoint(x: 18, y: 7.5), control1: CGPoint(x: 12.5, y: 1.5), control2: CGPoint(x: 18, y: 2.7))
                p.addCurve(to: CGPoint(x: 10, y: 17.5), control1: CGPoint(x: 18, y: 12), control2: CGPoint(x: 12, y: 16.5))
            case .folder:
                p.move(to: CGPoint(x: 2.5, y: 6))
                p.addQuadCurve(to: CGPoint(x: 5, y: 3.5), control: CGPoint(x: 2.5, y: 3.5))
                p.addLine(to: CGPoint(x: 7.2, y: 3.5))
                p.addQuadCurve(to: CGPoint(x: 8.6, y: 4.1), control: CGPoint(x: 8, y: 3.5))
                p.addLine(to: CGPoint(x: 9.4, y: 4.9))
                p.addQuadCurve(to: CGPoint(x: 10.8, y: 5.5), control: CGPoint(x: 10, y: 5.5))
                p.addLine(to: CGPoint(x: 15, y: 5.5))
                p.addQuadCurve(to: CGPoint(x: 17.5, y: 8), control: CGPoint(x: 17.5, y: 5.5))
                p.addLine(to: CGPoint(x: 17.5, y: 14.3))
                p.addQuadCurve(to: CGPoint(x: 15, y: 16.8), control: CGPoint(x: 17.5, y: 16.8))
                p.addLine(to: CGPoint(x: 5, y: 16.8))
                p.addQuadCurve(to: CGPoint(x: 2.5, y: 14.3), control: CGPoint(x: 2.5, y: 16.8))
                p.closeSubpath()
                p.move(to: CGPoint(x: 2.5, y: 9))
                p.addLine(to: CGPoint(x: 17.5, y: 9))
            case .settings:
                context.draw(Image(systemName: "gearshape"), in: CGRect(x: 1, y: 1, width: 18, height: 18))
                return
            }
            context.stroke(p, with: ink, style: pen)
        }.frame(width: 20, height: 20).accessibilityHidden(true)
    }
}

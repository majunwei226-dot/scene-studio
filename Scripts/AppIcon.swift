import AppKit

// Render the master at 1024 px with transparent macOS icon margins.
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024,
                              bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                              isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
NSColor.black.setFill()
NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
             xRadius: 184, yRadius: 184).fill()

NSColor.white.set()
func stroke(_ path: NSBezierPath) {
    path.lineWidth = 46
    path.lineJoinStyle = .round
    path.lineCapStyle = .round
    path.stroke()
}

let frame = NSBezierPath()
frame.move(to: NSPoint(x: 550, y: 697))
frame.line(to: NSPoint(x: 335, y: 697))
frame.curve(to: NSPoint(x: 255, y: 617), controlPoint1: NSPoint(x: 285, y: 697), controlPoint2: NSPoint(x: 255, y: 667))
frame.line(to: NSPoint(x: 255, y: 370))
frame.curve(to: NSPoint(x: 335, y: 290), controlPoint1: NSPoint(x: 255, y: 320), controlPoint2: NSPoint(x: 285, y: 290))
frame.line(to: NSPoint(x: 665, y: 290))
frame.curve(to: NSPoint(x: 745, y: 370), controlPoint1: NSPoint(x: 715, y: 290), controlPoint2: NSPoint(x: 745, y: 320))
frame.line(to: NSPoint(x: 745, y: 508))
stroke(frame)

let landscape = NSBezierPath()
landscape.move(to: NSPoint(x: 266, y: 386))
landscape.line(to: NSPoint(x: 384, y: 481))
landscape.line(to: NSPoint(x: 458, y: 419))
landscape.line(to: NSPoint(x: 580, y: 535))
landscape.line(to: NSPoint(x: 739, y: 382))
stroke(landscape)
NSBezierPath(ovalIn: NSRect(x: 348, y: 550, width: 78, height: 78)).fill()

let star = NSBezierPath()
star.move(to: NSPoint(x: 709, y: 810))
star.curve(to: NSPoint(x: 832, y: 687), controlPoint1: NSPoint(x: 729, y: 724), controlPoint2: NSPoint(x: 746, y: 707))
star.curve(to: NSPoint(x: 709, y: 564), controlPoint1: NSPoint(x: 746, y: 667), controlPoint2: NSPoint(x: 729, y: 650))
star.curve(to: NSPoint(x: 586, y: 687), controlPoint1: NSPoint(x: 689, y: 650), controlPoint2: NSPoint(x: 672, y: 667))
star.curve(to: NSPoint(x: 709, y: 810), controlPoint1: NSPoint(x: 672, y: 707), controlPoint2: NSPoint(x: 689, y: 724))
star.close()
star.fill()
star.lineWidth = 12
star.lineJoinStyle = .round
star.stroke()
NSGraphicsContext.current = nil
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: ".build/AppIcon.png"))

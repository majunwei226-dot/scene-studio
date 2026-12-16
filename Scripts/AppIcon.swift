import AppKit

// Render the master at 1024 px with transparent macOS icon margins.
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024,
                              bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                              isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
NSColor.black.setFill()
NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
             xRadius: 184, yRadius: 184).fill()

guard let mascot = NSImage(contentsOfFile: "Assets/Mascot.png") else {
    fatalError("无法加载蓝色毛绒标志")
}
NSGraphicsContext.current?.imageInterpolation = .high
mascot.draw(in: NSRect(x: 167, y: 167, width: 690, height: 690),
            from: .zero, operation: .sourceOver, fraction: 1)
NSGraphicsContext.current = nil
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: ".build/AppIcon.png"))

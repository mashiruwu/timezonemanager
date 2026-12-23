// Draws the app icon: the app's clock between day and night.
// Usage: swift Icon.swift <AppIcon.appiconset folder>
import AppKit

enum Style: String, CaseIterable { case light = "icon", dark = "icon-dark", tinted = "icon-tinted" }

func rgb(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func draw(_ style: Style, to folder: URL) {
    let n: CGFloat = 1024
    let g = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    g.translateBy(x: 0, y: n); g.scaleBy(x: 1, y: -1) // y grows downwards

    // Tinted icons are greyscale: the system adds the colour.
    let tinted = style == .tinted
    let day = rgb(tinted ? 0x1C1C1C : style == .dark ? 0x1B3A8C : 0x2F6BF0)
    let night = rgb(tinted ? 0x000000 : style == .dark ? 0x12142E : 0x2C3263)
    let bell = rgb(tinted ? 0xB8B8B8 : 0xFFC53D)
    let ring = rgb(tinted ? 0xE8E8E8 : 0xFFFFFF)
    let face = rgb(tinted ? 0xFFFFFF : 0xF4F1FF)
    let ink = rgb(tinted ? 0x101010 : 0x2C3263)
    let cheek = rgb(tinted ? 0xD0D0D0 : 0xFFC9AE)

    func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: CGColor) {
        g.setFillColor(color); g.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }

    // Day on the left, night on the right
    g.setFillColor(day); g.fill(CGRect(x: 0, y: 0, width: n, height: n))
    g.setFillColor(night)
    g.addLines(between: [CGPoint(x: 640, y: 0), CGPoint(x: n, y: 0), CGPoint(x: n, y: n), CGPoint(x: 384, y: n)]); g.fillPath()

    let c = CGPoint(x: 512, y: 560), r: CGFloat = 318
    g.setLineCap(.round)

    // Feet
    g.setStrokeColor(ring); g.setLineWidth(64)
    for d: CGFloat in [-1, 1] {
        g.move(to: CGPoint(x: c.x + d * 190, y: c.y + 240)); g.addLine(to: CGPoint(x: c.x + d * 246, y: c.y + 330)); g.strokePath()
    }
    // Bells and knob
    for d: CGFloat in [-1, 1] {
        g.saveGState()
        g.translateBy(x: c.x + d * 212, y: c.y - 298); g.rotate(by: d * 0.6)
        g.setFillColor(bell); g.fillEllipse(in: CGRect(x: -128, y: -88, width: 256, height: 176))
        g.restoreGState()
    }
    g.setFillColor(ring)
    g.addPath(CGPath(roundedRect: CGRect(x: c.x - 28, y: c.y - 400, width: 56, height: 110), cornerWidth: 24, cornerHeight: 24, transform: nil)); g.fillPath()

    // Body: white ring, coloured gap, face
    circle(c.x, c.y, r, ring)
    circle(c.x, c.y, r - 48, tinted ? rgb(0x707070) : rgb(0x2F6BF0))
    circle(c.x, c.y, r - 78, face)

    // Face
    for d: CGFloat in [-1, 1] {
        g.setFillColor(cheek); g.fillEllipse(in: CGRect(x: c.x + d * 152 - 32, y: c.y + 14, width: 64, height: 38))
        g.setFillColor(ink); g.fillEllipse(in: CGRect(x: c.x + d * 88 - 27, y: c.y - 74, width: 54, height: 78))
    }
    g.setStrokeColor(ink); g.setLineWidth(32)
    g.move(to: CGPoint(x: c.x - 72, y: c.y + 66))
    g.addQuadCurve(to: CGPoint(x: c.x + 72, y: c.y + 66), control: CGPoint(x: c.x, y: c.y + 152)); g.strokePath()

    let png = NSBitmapImageRep(cgImage: g.makeImage()!).representation(using: .png, properties: [:])!
    try! png.write(to: folder.appendingPathComponent(style.rawValue + ".png"))
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for style in Style.allCases { draw(style, to: folder) }

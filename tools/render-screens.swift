// Renders the README images in docs/screens/ from the app's own drawing code.
// Usage: ./tools/render-screens.sh

import Cocoa

func savePNG(width: Int, height: Int, to path: String, draw: () -> Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

func drawCupAt(_ rect: NSRect, heat: CGFloat, on: Bool) {
    NSGraphicsContext.saveGraphicsState()
    let t = NSAffineTransform()
    t.translateX(by: rect.minX, yBy: rect.minY)
    t.scale(by: rect.width / 1024)
    t.concat()
    drawCup(heat: heat, on: on)
    NSGraphicsContext.restoreGraphicsState()
}

func text(_ s: String, at p: NSPoint, size: CGFloat, color: NSColor = .black, weight: NSFont.Weight = .regular) {
    (s as NSString).draw(at: p, withAttributes: [.font: NSFont.systemFont(ofSize: size, weight: weight),
                                                 .foregroundColor: color])
}

@main
struct RenderScreens {
    static func main() {
        let dir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "docs/screens"
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)

        // 1 + 2: cup ON (hot) and OFF (cold)
        savePNG(width: 512, height: 512, to: "\(dir)/cup-on.png") {
            drawCupAt(NSRect(x: 0, y: 0, width: 512, height: 512), heat: 1, on: true)
        }
        savePNG(width: 512, height: 512, to: "\(dir)/cup-off.png") {
            drawCupAt(NSRect(x: 0, y: 0, width: 512, height: 512), heat: 0, on: false)
        }

        // 3: Dock badge — icon on a Dock-like shelf, with a timer running (lid partly faded)
        savePNG(width: 640, height: 280, to: "\(dir)/dock-badge.png") {
            NSColor(white: 0.93, alpha: 1).setFill()
            NSBezierPath(roundedRect: NSRect(x: 20, y: 20, width: 600, height: 240), xRadius: 40, yRadius: 40).fill()
            drawCupAt(NSRect(x: 70, y: 40, width: 200, height: 200), heat: 1, on: true)
            drawCupAt(NSRect(x: 370, y: 40, width: 200, height: 200), heat: 0.55, on: true)
            for (x, label) in [(230.0, "ON"), (520.0, "1:23")] {
                let w: CGFloat = label.count > 2 ? 78 : 60
                let r = NSRect(x: x, y: 196, width: w, height: 48)
                NSColor(srgbRed: 1, green: 0.23, blue: 0.19, alpha: 1).setFill()
                NSBezierPath(roundedRect: r, xRadius: 24, yRadius: 24).fill()
                let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 26, weight: .semibold),
                                                            .foregroundColor: NSColor.white]
                let sz = (label as NSString).size(withAttributes: attrs)
                (label as NSString).draw(at: NSPoint(x: r.midX - sz.width / 2, y: r.midY - sz.height / 2), withAttributes: attrs)
            }
        }

        // 4: the menu (as shown from the Dock, menu bar or app menu)
        let rows: [String?] = [
            "#ON — Mac + display awake, 1:23 left", nil,
            "Turn Off", "Stay Awake For  ›", nil,
            "✓Keep Display Awake", "✓Show ON Badge in Dock", "✓Show in Menu Bar",
            "✓Turn On When App Opens", " Open at Login", nil, "Quit CoffeeCup",
        ]
        let rowH: CGFloat = 44, sepH: CGFloat = 20
        let menuH = rows.reduce(CGFloat(24)) { $0 + ($1 == nil ? sepH : rowH) }
        let W = 720, H = Int(menuH) + 110
        savePNG(width: W, height: H, to: "\(dir)/menu.png") {
            // menu bar strip with the small cup + countdown
            NSColor(white: 0.96, alpha: 1).setFill()
            NSRect(x: 0, y: CGFloat(H) - 60, width: CGFloat(W), height: 60).fill()
            let bar = menuBarImage(heat: 0.55)
            bar.draw(in: NSRect(x: 40, y: CGFloat(H) - 50, width: 40, height: 40))
            text("1:23", at: NSPoint(x: 88, y: CGFloat(H) - 46), size: 26)

            // menu panel
            let panel = NSRect(x: 24, y: CGFloat(H) - 80 - menuH, width: 620, height: menuH)
            let shadow = NSShadow()
            shadow.shadowBlurRadius = 24
            shadow.shadowOffset = NSSize(width: 0, height: -6)
            shadow.shadowColor = NSColor(white: 0, alpha: 0.25)
            NSGraphicsContext.saveGraphicsState()
            shadow.set()
            NSColor(white: 0.985, alpha: 1).setFill()
            NSBezierPath(roundedRect: panel, xRadius: 18, yRadius: 18).fill()
            NSGraphicsContext.restoreGraphicsState()

            var y = panel.maxY - 12
            for row in rows {
                guard var s = row else {
                    y -= sepH
                    NSColor(white: 0.85, alpha: 1).setFill()
                    NSRect(x: panel.minX + 24, y: y + sepH / 2, width: panel.width - 48, height: 2).fill()
                    continue
                }
                y -= rowH
                var color = NSColor.black
                if s.hasPrefix("#") { s.removeFirst(); color = .gray }
                if s.hasPrefix("✓") { s.removeFirst(); text("✓", at: NSPoint(x: panel.minX + 22, y: y + 8), size: 24) }
                if s.hasPrefix(" ") { s.removeFirst() }
                text(s, at: NSPoint(x: panel.minX + 56, y: y + 8), size: 24, color: color)
            }
        }
        print("Wrote screenshots to \(dir)")
    }
}

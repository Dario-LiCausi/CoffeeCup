import Cocoa

// MARK: - Colours

let hotTop    = NSColor(srgbRed: 1.00, green: 0.55, blue: 0.25, alpha: 1)
let hotBottom = NSColor(srgbRed: 0.85, green: 0.18, blue: 0.10, alpha: 1)
let coldTop    = NSColor(srgbRed: 0.55, green: 0.85, blue: 1.00, alpha: 1)
let coldBottom = NSColor(srgbRed: 0.10, green: 0.45, blue: 0.90, alpha: 1)

// MARK: - Icon drawing (1024x1024 design space, origin bottom-left)

/// heat: 1 = fully hot (ON), 0 = cold (OFF). In between = timer running out (fades hot -> cold).
/// on:   draws steam when true, snowflakes when false.
/// small: simplified drawing for the menu bar (no decorations / bean).
func drawCup(heat: CGFloat, on: Bool, small: Bool = false) {
    let h = max(0, min(1, heat))
    let lidTop = coldTop.blended(withFraction: h, of: hotTop)!
    let lidBottom = coldBottom.blended(withFraction: h, of: hotBottom)!

    if !small {
        NSColor(white: 0, alpha: 0.18).setFill()
        NSBezierPath(ovalIn: NSRect(x: 290, y: 78, width: 444, height: 44)).fill()
    }

    // Cup body (tapered)
    func leftX(_ y: CGFloat) -> CGFloat { 302 - (y - 100) / 520 * 80 }
    let body = NSBezierPath()
    body.move(to: NSPoint(x: leftX(100), y: 100))
    body.line(to: NSPoint(x: 1024 - leftX(100), y: 100))
    body.line(to: NSPoint(x: 1024 - leftX(620), y: 620))
    body.line(to: NSPoint(x: leftX(620), y: 620))
    body.close()
    NSGradient(starting: NSColor(white: 0.90, alpha: 1), ending: NSColor(white: 1.0, alpha: 1))!
        .draw(in: body, angle: 0)
    if small {   // outline so the white cup is visible on a light menu bar
        NSColor(white: 0.35, alpha: 1).setStroke()
        body.lineWidth = 36
        body.stroke()
    }

    // Cardboard sleeve
    let s0: CGFloat = 230, s1: CGFloat = 470
    let sleeve = NSBezierPath()
    sleeve.move(to: NSPoint(x: leftX(s0) - 6, y: s0))
    sleeve.line(to: NSPoint(x: 1024 - leftX(s0) + 6, y: s0))
    sleeve.line(to: NSPoint(x: 1024 - leftX(s1) + 6, y: s1))
    sleeve.line(to: NSPoint(x: leftX(s1) - 6, y: s1))
    sleeve.close()
    NSGradient(starting: NSColor(srgbRed: 0.62, green: 0.42, blue: 0.25, alpha: 1),
               ending: NSColor(srgbRed: 0.78, green: 0.56, blue: 0.35, alpha: 1))!
        .draw(in: sleeve, angle: 0)

    if !small {
        // Coffee bean logo
        NSColor(srgbRed: 0.36, green: 0.22, blue: 0.12, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 462, y: 300, width: 100, height: 130)).fill()
        let seam = NSBezierPath()
        seam.move(to: NSPoint(x: 512, y: 310))
        seam.curve(to: NSPoint(x: 512, y: 420), controlPoint1: NSPoint(x: 540, y: 345), controlPoint2: NSPoint(x: 484, y: 385))
        seam.lineWidth = 10
        seam.lineCapStyle = .round
        NSColor(srgbRed: 0.78, green: 0.56, blue: 0.35, alpha: 1).setStroke()
        seam.stroke()
    }

    // Lid dome
    let dome = NSBezierPath()
    dome.move(to: NSPoint(x: 232, y: 660))
    dome.line(to: NSPoint(x: 792, y: 660))
    dome.curve(to: NSPoint(x: 735, y: 752), controlPoint1: NSPoint(x: 775, y: 720), controlPoint2: NSPoint(x: 770, y: 752))
    dome.line(to: NSPoint(x: 289, y: 752))
    dome.curve(to: NSPoint(x: 232, y: 660), controlPoint1: NSPoint(x: 254, y: 752), controlPoint2: NSPoint(x: 249, y: 720))
    dome.close()
    NSGradient(starting: lidBottom, ending: lidTop)!.draw(in: dome, angle: 90)

    if !small {
        NSColor(white: 0, alpha: 0.35).setFill()
        NSBezierPath(roundedRect: NSRect(x: 600, y: 715, width: 80, height: 18), xRadius: 9, yRadius: 9).fill()
    }

    // Lid rim
    let rim = NSBezierPath(roundedRect: NSRect(x: 196, y: 600, width: 632, height: 74), xRadius: 30, yRadius: 30)
    NSGradient(starting: lidBottom, ending: lidTop.blended(withFraction: 0.3, of: lidBottom)!)!
        .draw(in: rim, angle: 90)

    if small { return }

    // Steam when ON (hot), snowflakes when OFF (cold)
    if on {
        NSColor(white: 0.6, alpha: 0.75).setStroke()
        for x in [400.0, 512.0, 624.0] {
            let p = NSBezierPath()
            p.move(to: NSPoint(x: x, y: 790))
            p.curve(to: NSPoint(x: x, y: 930), controlPoint1: NSPoint(x: x + 45, y: 835), controlPoint2: NSPoint(x: x - 45, y: 885))
            p.lineWidth = 18
            p.lineCapStyle = .round
            p.stroke()
        }
    } else {
        coldTop.setStroke()
        for (cx, cy, r) in [(400.0, 850.0, 42.0), (540.0, 900.0, 56.0), (660.0, 830.0, 34.0)] {
            let p = NSBezierPath()
            for i in 0..<3 {
                let a = Double(i) * .pi / 3
                p.move(to: NSPoint(x: cx - r * cos(a), y: cy - r * sin(a)))
                p.line(to: NSPoint(x: cx + r * cos(a), y: cy + r * sin(a)))
            }
            p.lineWidth = 14
            p.lineCapStyle = .round
            p.stroke()
        }
    }
}

func cupImage(heat: CGFloat, on: Bool, size: CGFloat = 512) -> NSImage {
    NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
        let t = NSAffineTransform()
        t.scale(by: rect.width / 1024)
        t.concat()
        drawCup(heat: heat, on: on)
        return true
    }
}

/// Small cup for the menu bar, cropped to the cup itself.
func menuBarImage(heat: CGFloat) -> NSImage {
    NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
        let t = NSAffineTransform()
        t.scale(by: rect.width / 720)
        t.translateX(by: -152, yBy: -64)
        t.concat()
        drawCup(heat: heat, on: false, small: true)
        return true
    }
}

func renderPNG(pixels: Int, to path: String) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let t = NSAffineTransform()
    t.scale(by: CGFloat(pixels) / 1024)
    t.concat()
    drawCup(heat: 0, on: false)   // static Finder icon = cold (OFF)
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}


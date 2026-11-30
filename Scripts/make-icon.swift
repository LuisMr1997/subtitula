// Renders the Subtitula app icon (1024x1024) to the path given as argument.
// Run: swift Support/make-icon.swift <out.png>
import AppKit

let size: CGFloat = 1024
let out = CommandLine.arguments.dropFirst().first ?? "icon.png"
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext

// macOS icon grid: 824 pt squircle centered, with drop shadow.
let body = NSRect(x: 100, y: 100, width: 824, height: 824)
let squircle = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: NSColor.black.withAlphaComponent(0.35).cgColor)
NSColor.black.setFill()
squircle.fill()
ctx.restoreGState()

// Background gradient: deep indigo -> teal.
ctx.saveGState()
squircle.addClip()
NSGradient(colors: [
    NSColor(srgbRed: 0.20, green: 0.16, blue: 0.62, alpha: 1),
    NSColor(srgbRed: 0.31, green: 0.27, blue: 0.90, alpha: 1),
    NSColor(srgbRed: 0.02, green: 0.71, blue: 0.83, alpha: 1),
])!.draw(in: body, angle: -55)
// Soft top highlight.
NSGradient(colors: [NSColor.white.withAlphaComponent(0.18), NSColor.white.withAlphaComponent(0)])!
    .draw(in: NSRect(x: body.minX, y: body.midY, width: body.width, height: body.height / 2), angle: -90)
ctx.restoreGState()

// Speech bubble (white) with a tail at the bottom-left.
let bubbleRect = NSRect(x: 215, y: 395, width: 594, height: 370)
let bubble = NSBezierPath(roundedRect: bubbleRect, xRadius: 92, yRadius: 92)
let tail = NSBezierPath()
tail.move(to: NSPoint(x: 310, y: 460))
tail.line(to: NSPoint(x: 285, y: 300))
tail.line(to: NSPoint(x: 470, y: 460))
tail.close()
bubble.append(tail)
bubble.windingRule = .nonZero
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: NSColor.black.withAlphaComponent(0.25).cgColor)
NSColor.white.setFill()
bubble.fill()
ctx.restoreGState()

// Two caption lines inside the bubble: original (faint) and translation (strong).
func pill(_ rect: NSRect, _ color: NSColor) {
    color.setFill()
    NSBezierPath(roundedRect: rect, xRadius: rect.height / 2, yRadius: rect.height / 2).fill()
}
pill(NSRect(x: 300, y: 625, width: 300, height: 52), NSColor(srgbRed: 0.31, green: 0.27, blue: 0.90, alpha: 0.28))
pill(NSRect(x: 300, y: 505, width: 424, height: 62), NSColor(srgbRed: 0.27, green: 0.22, blue: 0.85, alpha: 1))

// Translation badge: orange circle with arrows, bottom-right.
let badge = NSRect(x: 600, y: 190, width: 250, height: 250)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 20, color: NSColor.black.withAlphaComponent(0.3).cgColor)
NSGradient(colors: [
    NSColor(srgbRed: 1.00, green: 0.62, blue: 0.20, alpha: 1),
    NSColor(srgbRed: 0.98, green: 0.40, blue: 0.18, alpha: 1),
])!.draw(in: NSBezierPath(ovalIn: badge), angle: -90)
ctx.restoreGState()
NSColor.white.setStroke()
let ring = NSBezierPath(ovalIn: badge.insetBy(dx: 6, dy: 6))
ring.lineWidth = 12
ring.stroke()
if let symbol = NSImage(systemSymbolName: "arrow.left.arrow.right", accessibilityDescription: nil)?
    .withSymbolConfiguration(.init(pointSize: 120, weight: .bold))
{
    let tinted = NSImage(size: symbol.size, flipped: false) { rect in
        symbol.draw(in: rect)
        NSColor.white.set()
        rect.fill(using: .sourceAtop)
        return true
    }
    let s = tinted.size
    tinted.draw(in: NSRect(x: badge.midX - s.width / 2, y: badge.midY - s.height / 2, width: s.width, height: s.height))
}

image.unlockFocus()
let rep = NSBitmapImageRep(data: image.tiffRepresentation!)!
let png = rep.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")

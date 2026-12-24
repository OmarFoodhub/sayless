#!/usr/bin/env swift
// Draw this copy's app icon and write it as .icns.
//
//   swift fork/make_icon.swift out.icns "OF"
//
// Pure AppKit: no asset files in the repo, so the fork stays text only and a
// rebuild always produces the same icon on any Mac.
import AppKit
import Foundation

let args = CommandLine.arguments
let outPath = args.count > 1 ? args[1] : "AppIcon.icns"
let monogram = args.count > 2 ? args[2] : "F"

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1.0) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha)
}

func draw(size px: Int) -> NSBitmapImageRep {
    let s = CGFloat(px)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                               isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: s, height: s)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    // Big Sur style: the art sits inside a rounded square with a margin.
    let inset = s * 0.098
    let box = NSRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
    let radius = box.width * 0.225
    let squircle = NSBezierPath(roundedRect: box, xRadius: radius, yRadius: radius)

    squircle.addClip()
    NSGradient(colors: [rgb(0x232C4C), rgb(0x141A2E), rgb(0x0B0F1C)])!
        .draw(in: box, angle: -90)

    // A soft glow behind the monogram.
    NSGradient(colors: [rgb(0x5C7CFF, 0.30), rgb(0x5C7CFF, 0.0)])!
        .draw(in: NSBezierPath(ovalIn: box.insetBy(dx: box.width * 0.08,
                                                   dy: box.height * 0.08)), relativeCenterPosition: .zero)

    // The monogram, centred, tight tracking.
    let font = NSFont.systemFont(ofSize: s * 0.40, weight: .bold)
    let text = NSAttributedString(string: monogram, attributes: [
        .font: font,
        .foregroundColor: rgb(0xF3F6FF),
        .kern: -s * 0.012,
    ])
    let ts = text.size()
    text.draw(at: NSPoint(x: (s - ts.width) / 2, y: (s - ts.height) / 2 + s * 0.012))

    // A hairline rim so the shape reads at 16px.
    let rim = NSBezierPath(roundedRect: box.insetBy(dx: s * 0.0015, dy: s * 0.0015),
                           xRadius: radius, yRadius: radius)
    rim.lineWidth = max(0.75, s * 0.004)
    rgb(0xFFFFFF, 0.22).setStroke()
    rim.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let fm = FileManager.default
let iconset = URL(fileURLWithPath: NSTemporaryDirectory())
    .appendingPathComponent("brand-\(ProcessInfo.processInfo.processIdentifier).iconset")
try? fm.removeItem(at: iconset)
try fm.createDirectory(at: iconset, withIntermediateDirectories: true)

let specs: [(String, Int)] = [16, 32, 128, 256, 512].flatMap { pt in
    [1, 2].map { scale in ("icon_\(pt)x\(pt)\(scale == 2 ? "@2x" : "").png", pt * scale) }
}
for (name, px) in specs {
    let png = draw(size: px).representation(using: .png, properties: [:])!
    try png.write(to: iconset.appendingPathComponent(name))
}

let out = URL(fileURLWithPath: outPath)
try fm.createDirectory(at: out.deletingLastPathComponent(), withIntermediateDirectories: true)
let p = Process()
p.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
p.arguments = ["-c", "icns", iconset.path, "-o", out.path]
try p.run()
p.waitUntilExit()
try? fm.removeItem(at: iconset)
guard p.terminationStatus == 0 else {
    fputs("iconutil failed (\(p.terminationStatus))\n", stderr)
    exit(1)
}
print("wrote \(out.path)")

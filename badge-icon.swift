// Icon of an extra window: Claude's icon with the window number in a badge, so "Claude 2" and
// "Claude 3" can be told apart in the Dock.
// Usage: badge-icon <source.icns> <out.icns> <number>

import AppKit

let args = CommandLine.arguments
guard args.count == 4, let source = NSImage(contentsOfFile: args[1]) else {
    FileHandle.standardError.write("usage: badge-icon <source.icns> <out.icns> <number>\n".data(using: .utf8)!)
    exit(1)
}
let fm = FileManager.default
let iconset = fm.temporaryDirectory.appendingPathComponent("badge-icon-\(getpid()).iconset")
try? fm.removeItem(at: iconset)
try fm.createDirectory(at: iconset, withIntermediateDirectories: true)

for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = size * scale
        let s = CGFloat(px)
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        source.draw(in: NSRect(x: 0, y: 0, width: s, height: s))

        // the badge in the lower right corner, inside the icon's outline (the icon takes about
        // 10%…90% of the canvas, its corner is rounded around 72%, 28%): an icon whose outline
        // differs from the standard one macOS puts on a grey plate
        let d = s * 0.32
        let badge = NSRect(x: s * 0.72 - d / 2, y: s * 0.28 - d / 2, width: d, height: d)
        NSColor.white.setFill()
        NSBezierPath(ovalIn: badge).fill()
        NSColor(srgbRed: 0.13, green: 0.12, blue: 0.11, alpha: 1).setFill()
        NSBezierPath(ovalIn: badge.insetBy(dx: d * 0.07, dy: d * 0.07)).fill()

        let font = NSFont.systemFont(ofSize: d * 0.6, weight: .bold)
        let text = NSAttributedString(string: args[3], attributes: [.font: font, .foregroundColor: NSColor.white])
        // centre the digit by its cap height: draw(at:) takes the bottom of the line, below the baseline
        let origin = NSPoint(x: badge.midX - text.size().width / 2,
                             y: badge.midY - font.capHeight / 2 + font.descender)
        text.draw(at: origin)
        NSGraphicsContext.restoreGraphicsState()

        let name = scale == 1 ? "icon_\(size)x\(size).png" : "icon_\(size)x\(size)@2x.png"
        try rep.representation(using: .png, properties: [:])!.write(to: iconset.appendingPathComponent(name))
    }
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", args[2]]
try iconutil.run()
iconutil.waitUntilExit()
try? fm.removeItem(at: iconset)
exit(iconutil.terminationStatus)

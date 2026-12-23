// Joins images into one contact sheet: swift tool/Sheet.swift out.png columns a.png b.png ...
import AppKit
let a = CommandLine.arguments, cols = Int(a[2])!, imgs = a[3...].map { NSImageRep(contentsOfFile: $0)! }
let w = 800, h = w * imgs[0].pixelsHigh / imgs[0].pixelsWide, rows = (imgs.count + cols - 1) / cols
let out = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w * cols, pixelsHigh: h * rows, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: out)
for (i, m) in imgs.enumerated() { m.draw(in: NSRect(x: i % cols * w, y: (rows - 1 - i / cols) * h, width: w, height: h)) }
try! out.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[1]))

// Dev tool (not part of the app target). Renders the 1024×1024 app icon with
// Core Graphics so the asset is reproducible from source. Run:
//   swift tools/IconGenerator.swift PackingBuddy/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import Foundation

let size = 1024
let outPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "icon-1024.png"

let colorSpace = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
    space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { fatalError("context") }

func color(_ r: Double, _ g: Double, _ b: Double) -> CGColor {
    CGColor(colorSpace: colorSpace, components: [r, g, b, 1])!
}

let w = CGFloat(size), h = CGFloat(size)

// Full-bleed background gradient (the system masks the corners). Indigo → violet.
let gradient = CGGradient(
    colorsSpace: colorSpace,
    colors: [color(0.31, 0.27, 0.90), color(0.55, 0.36, 0.96)] as CFArray,
    locations: [0, 1]
)!
ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: h), end: CGPoint(x: w, y: 0), options: [])

// Rounded-rect helper.
func roundedRect(_ rect: CGRect, radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

let cream = color(0.97, 0.98, 0.99)
let strokeC = color(0.20, 0.18, 0.45)

// Suitcase body (CG origin is bottom-left, so larger y is nearer the top).
let body = CGRect(x: w * 0.22, y: h * 0.28, width: w * 0.56, height: h * 0.40)

// Handle: a stroked arch sitting above the case body; its base tucks behind the
// body, which is filled afterwards.
ctx.setStrokeColor(cream)
ctx.setLineWidth(46)
ctx.setLineCap(.round)
let handle = CGRect(x: w * 0.38, y: h * 0.64, width: w * 0.24, height: h * 0.16)
ctx.addPath(roundedRect(handle, radius: 70))
ctx.strokePath()

// Fill the body over the handle's base.
ctx.addPath(roundedRect(body, radius: 64))
ctx.setFillColor(cream)
ctx.fillPath()

// Body outline + center seam.
ctx.setStrokeColor(strokeC)
ctx.setLineWidth(20)
ctx.addPath(roundedRect(body, radius: 64))
ctx.strokePath()

ctx.setLineWidth(18)
ctx.move(to: CGPoint(x: body.midX, y: body.minY + 28))
ctx.addLine(to: CGPoint(x: body.midX, y: body.maxY - 28))
ctx.strokePath()

// Two clasps flanking the seam.
ctx.setFillColor(strokeC)
for dx in [-1.0, 1.0] {
    let clasp = CGRect(x: body.midX + CGFloat(dx) * 150 - 34, y: body.midY - 26, width: 68, height: 52)
    ctx.addPath(roundedRect(clasp, radius: 14))
}
ctx.fillPath()

guard let image = ctx.makeImage() else { fatalError("image") }
let url = URL(fileURLWithPath: outPath)
try? FileManager.default.createDirectory(
    at: url.deletingLastPathComponent(), withIntermediateDirectories: true
)
guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fatalError("destination")
}
CGImageDestinationAddImage(dest, image, nil)
if CGImageDestinationFinalize(dest) {
    print("Wrote \(outPath)")
} else {
    fatalError("finalize")
}

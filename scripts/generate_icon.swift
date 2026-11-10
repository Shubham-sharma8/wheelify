import AppKit
import CoreGraphics
import Foundation

func drawWheelifyIcon(size: Int) -> NSImage {
    let dim = CGFloat(size)
    let image = NSImage(size: NSSize(width: dim, height: dim))
    image.lockFocus()
    guard let ctx = NSGraphicsContext.current?.cgContext else {
        image.unlockFocus()
        return image
    }

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    let center = CGPoint(x: dim / 2.0, y: dim / 2.0)
    let margin = dim * 0.08
    let rect = CGRect(x: margin, y: margin, width: dim - margin * 2, height: dim - margin * 2)
    let cornerRadius = rect.width * 0.225

    // 1. Minimalist Helium-Style White Squircle Base
    let squirclePath = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    ctx.saveGState()
    ctx.addPath(squirclePath)
    ctx.clip()

    let cs = CGColorSpaceCreateDeviceRGB()
    let bgColors = [
        CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
        CGColor(red: 0.969, green: 0.969, blue: 0.961, alpha: 1.0)
    ] as CFArray
    if let bgGrad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            bgGrad,
            start: CGPoint(x: rect.minX, y: rect.maxY),
            end: CGPoint(x: rect.minX, y: rect.minY),
            options: []
        )
    }
    ctx.restoreGState()

    // Subtle crisp 1px squircle border
    ctx.saveGState()
    ctx.addPath(squirclePath)
    ctx.setStrokeColor(CGColor(red: 0.07, green: 0.07, blue: 0.08, alpha: 0.12))
    ctx.setLineWidth(max(1.5, dim * 0.01))
    ctx.strokePath()
    ctx.restoreGState()

    // 2. 8 Segmented Minimalist Black Wheel Sectors (Helium Monochrome Aesthetic)
    let innerRadius = dim * 0.148
    let outerRadius = dim * 0.322
    let sliceCount = 8
    let gapAngle = 0.068

    for i in 0..<sliceCount {
        let startA = Double(i) * (2.0 * .pi / Double(sliceCount)) + gapAngle
        let endA = Double(i + 1) * (2.0 * .pi / Double(sliceCount)) - gapAngle
        let isActiveSlice = (i == 1)

        let rIn = isActiveSlice ? innerRadius + dim * 0.016 : innerRadius
        let rOut = isActiveSlice ? outerRadius + dim * 0.028 : outerRadius

        let path = CGMutablePath()
        path.addArc(center: center, radius: rIn, startAngle: startA, endAngle: endA, clockwise: false)
        path.addArc(center: center, radius: rOut, startAngle: endA, endAngle: startA, clockwise: true)
        path.closeSubpath()

        ctx.saveGState()
        ctx.addPath(path)
        if isActiveSlice {
            ctx.setFillColor(CGColor(red: 0.06, green: 0.06, blue: 0.07, alpha: 1.0))
        } else {
            ctx.setFillColor(CGColor(red: 0.08, green: 0.08, blue: 0.09, alpha: 0.88))
        }
        ctx.fillPath()
        ctx.restoreGState()
    }

    // 3. Minimalist Center Hub Dot
    let hubRadius = dim * 0.068
    let hubRect = CGRect(x: center.x - hubRadius, y: center.y - hubRadius, width: hubRadius * 2, height: hubRadius * 2)
    ctx.saveGState()
    ctx.setFillColor(CGColor(red: 0.06, green: 0.06, blue: 0.07, alpha: 1.0))
    ctx.fillEllipse(in: hubRect)
    ctx.restoreGState()

    image.unlockFocus()
    return image
}

func savePNG(_ image: NSImage, to url: URL, pixelSize: Int) throws {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { return }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: pixelSize, height: pixelSize))
    NSGraphicsContext.restoreGraphicsState()

    if let data = rep.representation(using: .png, properties: [:]) {
        try data.write(to: url)
    }
}

let fm = FileManager.default
let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL
let rootURL = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let resourcesURL = rootURL.appendingPathComponent("Resources", isDirectory: true)
let xcassetsURL = resourcesURL.appendingPathComponent("Assets.xcassets", isDirectory: true)
let appiconsetURL = xcassetsURL.appendingPathComponent("AppIcon.appiconset", isDirectory: true)
let accentURL = xcassetsURL.appendingPathComponent("AccentColor.colorset", isDirectory: true)

try fm.createDirectory(at: appiconsetURL, withIntermediateDirectories: true)
try fm.createDirectory(at: accentURL, withIntermediateDirectories: true)

let sizes: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (name, px) in sizes {
    let img = drawWheelifyIcon(size: px)
    try savePNG(img, to: appiconsetURL.appendingPathComponent(name), pixelSize: px)
}

let rootContentsJSON = """
{
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
"""
try rootContentsJSON.write(to: xcassetsURL.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)

let accentContentsJSON = """
{
  "colors" : [
    {
      "color" : {
        "color-space" : "srgb",
        "components" : {
          "alpha" : "1.000",
          "blue" : "1.000",
          "green" : "0.855",
          "red" : "0.000"
        }
      },
      "idiom" : "universal"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
"""
try accentContentsJSON.write(to: accentURL.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)

let appIconContentsJSON = """
{
  "images" : [
    { "filename" : "icon_16x16.png", "idiom" : "mac", "scale" : "1x", "size" : "16x16" },
    { "filename" : "icon_16x16@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "16x16" },
    { "filename" : "icon_32x32.png", "idiom" : "mac", "scale" : "1x", "size" : "32x32" },
    { "filename" : "icon_32x32@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "32x32" },
    { "filename" : "icon_128x128.png", "idiom" : "mac", "scale" : "1x", "size" : "128x128" },
    { "filename" : "icon_128x128@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "128x128" },
    { "filename" : "icon_256x256.png", "idiom" : "mac", "scale" : "1x", "size" : "256x256" },
    { "filename" : "icon_256x256@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "256x256" },
    { "filename" : "icon_512x512.png", "idiom" : "mac", "scale" : "1x", "size" : "512x512" },
    { "filename" : "icon_512x512@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "512x512" }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
"""
try appIconContentsJSON.write(to: appiconsetURL.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)

let previewImg = drawWheelifyIcon(size: 512)
try savePNG(previewImg, to: resourcesURL.appendingPathComponent("WheelifyLogo.png"), pixelSize: 512)
print("Generated Assets.xcassets (AppIcon.appiconset + AccentColor.colorset) and WheelifyLogo.png")

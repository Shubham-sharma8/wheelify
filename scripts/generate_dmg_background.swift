#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

let repoRoot = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let dmgBgURL = repoRoot.appendingPathComponent("00-dmg-background.png")
let marketingInstallerURL = repoRoot.appendingPathComponent("marketing/05-wheelify-dmg-installer-preview.png")
let logoURL = repoRoot.appendingPathComponent("Resources/WheelifyLogo.png")

let widthPx = 1200
let heightPx = 800
let widthPt: CGFloat = 600
let heightPt: CGFloat = 400

let bgColor = NSColor(srgbRed: 245.0 / 255.0, green: 245.0 / 255.0, blue: 244.0 / 255.0, alpha: 1.0)
let arrowColor = NSColor(srgbRed: 112.0 / 255.0, green: 112.0 / 255.0, blue: 112.0 / 255.0, alpha: 1.0)
let mutedTextColor = NSColor(srgbRed: 96.0 / 255.0, green: 96.0 / 255.0, blue: 95.0 / 255.0, alpha: 1.0)
let boldTextColor = NSColor(srgbRed: 18.0 / 255.0, green: 18.0 / 255.0, blue: 18.0 / 255.0, alpha: 1.0)
let pillBgColor = NSColor(srgbRed: 230.0 / 255.0, green: 230.0 / 255.0, blue: 227.0 / 255.0, alpha: 1.0)

func drawArrow(midX: CGFloat, midY: CGFloat, length: CGFloat = 76, headLength: CGFloat = 13.5, headHalfH: CGFloat = 9.5, lineWidth: CGFloat = 2.4) {
    let x1 = midX - length / 2.0
    let x2 = midX + length / 2.0

    let line = NSBezierPath()
    line.lineWidth = lineWidth
    line.lineCapStyle = .round
    line.lineJoinStyle = .round
    line.move(to: NSPoint(x: x1, y: midY))
    line.line(to: NSPoint(x: x2 - 1.5, y: midY))
    arrowColor.setStroke()
    line.stroke()

    let head = NSBezierPath()
    head.lineWidth = lineWidth
    head.lineCapStyle = .round
    head.lineJoinStyle = .round
    head.move(to: NSPoint(x: x2 - headLength, y: midY + headHalfH))
    head.line(to: NSPoint(x: x2, y: midY))
    head.line(to: NSPoint(x: x2 - headLength, y: midY - headHalfH))
    arrowColor.setStroke()
    head.stroke()
}

func drawBottomCopy(centerX: CGFloat, line1Y: CGFloat, line2Y: CGFloat) {
    // Line 1: "drag  [wheelify]  into applications, then open it."
    do {
        let regFont = NSFont.systemFont(ofSize: 16.5, weight: .semibold)
        let boldFont = NSFont.systemFont(ofSize: 16.5, weight: .bold)

        let part1 = NSAttributedString(string: "drag", attributes: [.font: regFont, .foregroundColor: mutedTextColor])
        let pillText = NSAttributedString(string: "wheelify", attributes: [.font: boldFont, .foregroundColor: boldTextColor])
        let part3 = NSAttributedString(string: "into applications, then open it.", attributes: [.font: regFont, .foregroundColor: mutedTextColor])

        let gap1: CGFloat = 8
        let gap2: CGFloat = 8
        let pillPadX: CGFloat = 10
        let pillPadY: CGFloat = 4.5

        let s1 = part1.size()
        let s2 = pillText.size()
        let s3 = part3.size()
        let pillW = s2.width + pillPadX * 2
        let pillH = s2.height + pillPadY * 2

        let totalW = s1.width + gap1 + pillW + gap2 + s3.width
        let startX = centerX - totalW / 2.0

        part1.draw(at: NSPoint(x: startX, y: line1Y - s1.height / 2.0))

        let pillRect = NSRect(x: startX + s1.width + gap1, y: line1Y - pillH / 2.0, width: pillW, height: pillH)
        let pillPath = NSBezierPath(roundedRect: pillRect, xRadius: 6.5, yRadius: 6.5)
        pillBgColor.setFill()
        pillPath.fill()

        pillText.draw(at: NSPoint(x: pillRect.minX + pillPadX, y: line1Y - s2.height / 2.0))
        part3.draw(at: NSPoint(x: pillRect.maxX + gap2, y: line1Y - s3.height / 2.0))
    }

    // Line 2: "every tool under your cursor.  [zero]  clutter on your mac."
    do {
        let regFont = NSFont.systemFont(ofSize: 11.5, weight: .regular)
        let boldFont = NSFont.systemFont(ofSize: 11.5, weight: .bold)

        let part1 = NSAttributedString(string: "every tool under your cursor.", attributes: [.font: regFont, .foregroundColor: mutedTextColor])
        let pillText = NSAttributedString(string: "zero", attributes: [.font: boldFont, .foregroundColor: boldTextColor])
        let part3 = NSAttributedString(string: "clutter on your mac.", attributes: [.font: regFont, .foregroundColor: mutedTextColor])

        let gap1: CGFloat = 6
        let gap2: CGFloat = 6
        let pillPadX: CGFloat = 7
        let pillPadY: CGFloat = 2.5

        let s1 = part1.size()
        let s2 = pillText.size()
        let s3 = part3.size()
        let pillW = s2.width + pillPadX * 2
        let pillH = s2.height + pillPadY * 2

        let totalW = s1.width + gap1 + pillW + gap2 + s3.width
        let startX = centerX - totalW / 2.0

        part1.draw(at: NSPoint(x: startX, y: line2Y - s1.height / 2.0))

        let pillRect = NSRect(x: startX + s1.width + gap1, y: line2Y - pillH / 2.0, width: pillW, height: pillH)
        let pillPath = NSBezierPath(roundedRect: pillRect, xRadius: 4.5, yRadius: 4.5)
        pillBgColor.setFill()
        pillPath.fill()

        pillText.draw(at: NSPoint(x: pillRect.minX + pillPadX, y: line2Y - s2.height / 2.0))
        part3.draw(at: NSPoint(x: pillRect.maxX + gap2, y: line2Y - s3.height / 2.0))
    }
}

// 1. Render 00-dmg-background.png (1200x800 px @ 144 DPI = 600x400 pt)
guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: widthPx,
    pixelsHigh: heightPx,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .calibratedRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else { exit(1) }
rep.size = NSSize(width: widthPt, height: heightPt)

NSGraphicsContext.saveGraphicsState()
guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { exit(1) }
NSGraphicsContext.current = ctx

bgColor.setFill()
NSRect(x: 0, y: 0, width: widthPt, height: heightPt).fill()

drawArrow(midX: widthPt / 2.0, midY: 218.5)
drawBottomCopy(centerX: widthPt / 2.0, line1Y: 86.0, line2Y: 49.0)

NSGraphicsContext.restoreGraphicsState()

guard let pngData = rep.representation(using: .png, properties: [:]) else { exit(1) }
try pngData.write(to: dmgBgURL)
print("✔ Updated 00-dmg-background.png (1200×800 @ 144 DPI, seamless uniform background)")

// 2. Render marketing/05-wheelify-dmg-installer-preview.png (2560x1720 px)
let mWidthPt: CGFloat = 1280
let mHeightPt: CGFloat = 860
guard let mRep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(mWidthPt * 2),
    pixelsHigh: Int(mHeightPt * 2),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .calibratedRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else { exit(1) }
mRep.size = NSSize(width: mWidthPt, height: mHeightPt)

NSGraphicsContext.saveGraphicsState()
guard let mCtx = NSGraphicsContext(bitmapImageRep: mRep) else { exit(1) }
NSGraphicsContext.current = mCtx

bgColor.setFill()
NSRect(x: 0, y: 0, width: mWidthPt, height: mHeightPt).fill()

let titleAttr = NSAttributedString(
    string: "install in 3 seconds.",
    attributes: [
        .font: NSFont.systemFont(ofSize: 38, weight: .heavy),
        .foregroundColor: boldTextColor
    ]
)
titleAttr.draw(at: NSPoint(x: 256, y: mHeightPt - 165))

let winW: CGFloat = 768
let winH: CGFloat = 484
let winX = (mWidthPt - winW) / 2.0
let winY: CGFloat = 165
let winRect = NSRect(x: winX, y: winY, width: winW, height: winH)

let winPath = NSBezierPath(roundedRect: winRect, xRadius: 16, yRadius: 16)
bgColor.setFill()
winPath.fill()

NSGraphicsContext.saveGraphicsState()
winPath.addClip()
let titlebarRect = NSRect(x: winX, y: winRect.maxY - 44, width: winW, height: 44)
NSColor.white.setFill()
titlebarRect.fill()

let lights: [(CGFloat, NSColor)] = [
    (winX + 22, NSColor(srgbRed: 0.95, green: 0.30, blue: 0.28, alpha: 1)),
    (winX + 42, NSColor(srgbRed: 0.96, green: 0.72, blue: 0.18, alpha: 1)),
    (winX + 62, NSColor(srgbRed: 0.20, green: 0.78, blue: 0.34, alpha: 1))
]
for (lx, lcol) in lights {
    let c = NSBezierPath(ovalIn: NSRect(x: lx - 6, y: titlebarRect.midY - 6, width: 12, height: 12))
    lcol.setFill()
    c.fill()
}

let winTitle = NSAttributedString(
    string: "Wheelify Installer",
    attributes: [
        .font: NSFont.systemFont(ofSize: 13.5, weight: .semibold),
        .foregroundColor: boldTextColor
    ]
)
let wtSize = winTitle.size()
winTitle.draw(at: NSPoint(x: winRect.midX - wtSize.width / 2.0, y: titlebarRect.midY - wtSize.height / 2.0))

// Draw arrow and bottom copy directly inside window
drawArrow(midX: winRect.midX, midY: winY + 258)
drawBottomCopy(centerX: winRect.midX, line1Y: winY + 114, line2Y: winY + 74)

if let appLogo = NSImage(contentsOf: logoURL) {
    let iconSize: CGFloat = 122
    let leftX = winRect.midX - 165 - iconSize / 2.0
    let iconY = winY + 202
    appLogo.draw(in: NSRect(x: leftX, y: iconY, width: iconSize, height: iconSize))

    let appLabel = NSAttributedString(
        string: "Wheelify.app",
        attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: boldTextColor
        ]
    )
    let alSize = appLabel.size()
    appLabel.draw(at: NSPoint(x: leftX + (iconSize - alSize.width) / 2.0, y: iconY - 26))
}

let appsIcon = NSWorkspace.shared.icon(forFile: "/Applications")
appsIcon.size = NSSize(width: 122, height: 122)
do {
    let iconSize: CGFloat = 122
    let rightX = winRect.midX + 165 - iconSize / 2.0
    let iconY = winY + 202
    appsIcon.draw(in: NSRect(x: rightX, y: iconY, width: iconSize, height: iconSize))

    let appsLabel = NSAttributedString(
        string: "Applications",
        attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .semibold),
            .foregroundColor: boldTextColor
        ]
    )
    let aplSize = appsLabel.size()
    appsLabel.draw(at: NSPoint(x: rightX + (iconSize - aplSize.width) / 2.0, y: iconY - 26))
}

NSGraphicsContext.restoreGraphicsState()

NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.11).setStroke()
winPath.lineWidth = 1.0
winPath.stroke()

NSGraphicsContext.restoreGraphicsState()

if let mPng = mRep.representation(using: .png, properties: [:]) {
    try mPng.write(to: marketingInstallerURL)
    print("✔ Generated marketing/05-wheelify-dmg-installer-preview.png (2560×1720 px)")
}

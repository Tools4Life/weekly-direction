// Draws the app icon's light and tinted versions next to the dark original (AppIcon.png), same cross of squares.
//   swift scripts/icon.swift WeeklyDirection/Assets.xcassets/AppIcon.appiconset
// Light (the default appearance): cream background, cross bar in a darker orange than the app's (D15F27; the home
// screen glass brightens it, Eddie, Nov 14 2026), dark lower squares.
// Tinted: grey levels on black; iOS adds the tint colour itself.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let dir = URL(fileURLWithPath: CommandLine.arguments[1])
func rgb(_ hex: Int) -> CGColor { CGColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1) }

// squares of 140 at a pitch of 168, corner radius 28 (measured from AppIcon.png); y is from the top
let top: [(CGFloat, CGFloat)] = [(442, 190), (274, 358), (442, 358), (610, 358)]
let stem: [(CGFloat, CGFloat)] = [(442, 526), (442, 694)]

func draw(_ name: String, bg: CGColor, bar: CGColor, lower: CGColor) {
    let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.setFillColor(bg); ctx.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
    for (squares, color) in [(top, bar), (stem, lower)] {
        ctx.setFillColor(color)
        for (x, y) in squares {
            ctx.addPath(CGPath(roundedRect: CGRect(x: x, y: 1024 - y - 140, width: 140, height: 140), cornerWidth: 28, cornerHeight: 28, transform: nil))
            ctx.fillPath()
        }
    }
    let dest = CGImageDestinationCreateWithURL(dir.appendingPathComponent(name) as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
    CGImageDestinationFinalize(dest)
}

draw("AppIcon-Light.png", bg: rgb(0xF2EFEA), bar: rgb(0xD15F27), lower: rgb(0x0B0B0C))
draw("AppIcon-Tinted.png", bg: rgb(0x000000), bar: rgb(0xFFFFFF), lower: rgb(0x8C8C8C))

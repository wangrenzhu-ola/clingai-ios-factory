import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: "/Users/xlf/Desktop/PustroKind/PustroKind/Assets.xcassets")

func writePNG(_ image: CGImage, to url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("write") }
}

func context(width: Int, height: Int) -> CGContext {
    CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}

let icon = context(width: 1024, height: 1024)
icon.setFillColor(red: 0.98, green: 0.95, blue: 0.90, alpha: 1)
icon.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
icon.setFillColor(red: 0.55, green: 0.34, blue: 0.08, alpha: 1)
icon.fill(CGRect(x: 220, y: 620, width: 584, height: 120))
icon.fill(CGRect(x: 260, y: 460, width: 504, height: 120))
icon.fill(CGRect(x: 300, y: 300, width: 424, height: 120))
writePNG(icon.makeImage()!, to: root.appendingPathComponent("AppIcon.appiconset/AppIcon.png"))

let bg = context(width: 900, height: 1600)
bg.setFillColor(red: 0.98, green: 0.95, blue: 0.90, alpha: 1)
bg.fill(CGRect(x: 0, y: 0, width: 900, height: 1600))
bg.setFillColor(red: 0.90, green: 0.80, blue: 0.62, alpha: 1)
bg.fillEllipse(in: CGRect(x: -100, y: 1160, width: 460, height: 400))
bg.fillEllipse(in: CGRect(x: 520, y: -70, width: 400, height: 340))
writePNG(bg.makeImage()!, to: root.appendingPathComponent("bgImg.imageset/bgImg.png"))
print("assets written")

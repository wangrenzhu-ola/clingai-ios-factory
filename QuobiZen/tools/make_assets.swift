import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: "/Users/xlf/Desktop/QuobiZen/QuobiZen/Assets.xcassets")

func writePNG(_ image: CGImage, to url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("write") }
}

func context(width: Int, height: Int) -> CGContext {
    CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
}

let icon = context(width: 1024, height: 1024)
icon.setFillColor(red: 0.96, green: 0.95, blue: 0.92, alpha: 1)
icon.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
icon.setFillColor(red: 0.29, green: 0.33, blue: 0.58, alpha: 1)
icon.fill(CGRect(x: 250, y: 220, width: 520, height: 620))
icon.setFillColor(red: 0.96, green: 0.95, blue: 0.92, alpha: 1)
icon.fill(CGRect(x: 310, y: 280, width: 400, height: 500))
icon.setFillColor(red: 0.29, green: 0.33, blue: 0.58, alpha: 1)
icon.fill(CGRect(x: 250, y: 220, width: 48, height: 620))
writePNG(icon.makeImage()!, to: root.appendingPathComponent("AppIcon.appiconset/AppIcon.png"))

let bg = context(width: 900, height: 1600)
bg.setFillColor(red: 0.96, green: 0.95, blue: 0.92, alpha: 1)
bg.fill(CGRect(x: 0, y: 0, width: 900, height: 1600))
bg.setFillColor(red: 0.82, green: 0.83, blue: 0.90, alpha: 1)
bg.fillEllipse(in: CGRect(x: -160, y: 1120, width: 520, height: 460))
bg.fillEllipse(in: CGRect(x: 540, y: -120, width: 460, height: 400))
writePNG(bg.makeImage()!, to: root.appendingPathComponent("bgImg.imageset/bgImg.png"))
print("assets written")

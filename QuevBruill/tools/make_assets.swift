import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: "/Users/xlf/Desktop/QuevBruill/QuevBruill/Assets.xcassets")

func writePNG(_ image: CGImage, to url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("write") }
}

func context(width: Int, height: Int) -> CGContext {
    CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}

let icon = context(width: 1024, height: 1024)
icon.setFillColor(red: 0.94, green: 0.97, blue: 0.94, alpha: 1)
icon.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
icon.setFillColor(red: 0.16, green: 0.40, blue: 0.30, alpha: 1)
icon.fillEllipse(in: CGRect(x: 250, y: 280, width: 220, height: 160))
icon.fill(CGRect(x: 430, y: 360, width: 36, height: 360))
icon.fillEllipse(in: CGRect(x: 520, y: 420, width: 220, height: 160))
icon.fill(CGRect(x: 700, y: 500, width: 36, height: 360))
icon.fill(CGRect(x: 448, y: 680, width: 270, height: 36))
writePNG(icon.makeImage()!, to: root.appendingPathComponent("AppIcon.appiconset/AppIcon.png"))

let bg = context(width: 900, height: 1600)
bg.setFillColor(red: 0.94, green: 0.97, blue: 0.94, alpha: 1)
bg.fill(CGRect(x: 0, y: 0, width: 900, height: 1600))
bg.setFillColor(red: 0.78, green: 0.88, blue: 0.80, alpha: 1)
bg.fillEllipse(in: CGRect(x: -120, y: 1140, width: 480, height: 420))
bg.fillEllipse(in: CGRect(x: 520, y: -80, width: 420, height: 360))
writePNG(bg.makeImage()!, to: root.appendingPathComponent("bgImg.imageset/bgImg.png"))
print("assets written")

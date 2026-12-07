import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: "/Users/xlf/Desktop/Pvaunkread/Pvaunkread/Assets.xcassets")

func writePNG(_ image: CGImage, to url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("write") }
}

func context(width: Int, height: Int) -> CGContext {
    CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}

let icon = context(width: 1024, height: 1024)
icon.setFillColor(red: 0.98, green: 0.94, blue: 0.93, alpha: 1)
icon.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
icon.setFillColor(red: 0.48, green: 0.24, blue: 0.32, alpha: 1)
icon.fillEllipse(in: CGRect(x: 220, y: 280, width: 584, height: 280))
icon.fill(CGRect(x: 250, y: 420, width: 524, height: 280))
icon.setFillColor(red: 0.98, green: 0.94, blue: 0.93, alpha: 1)
icon.fillEllipse(in: CGRect(x: 340, y: 500, width: 344, height: 160))
writePNG(icon.makeImage()!, to: root.appendingPathComponent("AppIcon.appiconset/AppIcon.png"))

let bg = context(width: 900, height: 1600)
bg.setFillColor(red: 0.98, green: 0.94, blue: 0.93, alpha: 1)
bg.fill(CGRect(x: 0, y: 0, width: 900, height: 1600))
bg.setFillColor(red: 0.90, green: 0.78, blue: 0.78, alpha: 1)
bg.fillEllipse(in: CGRect(x: -120, y: 1140, width: 480, height: 420))
bg.fillEllipse(in: CGRect(x: 520, y: -80, width: 420, height: 360))
writePNG(bg.makeImage()!, to: root.appendingPathComponent("bgImg.imageset/bgImg.png"))
print("assets written")

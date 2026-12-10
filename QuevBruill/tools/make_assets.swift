import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let assetsRoot = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    .appendingPathComponent("QuevBruill/Assets.xcassets", isDirectory: true)

func exportAssetImage(_ cgImage: CGImage, destination: URL) {
    guard let sink = CGImageDestinationCreateWithURL(
        destination as CFURL,
        UTType.png.identifier as CFString,
        1,
        nil
    ) else {
        fatalError("destination")
    }
    CGImageDestinationAddImage(sink, cgImage, nil)
    if !CGImageDestinationFinalize(sink) {
        fatalError("finalize")
    }
}

func makeCanvas(size: CGSize) -> CGContext {
    let rgb = CGColorSpaceCreateDeviceRGB()
    let flags = CGImageAlphaInfo.premultipliedLast.rawValue
    return CGContext(
        data: nil,
        width: Int(size.width),
        height: Int(size.height),
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: rgb,
        bitmapInfo: flags
    )!
}

let iconCanvas = makeCanvas(size: CGSize(width: 1024, height: 1024))
iconCanvas.setFillColor(red: 0.94, green: 0.97, blue: 0.94, alpha: 1)
iconCanvas.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
iconCanvas.setFillColor(red: 0.16, green: 0.40, blue: 0.30, alpha: 1)
for oval in [CGRect(x: 250, y: 280, width: 220, height: 160), CGRect(x: 520, y: 420, width: 220, height: 160)] {
    iconCanvas.fillEllipse(in: oval)
}
for stem in [CGRect(x: 430, y: 360, width: 36, height: 360), CGRect(x: 700, y: 500, width: 36, height: 360), CGRect(x: 448, y: 680, width: 270, height: 36)] {
    iconCanvas.fill(stem)
}
exportAssetImage(iconCanvas.makeImage()!, destination: assetsRoot.appendingPathComponent("AppIcon.appiconset/AppIcon.png"))

let bgCanvas = makeCanvas(size: CGSize(width: 900, height: 1600))
bgCanvas.setFillColor(red: 0.94, green: 0.97, blue: 0.94, alpha: 1)
bgCanvas.fill(CGRect(x: 0, y: 0, width: 900, height: 1600))
bgCanvas.setFillColor(red: 0.78, green: 0.88, blue: 0.80, alpha: 1)
for glow in [CGRect(x: -120, y: 1140, width: 480, height: 420), CGRect(x: 520, y: -80, width: 420, height: 360)] {
    bgCanvas.fillEllipse(in: glow)
}
exportAssetImage(bgCanvas.makeImage()!, destination: assetsRoot.appendingPathComponent("bgImg.imageset/bgImg.png"))
print("QuevBruill assets exported")

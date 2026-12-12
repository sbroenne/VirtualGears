import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import ImageIO
import UniformTypeIdentifiers
import Vision

let storeURL = "https://apps.apple.com/app/virtual-gears/id6798974307"
guard CommandLine.arguments.count == 2,
      CommandLine.arguments[1].hasSuffix(".png") else {
    fatalError("Usage: swift make_qr.swift OUTPUT.png")
}
let outputURL = URL(fileURLWithPath: CommandLine.arguments[1])

let generator = CIFilter.qrCodeGenerator()
generator.message = Data(storeURL.utf8)
generator.correctionLevel = "H"
guard let source = generator.outputImage else { fatalError("Could not encode the App Store URL") }

let pixels = 512
let margin = 36
let codeSize = pixels - 2 * margin
let scale = CGFloat(codeSize) / source.extent.width
let transformed = source.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
let ciContext = CIContext(options: [.useSoftwareRenderer: true])
guard let code = ciContext.createCGImage(transformed, from: transformed.extent),
      let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
      let bitmap = CGContext(
        data: nil,
        width: pixels,
        height: pixels,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
      ) else {
    fatalError("Could not render the App Store QR code")
}

bitmap.setFillColor(NSColor.white.cgColor)
bitmap.fill(CGRect(x: 0, y: 0, width: pixels, height: pixels))
bitmap.interpolationQuality = .none
bitmap.draw(code, in: CGRect(x: margin, y: margin, width: codeSize, height: codeSize))
guard let image = bitmap.makeImage(),
      let destination = CGImageDestinationCreateWithURL(
        outputURL as CFURL,
        UTType.png.identifier as CFString,
        1,
        nil
      ) else {
    fatalError("Could not save the App Store QR code")
}

CGImageDestinationAddImage(destination, image, nil)
guard CGImageDestinationFinalize(destination) else { fatalError("Could not finish the QR image") }

let barcodeRequest = VNDetectBarcodesRequest()
barcodeRequest.symbologies = [.qr]
try VNImageRequestHandler(cgImage: image).perform([barcodeRequest])
guard barcodeRequest.results?.contains(where: { $0.payloadStringValue == storeURL }) == true else {
    fatalError("The QR image failed its URL scan check")
}

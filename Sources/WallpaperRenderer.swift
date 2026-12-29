import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct Display: Equatable, Sendable {
    let id: UInt32
    let frame: CGRect
    let scale: CGFloat
}

struct WallpaperFraming: Codable, Equatable, Sendable {
    var zoom: CGFloat = 1
    var x: CGFloat = 0
    var y: CGFloat = 0

    func placement(of image: CGSize, in canvas: CGRect) -> CGRect {
        let cover = max(canvas.width / image.width, canvas.height / image.height)
        let size = CGSize(width: image.width * cover * zoom, height: image.height * cover * zoom)
        return CGRect(
            x: canvas.midX - size.width / 2 + x * max(0, size.width - canvas.width) / 2,
            y: canvas.midY - size.height / 2 + y * max(0, size.height - canvas.height) / 2,
            width: size.width, height: size.height
        )
    }
}

enum WallpaperError: LocalizedError {
    case unreadableImage
    case cannotRender
    case cannotSave

    var errorDescription: String? {
        switch self {
        case .unreadableImage: return String(localized: "The selected image could not be read.")
        case .cannotRender: return String(localized: "Could not render the crop for a display.")
        case .cannotSave: return String(localized: "Could not save the generated wallpaper.")
        }
    }
}

enum WallpaperRenderer {
    static func render(source: URL, folder: URL, displays: [Display], framing: WallpaperFraming = .init()) throws -> [URL] {
        guard let maxScale = displays.map(\.scale).max() else { return [] }
        let canvas = displays.reduce(CGRect.null) { $0.union($1.frame) }
        let files = displays.map { display -> URL in
            let frame = display.frame
            let geometry = [
                canvas.width, canvas.height,
                frame.minX - canvas.minX, frame.minY - canvas.minY,
                frame.width, frame.height, display.scale, maxScale,
                framing.zoom, framing.x, framing.y
            ]
            let name = geometry.map { String(Double($0).bitPattern, radix: 16) }.joined(separator: "_")
            return folder.appendingPathComponent("span-v2-" + name + ".jpg")
        }

        let pending = zip(displays, files).filter { !FileManager.default.fileExists(atPath: $0.1.path) }
        guard !pending.isEmpty else { return files }

        let (image, imageSize) = try loadImage(source, canvas: canvas.size, scale: maxScale * framing.zoom, maxPixels: 8192)
        let placement = framing.placement(of: imageSize, in: canvas)

        for (display, file) in pending where !FileManager.default.fileExists(atPath: file.path) {
            try autoreleasepool {
                try save(image, placement: placement, display: display, to: file)
            }
        }
        return files
    }

    static func preview(_ url: URL) throws -> (CGImage, CGSize) {
        try loadImage(url, canvas: CGSize(width: 1200, height: 800), scale: 1, maxPixels: 1400)
    }

    private static func loadImage(
        _ url: URL, canvas: CGSize, scale: CGFloat, maxPixels: CGFloat = 8192
    ) throws -> (CGImage, CGSize) {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? NSNumber,
              let height = properties[kCGImagePropertyPixelHeight] as? NSNumber,
              width.doubleValue.isFinite, height.doubleValue.isFinite,
              width.doubleValue > 0, height.doubleValue > 0 else {
            throw WallpaperError.unreadableImage
        }

        let orientation = (properties[kCGImagePropertyOrientation] as? NSNumber)?.intValue ?? 1
        let swapsAxes = (5...8).contains(orientation)
        let imageWidth = CGFloat(swapsAxes ? height.doubleValue : width.doubleValue)
        let imageHeight = CGFloat(swapsAxes ? width.doubleValue : height.doubleValue)
        let requestedScale = max(canvas.width / imageWidth, canvas.height / imageHeight) * scale
        let maxDimension = min(maxPixels, ceil(max(imageWidth, imageHeight) * min(1, requestedScale)))

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxDimension),
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw WallpaperError.unreadableImage
        }
        return (image, CGSize(width: imageWidth, height: imageHeight))
    }

    private static func save(_ image: CGImage, placement: CGRect, display: Display, to file: URL) throws {
        let frame = display.frame
        let width = Int((frame.width * display.scale).rounded())
        let height = Int((frame.height * display.scale).rounded())
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: colorSpace, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
              ) else {
            throw WallpaperError.cannotRender
        }

        context.setFillColor(red: 0, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.scaleBy(x: CGFloat(width) / frame.width, y: CGFloat(height) / frame.height)
        context.interpolationQuality = .high
        context.draw(image, in: placement.offsetBy(dx: -frame.minX, dy: -frame.minY))

        let temporary = file.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: temporary) }
        guard let bitmap = context.makeImage(),
              let destination = CGImageDestinationCreateWithURL(
                temporary as CFURL, UTType.jpeg.identifier as CFString, 1, nil
              ) else {
            throw WallpaperError.cannotSave
        }
        CGImageDestinationAddImage(destination, bitmap, [kCGImageDestinationLossyCompressionQuality: 0.95] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw WallpaperError.cannotSave }
        try FileManager.default.moveItem(at: temporary, to: file)
    }
}

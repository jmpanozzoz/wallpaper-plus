import CoreGraphics
import Foundation
import ImageIO

@main
enum Regression {
    static func main() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        let source = URL(fileURLWithPath: "Resources/Sample.jpg")
        let (preview, sourceSize) = try WallpaperRenderer.preview(source)
        precondition(preview.width <= 1400 && sourceSize.width > CGFloat(preview.width))
        let displays = [
            Display(id: 1, frame: CGRect(x: -100, y: -40, width: 100, height: 80), scale: 1),
            Display(id: 2, frame: CGRect(x: 0, y: -20, width: 50, height: 100), scale: 2)
        ]
        let defaultFiles = try WallpaperRenderer.render(source: source, folder: folder, displays: displays)
        let custom = WallpaperFraming(zoom: 1.6, x: -1, y: 0.5)
        let customFiles = try WallpaperRenderer.render(source: source, folder: folder, displays: displays, framing: custom)
        precondition(Set(defaultFiles).isDisjoint(with: customFiles))
        for (index, file) in customFiles.enumerated() {
            let jpg = CGImageSourceCreateWithURL(file as CFURL, nil)!
            let crop = CGImageSourceCreateImageAtIndex(jpg, 0, nil)!
            precondition(CGFloat(crop.width) == displays[index].frame.width * displays[index].scale)
            precondition(CGFloat(crop.height) == displays[index].frame.height * displays[index].scale)
            let defaultData = try Data(contentsOf: defaultFiles[index])
            let customData = try Data(contentsOf: file)
            precondition(defaultData != customData)
        }
        let absent = folder.appendingPathComponent("missing")
        let cached = try WallpaperRenderer.render(source: absent, folder: folder, displays: displays, framing: custom)
        precondition(cached == customFiles)
        let canvas = displays.reduce(CGRect.null) { $0.union($1.frame) }
        for x: CGFloat in [-1, 0, 1] {
            for y: CGFloat in [-1, 0, 1] {
                let framing = WallpaperFraming(zoom: 1.5, x: x, y: y)
                let position = framing.placement(of: sourceSize, in: canvas)
                precondition(position.insetBy(dx: -0.0001, dy: -0.0001).contains(canvas))
            }
        }
        let json = try JSONEncoder().encode(custom)
        let saved = try JSONDecoder().decode(WallpaperFraming.self, from: json)
        precondition(saved == custom)
        precondition(ReleaseVersion("v1.10.0")! > ReleaseVersion("1.9.9")!)
        precondition(ReleaseVersion("v1.4") == ReleaseVersion("1.4.0"))
        precondition(ReleaseVersion("v1.4.0-beta") == nil)
        precondition(ReleaseVersion("v1..0") == nil)
        print("Renderer, persistent framing, cache keys and version comparison passed.")
    }
}

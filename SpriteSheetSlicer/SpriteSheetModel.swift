import SwiftUI
import AppKit

@MainActor
final class SpriteSheetModel: ObservableObject {
    // MARK: - Configuration
    @Published var spriteWidth: Int = 32
    @Published var spriteHeight: Int = 32
    @Published var marginX: Int = 0
    @Published var marginY: Int = 0
    @Published var spacingX: Int = 0
    @Published var spacingY: Int = 0
    @Published var spritePrefix: String = "sprite"
    @Published var outputDir: String = ""
    @Published var showGrid: Bool = true

    // MARK: - Image
    @Published var loadedImage: NSImage?
    @Published var imageURL: URL?
    var cgImage: CGImage? {
        loadedImage?.cgImage(forProposedRect: nil, context: nil, hints: nil)
    }
    var imageWidth: Int { cgImage?.width ?? 0 }
    var imageHeight: Int { cgImage?.height ?? 0 }

    // MARK: - Selection
    @Published var selectedSprites: [Bool] = []
    @Published var spriteNames: [Int: String] = [:]
    @Published var hoveredSprite: Int = -1

    // MARK: - Status
    @Published var statusMessage: String = "Load a spritesheet to begin"

    // MARK: - Computed
    var spritesPerRow: Int {
        guard spriteWidth > 0 else { return 0 }
        let available = imageWidth - marginX
        return max(1, (available + spacingX) / (spriteWidth + spacingX))
    }

    var spritesPerColumn: Int {
        guard spriteHeight > 0 else { return 0 }
        let available = imageHeight - marginY
        return max(1, (available + spacingY) / (spriteHeight + spacingY))
    }

    var totalSprites: Int {
        guard loadedImage != nil else { return 0 }
        return spritesPerRow * spritesPerColumn
    }

    var selectedCount: Int {
        selectedSprites.filter { $0 }.count
    }

    // MARK: - Actions
    func loadImage(from url: URL) {
        guard let image = NSImage(contentsOf: url) else {
            statusMessage = "Error: Failed to load image"
            return
        }
        self.loadedImage = image
        self.imageURL = url
        recalculateSelection(selectAll: true)
        statusMessage = "Image loaded: \(imageWidth)x\(imageHeight) pixels"
    }

    func recalculateSelection(selectAll: Bool) {
        let count = totalSprites
        selectedSprites = Array(repeating: selectAll, count: count)
        spriteNames.removeAll()
    }

    func selectAll() {
        selectedSprites = Array(repeating: true, count: totalSprites)
    }

    func deselectAll() {
        selectedSprites = Array(repeating: false, count: totalSprites)
    }

    func toggleSprite(at index: Int) {
        guard index >= 0, index < selectedSprites.count else { return }
        selectedSprites[index].toggle()
    }

    func spriteOrigin(forIndex index: Int) -> CGPoint {
        let col = index % spritesPerRow
        let row = index / spritesPerRow
        let x = marginX + col * (spriteWidth + spacingX)
        let y = marginY + row * (spriteHeight + spacingY)
        return CGPoint(x: x, y: y)
    }

    func spriteIndex(atImagePoint point: CGPoint) -> Int? {
        let relX = point.x - CGFloat(marginX)
        let relY = point.y - CGFloat(marginY)
        guard relX >= 0, relY >= 0 else { return nil }

        let col = Int(relX) / (spriteWidth + spacingX)
        let row = Int(relY) / (spriteHeight + spacingY)

        // Check if the point is within the sprite (not in spacing)
        let localX = Int(relX) - col * (spriteWidth + spacingX)
        let localY = Int(relY) - row * (spriteHeight + spacingY)
        guard localX < spriteWidth, localY < spriteHeight else { return nil }

        guard col >= 0, col < spritesPerRow, row >= 0, row < spritesPerColumn else { return nil }

        let index = row * spritesPerRow + col
        guard index < selectedSprites.count else { return nil }
        return index
    }

    // MARK: - Export

    func extractSprites() {
        guard let cg = cgImage else {
            statusMessage = "Error: No image loaded"
            return
        }
        guard !selectedSprites.isEmpty else {
            statusMessage = "Error: No sprites to extract"
            return
        }

        let outputURL: URL
        if outputDir.isEmpty {
            let panel = NSOpenPanel()
            panel.canChooseDirectories = true
            panel.canChooseFiles = false
            panel.canCreateDirectories = true
            panel.prompt = "Select Output Folder"
            guard panel.runModal() == .OK, let url = panel.url else { return }
            outputDir = url.path
            outputURL = url
        } else {
            outputURL = URL(fileURLWithPath: outputDir)
        }

        do {
            try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)
        } catch {
            statusMessage = "Error: Failed to create output directory: \(error.localizedDescription)"
            return
        }

        var extractedCount = 0

        for index in 0..<selectedSprites.count {
            guard selectedSprites[index] else { continue }

            let origin = spriteOrigin(forIndex: index)
            let rect = CGRect(x: Int(origin.x), y: Int(origin.y), width: spriteWidth, height: spriteHeight)

            guard let cropped = cg.cropping(to: rect) else { continue }

            let filename: String
            if let customName = spriteNames[index], !customName.isEmpty {
                filename = "\(customName).png"
            } else {
                filename = "\(spritePrefix)_\(index).png"
            }

            let fileURL = outputURL.appendingPathComponent(filename)
            let rep = NSBitmapImageRep(cgImage: cropped)
            guard let pngData = rep.representation(using: .png, properties: [:]) else { continue }

            do {
                try pngData.write(to: fileURL)
                extractedCount += 1
            } catch {
                // Skip failed writes
            }
        }

        statusMessage = "Successfully extracted \(extractedCount) sprites!"
    }

    func exportJSON() {
        guard cgImage != nil else {
            statusMessage = "Error: No image loaded"
            return
        }
        guard !selectedSprites.isEmpty else {
            statusMessage = "Error: No sprites to export"
            return
        }

        let outputURL: URL
        if outputDir.isEmpty {
            let panel = NSOpenPanel()
            panel.canChooseDirectories = true
            panel.canChooseFiles = false
            panel.canCreateDirectories = true
            panel.prompt = "Select Output Folder"
            guard panel.runModal() == .OK, let url = panel.url else { return }
            outputDir = url.path
            outputURL = url
        } else {
            outputURL = URL(fileURLWithPath: outputDir)
        }

        do {
            try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)
        } catch {
            statusMessage = "Error: Failed to create output directory"
            return
        }

        var sprites: [[String: Any]] = []
        for index in 0..<selectedSprites.count {
            guard selectedSprites[index] else { continue }
            let origin = spriteOrigin(forIndex: index)

            let name: String
            if let customName = spriteNames[index], !customName.isEmpty {
                name = customName
            } else {
                name = "\(spritePrefix)_\(index)"
            }

            sprites.append([
                "name": name,
                "x": Int(origin.x),
                "y": Int(origin.y),
                "w": spriteWidth,
                "h": spriteHeight
            ])
        }

        let json: [String: Any] = [
            "image": imageURL?.lastPathComponent ?? "",
            "spriteWidth": spriteWidth,
            "spriteHeight": spriteHeight,
            "sprites": sprites
        ]

        let fileURL = outputURL.appendingPathComponent("spritesheet.json")

        do {
            let data = try JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: fileURL)
            statusMessage = "JSON exported to \(fileURL.path)"
        } catch {
            statusMessage = "Error: \(error.localizedDescription)"
        }
    }
}

import SwiftUI

struct SpritePreviewView: View {
    @ObservedObject var model: SpriteSheetModel
    @State private var zoomLevel: CGFloat = 1.0
    @State private var panOffset: CGSize = .zero
    @State private var lastDragOffset: CGSize = .zero
    @State private var editingSprite: Int? = nil
    @State private var editName: String = ""

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                // Background
                Color(nsColor: NSColor(red: 0.12, green: 0.12, blue: 0.13, alpha: 1))

                if let image = model.loadedImage {
                    let imageSize = fittedImageSize(in: geometry.size, imageWidth: model.imageWidth, imageHeight: model.imageHeight)
                    let scaledSize = CGSize(width: imageSize.width * zoomLevel, height: imageSize.height * zoomLevel)
                    let offsetX = (geometry.size.width - scaledSize.width) / 2 + panOffset.width
                    let offsetY = (geometry.size.height - scaledSize.height) / 2 + panOffset.height

                    // Toolbar
                    VStack {
                        HStack {
                            Text("Zoom: \(Int(zoomLevel * 100))%")
                                .foregroundColor(.secondary)
                                .font(.caption)
                            Spacer()
                            Button("Reset View") {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    zoomLevel = 1.0
                                    panOffset = .zero
                                    lastDragOffset = .zero
                                }
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        .padding(.horizontal, 12)
                        .padding(.top, 8)

                        Spacer()
                    }
                    .zIndex(10)

                    // Image + Grid Canvas
                    Canvas { context, size in
                        // Draw the sprite sheet image
                        let imageRect = CGRect(x: offsetX, y: offsetY + 30, width: scaledSize.width, height: scaledSize.height)
                        context.draw(Image(nsImage: image), in: imageRect)

                        guard model.showGrid, model.spriteWidth > 0, model.spriteHeight > 0 else { return }

                        let scaleX = scaledSize.width / CGFloat(model.imageWidth)
                        let scaleY = scaledSize.height / CGFloat(model.imageHeight)
                        let baseX = offsetX
                        let baseY = offsetY + 30

                        // Draw selected sprite highlights
                        for row in 0..<model.spritesPerColumn {
                            for col in 0..<model.spritesPerRow {
                                let index = row * model.spritesPerRow + col
                                guard index < model.selectedSprites.count else { continue }

                                let x = CGFloat(model.marginX + col * (model.spriteWidth + model.spacingX))
                                let y = CGFloat(model.marginY + row * (model.spriteHeight + model.spacingY))

                                let rect = CGRect(
                                    x: baseX + x * scaleX,
                                    y: baseY + y * scaleY,
                                    width: CGFloat(model.spriteWidth) * scaleX,
                                    height: CGFloat(model.spriteHeight) * scaleY
                                )

                                if index == model.hoveredSprite {
                                    context.fill(Path(rect), with: .color(.blue.opacity(0.35)))
                                } else if model.selectedSprites[index] {
                                    context.fill(Path(rect), with: .color(.green.opacity(0.25)))
                                }
                            }
                        }

                        // Draw grid lines
                        let gridColor = Color(red: 0.26, green: 0.59, blue: 0.98).opacity(0.7)

                        // Horizontal lines
                        for row in 0...model.spritesPerColumn {
                            let y = CGFloat(model.marginY + row * (model.spriteHeight + model.spacingY))
                            if y > CGFloat(model.imageHeight) { break }
                            var path = Path()
                            path.move(to: CGPoint(x: baseX, y: baseY + y * scaleY))
                            path.addLine(to: CGPoint(x: baseX + scaledSize.width, y: baseY + y * scaleY))
                            context.stroke(path, with: .color(gridColor), lineWidth: 1.5)
                        }

                        // Vertical lines
                        for col in 0...model.spritesPerRow {
                            let x = CGFloat(model.marginX + col * (model.spriteWidth + model.spacingX))
                            if x > CGFloat(model.imageWidth) { break }
                            var path = Path()
                            path.move(to: CGPoint(x: baseX + x * scaleX, y: baseY))
                            path.addLine(to: CGPoint(x: baseX + x * scaleX, y: baseY + scaledSize.height))
                            context.stroke(path, with: .color(gridColor), lineWidth: 1.5)
                        }
                    }
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                panOffset = CGSize(
                                    width: lastDragOffset.width + value.translation.width,
                                    height: lastDragOffset.height + value.translation.height
                                )
                            }
                            .onEnded { _ in
                                lastDragOffset = panOffset
                            }
                    )
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            let imagePoint = screenToImage(
                                point: location,
                                geometry: geometry.size,
                                scaledSize: scaledSize,
                                offset: CGPoint(x: offsetX, y: offsetY + 30)
                            )
                            model.hoveredSprite = model.spriteIndex(atImagePoint: imagePoint) ?? -1
                        case .ended:
                            model.hoveredSprite = -1
                        }
                    }
                    .onTapGesture { location in
                        let scaledSize = CGSize(width: imageSize.width * zoomLevel, height: imageSize.height * zoomLevel)
                        let offX = (geometry.size.width - scaledSize.width) / 2 + panOffset.width
                        let offY = (geometry.size.height - scaledSize.height) / 2 + panOffset.height
                        let imagePoint = screenToImage(
                            point: location,
                            geometry: geometry.size,
                            scaledSize: scaledSize,
                            offset: CGPoint(x: offX, y: offY + 30)
                        )
                        if let index = model.spriteIndex(atImagePoint: imagePoint) {
                            model.toggleSprite(at: index)
                        }
                    }
                    .gesture(
                        TapGesture(count: 1)
                            .modifiers(.control)
                            .onEnded {
                                // Right-click handled via contextMenu instead
                            }
                    )
                    .contextMenu {
                        if model.hoveredSprite >= 0 {
                            Button("Rename Sprite \(model.hoveredSprite)") {
                                editingSprite = model.hoveredSprite
                                editName = model.spriteNames[model.hoveredSprite] ?? ""
                            }
                        }
                    }
                    .onAppear {
                        NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
                            let delta = event.scrollingDeltaY * 0.01
                            let newZoom = max(0.1, min(5.0, zoomLevel + delta))
                            zoomLevel = newZoom
                            return event
                        }
                    }

                } else {
                    // Empty state
                    VStack(spacing: 16) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 64))
                            .foregroundColor(.secondary.opacity(0.5))
                        Text("Load a spritesheet image to begin")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Click sprites to select/deselect", systemImage: "hand.tap")
                            Label("Right-click to rename sprites", systemImage: "pencil")
                            Label("Scroll to zoom in/out", systemImage: "magnifyingglass")
                            Label("Drag to pan the view", systemImage: "arrow.up.and.down.and.arrow.left.and.right")
                        }
                        .foregroundColor(.secondary.opacity(0.7))
                        .font(.body)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .sheet(item: $editingSprite) { spriteIndex in
            RenameSheet(
                spriteIndex: spriteIndex,
                name: model.spriteNames[spriteIndex] ?? "",
                onSave: { newName in
                    if newName.isEmpty {
                        model.spriteNames.removeValue(forKey: spriteIndex)
                    } else {
                        model.spriteNames[spriteIndex] = newName
                    }
                    editingSprite = nil
                },
                onCancel: {
                    editingSprite = nil
                }
            )
        }
    }

    private func fittedImageSize(in containerSize: CGSize, imageWidth: Int, imageHeight: Int) -> CGSize {
        guard imageWidth > 0, imageHeight > 0 else { return .zero }
        let aspect = CGFloat(imageWidth) / CGFloat(imageHeight)
        let availableWidth = containerSize.width - 20
        let availableHeight = containerSize.height - 50

        if availableWidth / aspect < availableHeight {
            return CGSize(width: availableWidth, height: availableWidth / aspect)
        } else {
            return CGSize(width: availableHeight * aspect, height: availableHeight)
        }
    }

    private func screenToImage(point: CGPoint, geometry: CGSize, scaledSize: CGSize, offset: CGPoint) -> CGPoint {
        let relX = (point.x - offset.x) / scaledSize.width * CGFloat(model.imageWidth)
        let relY = (point.y - offset.y) / scaledSize.height * CGFloat(model.imageHeight)
        return CGPoint(x: relX, y: relY)
    }
}

extension Int: @retroactive Identifiable {
    public var id: Int { self }
}

struct RenameSheet: View {
    let spriteIndex: Int
    @State var name: String
    let onSave: (String) -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("Rename Sprite \(spriteIndex)")
                .font(.headline)

            TextField("Sprite name", text: $name)
                .textFieldStyle(.roundedBorder)
                .frame(width: 250)
                .onSubmit { onSave(name) }

            HStack(spacing: 12) {
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button("Save") { onSave(name) }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
    }
}

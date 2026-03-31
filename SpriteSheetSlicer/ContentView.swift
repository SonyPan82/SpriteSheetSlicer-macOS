import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var model = SpriteSheetModel()
    @State private var isDroppingFile = false

    var body: some View {
        HSplitView {
            // MARK: - Sidebar Controls
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // Title
                    Text("SPRITE SHEET SLICER")
                        .font(.headline)
                        .foregroundColor(Color(red: 0.4, green: 0.7, blue: 1.0))
                        .padding(.bottom, 4)

                    Divider()

                    // Input Image
                    sectionHeader("Input Image")
                    HStack {
                        Text(model.imageURL?.lastPathComponent ?? "No file selected")
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button("Browse") {
                            browseForImage()
                        }
                    }

                    Button(action: {
                        if let url = model.imageURL {
                            model.loadImage(from: url)
                        } else {
                            browseForImage()
                        }
                    }) {
                        Text("Load Image")
                            .frame(maxWidth: .infinity)
                    }
                    .controlSize(.large)
                    .buttonStyle(.borderedProminent)
                    .help("Load the selected image into the preview")

                    Divider()

                    // Sprite Dimensions
                    sectionHeader("Sprite Dimensions")
                    LabeledIntField(label: "Width", value: $model.spriteWidth, help: "Width of each sprite in pixels", onChanged: { recalcIfLoaded() })
                    LabeledIntField(label: "Height", value: $model.spriteHeight, help: "Height of each sprite in pixels", onChanged: { recalcIfLoaded() })

                    Divider()

                    // Margins
                    sectionHeader("Margins")
                    LabeledIntField(label: "Left", value: $model.marginX, help: "Offset from the left edge of the image", onChanged: { recalcIfLoaded() })
                    LabeledIntField(label: "Top", value: $model.marginY, help: "Offset from the top edge of the image", onChanged: { recalcIfLoaded() })

                    Divider()

                    // Spacing
                    sectionHeader("Spacing")
                    LabeledIntField(label: "Horizontal", value: $model.spacingX, help: "Horizontal gap between sprites", onChanged: { recalcIfLoaded() })
                    LabeledIntField(label: "Vertical", value: $model.spacingY, help: "Vertical gap between sprites", onChanged: { recalcIfLoaded() })

                    Divider()

                    // Output Settings
                    sectionHeader("Output Settings")
                    HStack {
                        Text(model.outputDir.isEmpty ? "Not set" : model.outputDir)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button("Browse") {
                            browseForOutputDir()
                        }
                    }
                    .help("Folder where sprites will be saved")

                    HStack {
                        Text("Prefix")
                            .frame(width: 70, alignment: .leading)
                        TextField("sprite", text: $model.spritePrefix)
                            .textFieldStyle(.roundedBorder)
                    }
                    .help("Default naming prefix (e.g., 'sprite' -> sprite_0.png)")

                    Toggle("Show Grid", isOn: $model.showGrid)
                        .help("Toggle grid overlay visualization")

                    Divider()

                    // Selection
                    if model.loadedImage != nil && !model.selectedSprites.isEmpty {
                        Text("Selected: \(model.selectedCount) / \(model.totalSprites) sprites")
                            .font(.callout)
                            .foregroundColor(.secondary)

                        HStack(spacing: 8) {
                            Button("Select All") {
                                model.selectAll()
                            }
                            .frame(maxWidth: .infinity)

                            Button("Deselect All") {
                                model.deselectAll()
                            }
                            .frame(maxWidth: .infinity)
                        }

                        Divider()
                    }

                    // Export Buttons
                    Button(action: { model.extractSprites() }) {
                        Label("Extract Selected Sprites", systemImage: "square.and.arrow.down")
                            .frame(maxWidth: .infinity)
                    }
                    .controlSize(.large)
                    .buttonStyle(.borderedProminent)
                    .help("Export selected sprites to the output folder")

                    Button(action: { model.exportJSON() }) {
                        Label("Export JSON", systemImage: "doc.text")
                            .frame(maxWidth: .infinity)
                    }
                    .controlSize(.large)
                    .buttonStyle(.bordered)
                    .help("Export sprite coordinates as JSON for use in your game")

                    Divider()

                    // Status
                    Text(model.statusMessage)
                        .font(.callout)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer()

                    Divider()
                    Text("Based on Sprite Sheet Slicer by Miisan")
                        .font(.caption)
                        .foregroundColor(.secondary.opacity(0.6))
                }
                .padding(16)
            }
            .frame(width: 340)
            .background(Color(nsColor: .controlBackgroundColor))

            // MARK: - Preview
            SpritePreviewView(model: model)
                .frame(minWidth: 600)
                .onDrop(of: [.fileURL], isTargeted: $isDroppingFile) { providers in
                    handleDrop(providers: providers)
                }
                .overlay {
                    if isDroppingFile {
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(Color.accentColor, lineWidth: 3)
                            .background(Color.accentColor.opacity(0.1))
                            .overlay {
                                VStack {
                                    Image(systemName: "arrow.down.doc")
                                        .font(.largeTitle)
                                    Text("Drop image here")
                                        .font(.title3)
                                }
                                .foregroundColor(.accentColor)
                            }
                    }
                }
        }
    }

    // MARK: - Helpers

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundColor(.primary)
    }

    private func browseForImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .bmp, .tiff, .image]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            model.imageURL = url
            model.loadImage(from: url)
        }
    }

    private func browseForOutputDir() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Select"
        if panel.runModal() == .OK, let url = panel.url {
            model.outputDir = url.path
        }
    }

    private func recalcIfLoaded() {
        if model.loadedImage != nil {
            let selectAll = model.selectedCount == model.selectedSprites.count
            model.recalculateSelection(selectAll: selectAll)
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        provider.loadItem(forTypeIdentifier: "public.file-url", options: nil) { data, _ in
            guard let data = data as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
            let ext = url.pathExtension.lowercased()
            guard ["png", "jpg", "jpeg", "bmp", "tga", "tiff"].contains(ext) else { return }
            DispatchQueue.main.async {
                model.imageURL = url
                model.loadImage(from: url)
            }
        }
        return true
    }
}

// MARK: - Labeled Int Field

struct LabeledIntField: View {
    let label: String
    @Binding var value: Int
    var help: String = ""
    var onChanged: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(label)
                .frame(width: 70, alignment: .leading)
            TextField("", value: $value, format: .number)
                .textFieldStyle(.roundedBorder)
                .onChange(of: value) { _ in
                    if value < 0 { value = 0 }
                    onChanged?()
                }
        }
        .help(help)
    }
}

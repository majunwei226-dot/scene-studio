import SwiftUI
import UniformTypeIdentifiers
import ImageIO

struct ProductPhoto {
    let data: Data
    let preview: NSImage
}

struct UploadArea: View {
    let photo: ProductPhoto?
    let onChange: (ProductPhoto?) -> Void
    @ViewState private var targeted = false
    @ViewState private var hover = false

    var body: some View {
        Button(action: choose) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(targeted || hover ? Color.track : Color.subtle)
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(targeted || hover ? Color.accentBlue : Color.line,
                                  style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                if let photo {
                    Image(nsImage: photo.preview).resizable().scaledToFit().padding(8)
                    Text("换一张").font(.system(size: 12))
                        .padding(8).surface(raised: true)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing).padding(8)
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "photo.badge.plus").font(.system(size: 21, weight: .medium))
                            .frame(width: 48, height: 48)
                            .background(Circle().fill(Color.selected.gradient))
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.1)))
                            .padding(.bottom, 8)
                        Text("点击上传或拖入商品图片").fontWeight(.medium)
                        Text("支持 JPG、PNG、WebP 等格式").font(.system(size: 12)).foregroundStyle(Color.mutedInk)
                    }
                }
            }.contentShape(Rectangle())
        }
        .buttonStyle(.plain).onHover { hover = $0 }
        .onDrop(of: [.fileURL, .image], isTargeted: $targeted) { providers in
            guard let provider = providers.first else { return false }
            let isFile = provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier)
            provider.loadDataRepresentation(forTypeIdentifier: isFile ? UTType.fileURL.identifier : UTType.image.identifier) { data, _ in
                let original = data.flatMap { bytes -> Data? in
                    if isFile {
                        guard let url = URL(dataRepresentation: bytes, relativeTo: nil), url.isFileURL else { return nil }
                        return try? Data(contentsOf: url)
                    }
                    return bytes
                }
                let preview = Self.thumbnail(original)
                DispatchQueue.main.async { onChange(preview) }
            }
            return true
        }
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.canChooseDirectories = false
        panel.prompt = "选择图片"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        onChange(Self.thumbnail(try? Data(contentsOf: url)))
    }

    private static func thumbnail(_ data: Data?) -> ProductPhoto? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600
        ]
        guard let data, let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return ProductPhoto(data: data, preview: NSImage(cgImage: image, size: .zero))
    }
}

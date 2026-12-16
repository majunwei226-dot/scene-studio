import SwiftUI
import UniformTypeIdentifiers
import ImageIO

struct UploadArea: View {
    let photo: NSImage?
    let onChange: (NSImage?) -> Void
    @ViewState private var targeted = false
    @ViewState private var hover = false

    var body: some View {
        Button(action: choose) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.subtle.opacity(targeted || hover ? 1 : 0.46))
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color.mutedInk.opacity(targeted ? 1 : 0.42),
                                  style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                if let photo {
                    Image(nsImage: photo).resizable().scaledToFit().padding(8)
                    Text("换一张").font(.system(size: 12))
                        .padding(8).surface(raised: true)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing).padding(8)
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "photo.badge.plus").font(.system(size: 26, weight: .light))
                        Text("点击上传或拖入商品图片").fontWeight(.medium)
                        Text("支持 JPG、PNG、HEIC 等格式").font(.system(size: 12)).foregroundStyle(Color.mutedInk)
                    }
                }
            }.contentShape(Rectangle())
        }
        .buttonStyle(.plain).onHover { hover = $0 }
        .onDrop(of: [.fileURL, .image], isTargeted: $targeted) { providers in
            guard let provider = providers.first else { return false }
            let isFile = provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier)
            provider.loadDataRepresentation(forTypeIdentifier: isFile ? UTType.fileURL.identifier : UTType.image.identifier) { data, _ in
                let source = data.flatMap { bytes -> CGImageSource? in
                    if isFile {
                        guard let url = URL(dataRepresentation: bytes, relativeTo: nil), url.isFileURL else { return nil }
                        return CGImageSourceCreateWithURL(url as CFURL, nil)
                    }
                    return CGImageSourceCreateWithData(bytes as CFData, nil)
                }
                let preview = Self.thumbnail(source)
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
        onChange(Self.thumbnail(CGImageSourceCreateWithURL(url as CFURL, nil)))
    }

    private static func thumbnail(_ source: CGImageSource?) -> NSImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600
        ]
        guard let source, let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return NSImage(cgImage: image, size: .zero)
    }
}

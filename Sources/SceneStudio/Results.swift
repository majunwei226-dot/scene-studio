import SwiftUI

struct ResultImage: Identifiable {
    let id = UUID()
    let image: NSImage
    let payload: ImagePayload

    func save() throws {
        let directory = try FileManager.default.url(for: .downloadsDirectory, in: .userDomainMask,
                                                    appropriateFor: nil, create: true)
        let filename = "商品场景图-" + UUID().uuidString.prefix(8) + "." + payload.ext
        try payload.data.write(to: directory.appendingPathComponent(filename), options: .withoutOverwriting)
    }
}

struct Results: View {
    let phase: Phase
    let step: String
    let error: String
    let ratio: String
    let expected: Int
    let images: [ResultImage]
    @ViewState private var preview: ResultImage?
    @ViewState private var saved: Set<UUID> = []
    @ViewState private var saveError: String?

    private var aspect: CGFloat {
        let parts = ratio.split(separator: ":").compactMap { Double($0) }
        return parts[0] / parts[1]
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                Text("生成结果").font(.system(size: 17, weight: .semibold))
                HStack(spacing: 6) {
                    Circle().frame(width: 6, height: 6)
                    Text(phase == .working ? "生成中 · " + step : phase.rawValue)
                        .font(.system(size: 12, weight: .medium)).lineLimit(1)
                }
                .foregroundStyle(phase == .failed ? Color.errorInk : (phase == .idle ? .mutedInk : .ink))
                .padding(.horizontal, 10).frame(height: 24)
                .background(Color.subtle, in: Capsule())
                Spacer()
                if phase == .working || !images.isEmpty {
                    Text("\(ratio)  ·  \(phase == .working ? expected : images.count) 张")
                        .font(.system(size: 13)).foregroundStyle(Color.mutedInk)
                }
            }
            if !error.isEmpty {
                ScrollView {
                    Text(error).textSelection(.enabled).foregroundStyle(Color.errorInk)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                }.frame(maxHeight: 144).surface()
            }
            if phase == .working || !images.isEmpty {
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 2), spacing: 16) {
                        ForEach(images) { item in
                            VStack(spacing: 0) {
                                Button { preview = item } label: {
                                    Color.subtle.aspectRatio(aspect, contentMode: .fit)
                                        .overlay { Image(nsImage: item.image).resizable().scaledToFit() }
                                        .contentShape(Rectangle())
                                }.buttonStyle(.plain).help("查看大图")
                                HStack {
                                    Button { preview = item } label: {
                                        Label("查看大图", systemImage: "arrow.up.left.and.arrow.down.right")
                                    }.buttonStyle(.plain)
                                    Spacer()
                                    downloadButton(item)
                                }.padding(8)
                            }.clipShape(RoundedRectangle(cornerRadius: 10)).surface()
                        }
                        if phase == .working {
                            ForEach(images.count..<max(images.count, expected), id: \.self) { _ in
                                Skeleton().aspectRatio(aspect, contentMode: .fit)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }
                }
            } else {
                VStack(spacing: 8) {
                    EmptyArtwork().padding(.bottom, 8)
                    Text("暂无生成结果").font(.system(size: 16, weight: .semibold))
                    Text(phase == .failed ? "请检查上方提示后重试" : "上传商品图片后，点击「生成」查看效果")
                        .foregroundStyle(Color.mutedInk)
                }
                .padding(.bottom, 48)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .surface()
            }
        }
        .sheet(item: $preview) { item in
            VStack(spacing: 16) {
                HStack {
                    Text("图片预览").fontWeight(.semibold)
                    Spacer()
                    downloadButton(item)
                    Button { preview = nil } label: { Image(systemName: "xmark").frame(width: 36) }
                        .buttonStyle(StudioButton()).keyboardShortcut(.cancelAction)
                }
                Image(nsImage: item.image).resizable().scaledToFit()
                    .frame(width: 880, height: min(680, (NSScreen.main?.visibleFrame.height ?? 800) - 208))
            }.padding(24).background(Color.panel)
            .alert("下载失败", isPresented: showingError) { Button("确定") { saveError = nil } }
                message: { Text(saveError ?? "") }
        }
        .alert("下载失败", isPresented: showingError) { Button("确定") { saveError = nil } }
            message: { Text(saveError ?? "") }
    }

    private var showingError: Binding<Bool> {
        Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })
    }

    private func downloadButton(_ item: ResultImage) -> some View {
        Button {
            do { try item.save(); saved.insert(item.id) }
            catch { saveError = error.localizedDescription }
        } label: {
            Label(saved.contains(item.id) ? "已下载" : "下载",
                  systemImage: saved.contains(item.id) ? "checkmark" : "arrow.down.to.line")
                .padding(.horizontal, 12)
        }.buttonStyle(StudioButton()).help("保存到下载文件夹")
    }
}

private struct Skeleton: View {
    @ViewState private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        Color.mutedInk.opacity(pulse ? 0.09 : 0.2)
            .onAppear {
                if !reduceMotion {
                    withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) { pulse = true }
                }
            }
    }
}

private struct EmptyArtwork: View {
    var body: some View {
        ZStack {
            Canvas { context, _ in
                for x in stride(from: 8, through: 232, by: 16) {
                    for y in stride(from: 8, through: 120, by: 16) {
                        let r = hypot(Double(x-120)/120, Double(y-64)/72)
                        context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2, height: 2)),
                                     with: .color(.mutedInk.opacity(max(0, 1-r)*0.45)))
                    }
                }
            }
            ForEach([-1, 1], id: \.self) { direction in
                Color.clear.frame(width: 72, height: 80)
                    .surface(.subtle, raised: true)
                    .rotationEffect(.degrees(Double(direction)*15))
                    .offset(x: CGFloat(direction)*22, y: 4)
            }
            Image(systemName: "photo")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Color.mutedInk)
                .frame(width: 80, height: 80).surface(raised: true)
            Image(systemName: "sparkles").font(.system(size: 22))
                .foregroundStyle(Color.ink)
                .padding(3).background(Color.panel, in: Circle()).offset(x: 42, y: -38)
        }.frame(width: 240, height: 128).accessibilityHidden(true)
    }
}

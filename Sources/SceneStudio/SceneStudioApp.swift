import SwiftUI

@main
struct SceneStudioApp: App {
    var body: some Scene {
        Window("商品场景图", id: "main") {
            StudioView()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1200, height: 800)
    }
}

enum Phase: String {
    case idle = "待生成", working = "生成中", done = "完成", failed = "失败"
}

enum SceneKind: String, CaseIterable {
    case both = "两种都要", product = "纯商品展示场景", interaction = "人机交互场景"


}

struct StudioView: View {
    @ViewState private var showSettings = false
    @ViewState private var photo: ProductPhoto?
    @ViewState private var ratio = "1:1"
    @ViewState private var kind = SceneKind.both
    @ViewState private var count = 2
    @ViewState private var notes = ""
    @ViewState private var phase = Phase.idle
    @ViewState private var error = ""
    @ViewState private var images = [ResultImage]()
    @ViewState private var step = ""
    @ViewState private var resultRatio = "1:1"
    @ViewState private var expected = 0
    @ViewState private var job: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "square.3.layers.3d")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(Color.onAction)
                    .frame(width: 32, height: 32)
                    .background(Color.action, in: RoundedRectangle(cornerRadius: 10))
                Text("商品场景图").font(.system(size: 18, weight: .semibold))
                Spacer()
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape").font(.system(size: 17)).frame(width: 36)
                }
                .buttonStyle(StudioButton()).help("设置").accessibilityLabel("设置")
                .keyboardShortcut(",", modifiers: .command)
            }
            .padding(.leading, 96).padding(.trailing, 24)
            .frame(height: 64)
            .background(WindowDragGestureArea())
            Rectangle().fill(Color.line).frame(height: 1)
            HStack(alignment: .top, spacing: 24) {
                controls.frame(width: 352)
                Results(phase: phase, step: step, error: error, ratio: resultRatio, expected: expected, images: images)
            }
            .padding(24)
        }
        .frame(minWidth: 1100, minHeight: 720)
        .background(Color.page)
        .ignoresSafeArea(.container, edges: .top)
        .font(.system(size: 14)).foregroundStyle(Color.ink)
        .sheet(isPresented: $showSettings) { SettingsSheet() }
        .onDisappear { job?.cancel(); if phase == .working { phase = .idle } }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "slider.horizontal.3")
                Text("生成设置")
            }.font(.system(size: 17, weight: .semibold))
            UploadArea(photo: photo, onChange: changeImage)
                .frame(minHeight: 112, idealHeight: 144, maxHeight: 208)
            FieldGroup("图片尺寸") {
                ChoiceMenu(values: ["1:1","3:4","4:3","2:3","3:2","16:9","9:16"],
                           selection: $ratio, icon: "aspectratio")
            }
            FieldGroup("场景类型") {
                ChoiceMenu(values: SceneKind.allCases.map(\.rawValue),
                           selection: Binding(get: { kind.rawValue }, set: { kind = SceneKind(rawValue: $0) ?? .both }),
                           icon: "square.grid.2x2")
            }
            FieldGroup("生成数量") {
                HStack(spacing: 4) {
                    ForEach(1...4, id: \.self) { n in
                        Button { count = n } label: {
                            Text(String(n)).fontWeight(count == n ? .semibold : .regular)
                                .foregroundStyle(count == n ? Color.ink : .mutedInk)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(RoundedRectangle(cornerRadius: 8)
                                    .fill(count == n ? Color.panel : .clear)
                                    .shadow(color: .black.opacity(0.1), radius: 1.5, y: 1))
                                .contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityAddTraits(count == n ? .isSelected : [])
                    }
                }.padding(4).frame(height: 36).background(Color.subtle, in: RoundedRectangle(cornerRadius: 10))
            }
            FieldGroup("补充要求", optional: true) {
                ZStack(alignment: .topLeading) {
                    if notes.isEmpty {
                        Text("比如：北欧风、暖色调").foregroundStyle(Color.mutedInk)
                            .padding(.leading, 13).padding(.top, 10).allowsHitTesting(false)
                    }
                    TextEditor(text: $notes).scrollContentBackground(.hidden)
                        .font(.system(size: 14)).padding(8).accessibilityLabel("补充要求")
                }
                .frame(minHeight: 72, maxHeight: .infinity)
                .surface()
            }
            Button(action: generate) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                    Text(phase == .working ? "生成中…" : "生成")
                }.frame(maxWidth: .infinity)
            }.buttonStyle(StudioButton(primary: true))
        }
        .disabled(phase == .working)
        .padding(24).surface(raised: true)
    }

    private func changeImage(_ image: ProductPhoto?) {
        guard phase != .working else { return }
        images = []
        photo = image
        error = image == nil ? "无法读取图片，请换一张图片" : ""
        phase = image == nil ? .failed : .idle
    }

    private func generate() {
        guard let photo else {
            error = "请先上传商品图片"
            phase = .failed
            return
        }
        images = []
        error = ""
        resultRatio = ratio
        expected = count
        phase = .working
        step = "读取设置"
        job = Task { @MainActor in
            do {
                let client = try DifyClient()
                let urls = try await client.generate(data: photo.data, ratio: ratio, scene: kind.rawValue,
                                                     count: count, notes: notes) { step = $0 }
                expected = urls.count
                var failures = [String]()
                for (index, url) in urls.enumerated() {
                    try Task.checkCancellation()
                    step = "加载图片 \(index + 1)/\(urls.count)"
                    do {
                        let payload = try await client.download(url)
                        guard let image = NSImage(data: payload.data), image.isValid else {
                            throw StudioError("无法解码返回的图片")
                        }
                        images.append(ResultImage(image: image, payload: payload))
                    } catch {
                        failures.append(error.localizedDescription)
                    }
                }
                try Task.checkCancellation()
                if !failures.isEmpty { throw StudioError(failures.joined(separator: "\n")) }
                phase = .done
            } catch {
                guard !Task.isCancelled else { return }
                self.error = error.localizedDescription
                phase = .failed
            }
        }
    }

}

private struct WindowDragGestureArea: NSViewRepresentable {
    class DragView: NSView {
        override var mouseDownCanMoveWindow: Bool { true }
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
    }
    func makeNSView(context: Context) -> DragView { DragView() }
    func updateNSView(_ view: DragView, context: Context) {}
}

struct FieldGroup<Content: View>: View {
    let title: String
    let optional: Bool
    let content: Content
    init(_ title: String, optional: Bool = false, @ViewBuilder content: () -> Content) {
        self.title = title
        self.optional = optional
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(title).fontWeight(.medium)
                if optional { Text("选填").font(.system(size: 12)).foregroundStyle(Color.mutedInk) }
            }
            content
        }
    }
}

private struct ChoiceMenu: View {
    let values: [String]
    @Binding var selection: String
    let icon: String
    @ViewState private var hover = false

    var body: some View {
        Menu {
            Picker("", selection: $selection) {
                ForEach(values, id: \.self) { Text($0).tag($0) }
            }.pickerStyle(.inline).labelsHidden()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon).frame(width: 16).foregroundStyle(Color.mutedInk)
                Text(selection)
                Spacer()
                Image(systemName: "chevron.down").font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.mutedInk)
            }.padding(.horizontal, 12).frame(height: 36).contentShape(Rectangle())
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
        .surface(hover ? .subtle : .panel).onHover { hover = $0 }
    }
}

import SwiftUI

@main
struct SceneStudioApp: App {
    var body: some Scene {
        Window("商品场景图", id: "main") {
            StudioView()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1344, height: 848)
    }
}

enum Phase: String {
    case idle = "待生成", working = "生成中", done = "完成", failed = "失败"
}

enum SceneKind: String, CaseIterable {
    case both = "两种都要", product = "纯商品展示场景", interaction = "人机交互场景"

    var label: String {
        switch self {
        case .both: return "两种都要"
        case .product: return "纯商品展示"
        case .interaction: return "人机交互"
        }
    }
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

    @ViewState private var page: StudioPage = .create
    @ViewState private var collapsed = false
    @AppStorage("followSystemAppearance") private var followSystem = false
    @ViewState private var selectedStyle: Int?

    var body: some View {
        HStack(spacing: 0) {
            NavigationRail(page: $page, collapsed: $collapsed, followSystem: $followSystem,
                           showSettings: $showSettings, working: phase == .working)
            controls.frame(width: 352).padding(.leading, 16).padding(.vertical, 16)
            ZStack(alignment: .topTrailing) {
                if page == .results {
                    Results(phase: phase, step: step, error: error, ratio: resultRatio,
                            expected: expected, images: images)
                        .padding(24).padding(.top, 32)
                } else {
                    InspirationWall(page: page, kind: kind, selected: selectedStyle) { style in
                        guard phase != .working else { page = .results; return }
                        if selectedStyle == style.id && notes == style.prompt {
                            notes = ""
                            selectedStyle = nil
                        } else {
                            selectedStyle = style.id
                            notes = style.prompt
                            kind = style.kind
                        }
                    }
                }
                HStack(spacing: 8) {
                    if page != .create {
                        Button { page = .create } label: {
                            Image(systemName: "xmark").frame(width: 36)
                        }.buttonStyle(StudioButton()).help("返回创作")
                    }
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape").font(.system(size: 17)).frame(width: 36)
                    }.buttonStyle(StudioButton()).help("设置").accessibilityLabel("设置")
                        .keyboardShortcut(",", modifiers: .command)
                }.padding(16)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 1100, minHeight: 720)
        .background(Color.page)
        .overlay(alignment: .top) { WindowDragGestureArea().frame(height: 14) }
        .ignoresSafeArea(.container, edges: .top)
        .font(.system(size: 14)).foregroundStyle(Color.ink)
        .sheet(isPresented: $showSettings) { SettingsSheet() }
        .preferredColorScheme(followSystem ? nil : .dark)
        .onDisappear { job?.cancel(); if phase == .working { phase = .idle } }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 4) {
                ForEach(SceneKind.allCases, id: \.self) { value in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) { kind = value }
                    } label: {
                        Text(value.label).font(.system(size: 13, weight: .medium))
                            .frame(maxWidth: .infinity).frame(height: 36)
                            .background(kind == value ? Color.selected : .clear, in: RoundedRectangle(cornerRadius: 10))
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain).help(value.rawValue)
                }
            }.padding(4).background(Color.track, in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("商品图片").fontWeight(.medium)
                    Spacer()
                    if photo != nil {
                        Button("移除") { photo = nil }.buttonStyle(.plain).foregroundStyle(Color.mutedInk)
                    }
                }
                UploadArea(photo: photo, onChange: changeImage)
                    .frame(minHeight: 156, idealHeight: 208, maxHeight: 296)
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
                .frame(minHeight: 80, maxHeight: .infinity)
                .background(Color.subtle, in: RoundedRectangle(cornerRadius: 14))
            }
            HStack(spacing: 16) {
                FieldGroup("图片尺寸") {
                    ChoiceMenu(values: ["1:1","3:4","4:3","2:3","3:2","16:9","9:16"],
                               selection: $ratio, icon: "aspectratio")
                }
                FieldGroup("生成数量") {
                    ChoiceMenu(values: ["1 张", "2 张", "3 张", "4 张"],
                               selection: Binding(get: { "\(count) 张" }, set: { count = Int($0.prefix(1)) ?? 2 }),
                               icon: "square.stack")
                }
            }
            VStack(spacing: 16) {
                HStack(spacing: 8) {
                    Image(systemName: "cube")
                    Text("Dify Chatflow").fontWeight(.medium)
                    Image(systemName: "sparkle").foregroundStyle(Color.accentBlue)
                    Spacer()
                    Text(phase == .working ? step : "商品场景图").foregroundStyle(Color.mutedInk).lineLimit(1)
                }.font(.system(size: 13)).padding(.horizontal, 4)
                Button(action: generate) {
                    HStack(spacing: 8) {
                        Text(phase == .working ? "生成中…" : "生成").font(.system(size: 16, weight: .semibold))
                        Image(systemName: "sparkles")
                    }
                    .frame(maxWidth: .infinity).frame(height: 52)
                    .foregroundStyle(photo == nil ? Color.mutedInk : .black)
                    .background(photo == nil ? AnyShapeStyle(Color.subtle) :
                        AnyShapeStyle(LinearGradient(colors: [.cyan, Color(red: 0.4, green: 0.95, blue: 0.86)],
                                                     startPoint: .leading, endPoint: .trailing)),
                                in: RoundedRectangle(cornerRadius: 16))
                    .contentShape(Rectangle())
                }.buttonStyle(.plain).disabled(photo == nil)
            }
        }
        .disabled(phase == .working)
        .padding(16)
        .background(Color.panel, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Color.line, lineWidth: 0.5).allowsHitTesting(false))
    }

    private func changeImage(_ image: ProductPhoto?) {
        guard phase != .working else { return }
        if image == nil { page = .results }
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
        page = .results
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
        .surface(hover ? .track : .subtle, border: .clear).onHover { hover = $0 }
    }
}

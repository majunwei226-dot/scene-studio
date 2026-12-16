import SwiftUI

enum StudioPage: String, CaseIterable {
    case create = "创作", explore = "灵感库", results = "生成结果", favorites = "我的收藏"
    var icon: RailSymbol {
        switch self {
        case .create: return .home
        case .explore: return .compass
        case .results: return .tools
        case .favorites: return .heart
        }
    }
}

struct SpaceBadge: View {
    let name: String

    var body: some View {
        Text(name == "个人空间" || name.isEmpty ? "艺" : String(name.prefix(1)))
            .font(.system(size: 11, weight: .medium))
            .frame(width: 20, height: 20).foregroundStyle(.white)
            .background(LinearGradient(colors: [Color(red: 0.7, green: 0.5, blue: 1),
                                                Color(red: 0.44, green: 0.34, blue: 1)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 5))
    }
}

struct NavigationRail: View {
    @AppStorage("spaceName") private var spaceName = "个人空间"
    @Binding var page: StudioPage
    @Binding var collapsed: Bool
    @Binding var followSystem: Bool
    private static let mascot: NSImage = {
        guard let url = Bundle.main.url(forResource: "Mascot", withExtension: "png"),
              let image = NSImage(contentsOf: url) else { return NSApp.applicationIconImage }
        return image
    }()

    let working: Bool
    @ViewState private var hover = ""

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                if !collapsed {
                    Image(nsImage: Self.mascot).resizable().interpolation(.high).scaledToFit()
                        .frame(width: 40, height: 40).accessibilityLabel("蓝色毛绒标志")
                    Text("SceneStudio").font(.system(size: 17, weight: .heavy)).italic()
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                }
                Button { withAnimation(.easeInOut(duration: 0.18)) { collapsed.toggle() } } label: {
                    Image(systemName: "sidebar.left").font(.system(size: 16)).frame(width: 24, height: 32)
                }.buttonStyle(.plain).foregroundStyle(Color.mutedInk).help("切换侧栏")
            }.padding(.horizontal, 2).padding(.bottom, 16)
            Menu {
                Toggle("跟随系统外观", isOn: $followSystem)
            } label: {
                HStack(spacing: 10) {
                    SpaceBadge(name: spaceName)
                    if !collapsed {
                        Text(spaceName).font(.system(size: 13, weight: .medium)).lineLimit(1)
                        Spacer()
                        Image(systemName: "arrow.left.arrow.right").font(.system(size: 11, weight: .medium)).foregroundStyle(Color.mutedInk)
                    }
                }.padding(.horizontal, 8).frame(height: 32).contentShape(Rectangle())
            }.menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
                .surface(.clear).help(spaceName).padding(.bottom, 8)
            ForEach(StudioPage.allCases, id: \.self) { item in
                row(item.rawValue, item.icon, selected: page == item,
                    active: item == .results && working) { page = item }
            }
            Divider().padding(.vertical, 8)
            row("下载文件夹", .folder) {
                if let folder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first {
                    NSWorkspace.shared.open(folder)
                }
            }
            Spacer()
        }
        .padding(.horizontal, 12).padding(.bottom, 16).padding(.top, 42)
        .frame(width: collapsed ? 72 : 208)
        .background(Color.rail)
    }

    private func row(_ text: String, _ icon: RailSymbol, selected: Bool = false, active: Bool = false,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                RailIcon(symbol: icon)
                if !collapsed {
                    Text(text).font(.system(size: 13, weight: .medium))
                    Spacer()
                    if active { Circle().fill(Color.accentBlue).frame(width: 7, height: 7) }
                }
            }.padding(.horizontal, 8).frame(height: 32)
                .background(selected || hover == text ? Color.track : .clear, in: RoundedRectangle(cornerRadius: 8))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(text).help(text).onHover { hover = $0 ? text : "" }
    }
}

struct SceneStyle: Identifiable {
    let id: Int
    let title: String
    let prompt: String
    let kind: SceneKind
    let photo: NSImage

    static let library: [SceneStyle] = {
        guard let url = Bundle.main.url(forResource: "Scenes", withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let sheet = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return [] }
        let captions: [(String, String, SceneKind)] = [
            ("暖阳光影", "商品置于暖色砂岩台面，橙子切片点缀，棕榈叶投下清晰斜影，午后阳光突出商品质感。", .product),
            ("晴空人像", "晴朗蓝天下，一位年轻女性手持商品靠近脸颊，轻松自然地微笑。近景构图，清透阳光，保留商品原貌。", .interaction),
            ("动感悬浮", "商品悬浮于赤橙色背景，周围漂浮碎石，低角度拍摄，强烈侧光勾勒轮廓，运动广告风。", .product),
            ("柔雾花境", "柔粉色丝绸衬底，散落粉色花瓣，柔和漫射光，细腻轻盈的棚拍质感。", .product),
            ("冷光棚拍", "深蓝渐变背景与镜面台面，银蓝色轮廓光，干净的正面构图，突出材质细节。", .product),
            ("午后咖啡馆", "暖阳洒入木质咖啡馆，窗边一双手自然使用商品，手部特写，背景浅景深，真实生活感。", .interaction),
            ("林间晨露", "商品放在长有青苔的石头上，绿色树叶和清晨露珠环绕，光线透过树林形成细碎光斑。", .product),
            ("街头日常", "穿米白色亚麻衬衫的模特手持商品漫步在阳光下的街头，聚焦手部与商品，时尚杂志摄影。", .interaction),
            ("清凉水花", "水蓝色泳池背景，商品周围飞溅晶莹水花，柠檬与西柚点缀，明亮清新的夏日广告。", .product)
        ]
        let side = sheet.width / 3
        return captions.enumerated().compactMap { index, caption in
            let rect = CGRect(x: index % 3 * side + 2, y: index / 3 * side + 2, width: side - 4, height: side - 4)
            guard let photo = sheet.cropping(to: rect) else { return nil }
            return SceneStyle(id: index, title: caption.0, prompt: caption.1, kind: caption.2,
                              photo: NSImage(cgImage: photo, size: .zero))
        }
    }()
}

struct InspirationWall: View {
    let page: StudioPage
    let kind: SceneKind
    let selected: Int?
    let apply: (SceneStyle) -> Void
    @AppStorage("favoriteStyles") private var favorites = ""
    @ViewState private var hovered: Int?

    private var liked: Set<Int> { Set(favorites.split(separator: ",").compactMap { Int($0) }) }
    private var styles: [SceneStyle] {
        let items = SceneStyle.library
        if page == .favorites { return items.filter { liked.contains($0.id) } }
        if page == .explore { return items }
        let order = kind == .interaction ? [1,5,7,0,2,3,4,6,8] : [0,4,1,2,6,5,3,7,8]
        return order.compactMap { id in items.first { $0.id == id } }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if page == .create, let feature = styles.first {
                    Button { apply(feature) } label: {
                        Image(nsImage: feature.photo).resizable().scaledToFill()
                            .frame(width: 336, height: 192)
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                    }.buttonStyle(.plain).help("套用「\(feature.title)」")
                    Text("商品场景图").font(.system(size: 24, weight: .semibold)).padding(.top, 16)
                    Text("上传商品图片，选择下方灵感示例，或写下你的场景要求。")
                        .foregroundStyle(Color.mutedInk).padding(.top, 8)
                } else {
                    Text(page.rawValue).font(.system(size: 24, weight: .semibold))
                    Text(page == .favorites ? "点击收藏的示例套用场景" : "点击示例套用场景，点击爱心收藏")
                        .foregroundStyle(Color.mutedInk).padding(.top, 8)
                }
                if styles.isEmpty {
                    Label("还没有收藏的灵感", systemImage: "heart").foregroundStyle(Color.mutedInk).padding(.top, 96)
                } else {
                    let entries = Array(styles.dropFirst(page == .create ? 1 : 0))
                    HStack(alignment: .top, spacing: 8) {
                        ForEach(0..<3, id: \.self) { column in
                            VStack(spacing: 8) {
                                ForEach(Array(entries.enumerated()).filter { $0.offset % 3 == column }, id: \.element.id) { offset, style in
                                    tile(style, aspect: [1.35, 0.85, 1.1, 0.85, 1.35, 0.9][offset % 6])
                                }
                            }.frame(maxWidth: .infinity)
                        }
                    }.padding(.top, 40)
                }
            }.frame(maxWidth: .infinity).padding(.horizontal, 24).padding(.top, 60).padding(.bottom, 32)
        }.scrollIndicators(.hidden).id(page)
    }

    private func tile(_ style: SceneStyle, aspect: CGFloat) -> some View {
        let focused = hovered == style.id || selected == style.id
        return Color.clear.aspectRatio(aspect, contentMode: .fit)
            .overlay {
                Button { apply(style) } label: {
                    GeometryReader { proxy in
                        Image(nsImage: style.photo).resizable().scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .scaleEffect(hovered == style.id ? 1.04 : 1)
                    }
                    .overlay(alignment: .bottomLeading) {
                        if focused {
                            Text(selected == style.id ? "✓ 已套用" : style.title + "  ↗")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white).padding(12).frame(maxWidth: .infinity, alignment: .leading)
                                .background(LinearGradient(colors: [.clear, .black.opacity(0.72)], startPoint: .top, endPoint: .bottom))
                        }
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel("套用" + style.title)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(selected == style.id ? Color.accentBlue : .clear, lineWidth: 2).allowsHitTesting(false))
            .overlay(alignment: .topTrailing) {
                if focused || liked.contains(style.id) {
                    Button {
                        var ids = liked
                        if !ids.insert(style.id).inserted { ids.remove(style.id) }
                        favorites = ids.sorted().map(String.init).joined(separator: ",")
                    } label: {
                        Image(systemName: liked.contains(style.id) ? "heart.fill" : "heart")
                            .foregroundStyle(.white).frame(width: 30, height: 30)
                            .background(.black.opacity(0.4), in: Circle())
                    }.buttonStyle(.plain).padding(8).help("切换收藏")
                }
            }
            .onHover { hovered = $0 ? style.id : nil }
            .animation(.easeOut(duration: 0.2), value: hovered)
    }
}

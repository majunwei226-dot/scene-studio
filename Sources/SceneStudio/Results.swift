import SwiftUI

struct PreviewBatch {
    let photo: NSImage
    let ratio: String
    let kind: SceneKind
    let count: Int

    var aspect: CGFloat {
        let parts = ratio.split(separator: ":").compactMap { Double($0) }
        return parts[0] / parts[1]
    }
}

struct Results: View {
    let phase: Phase
    let batch: PreviewBatch?

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                Text("生成结果").font(.system(size: 17, weight: .semibold))
                HStack(spacing: 6) {
                    Circle().frame(width: 6, height: 6)
                    Text(phase.rawValue).font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(phase == .failed ? Color.errorInk : (phase == .idle ? .mutedInk : .ink))
                .padding(.horizontal, 10).frame(height: 24)
                .background(Color.subtle, in: Capsule())
                Spacer()
                if let batch {
                    Text("模拟预览  ·  \(batch.ratio)  ·  \(batch.count) 张")
                        .font(.system(size: 13)).foregroundStyle(Color.mutedInk)
                }
            }
            if let batch {
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 2), spacing: 16) {
                        ForEach(0..<batch.count, id: \.self) { index in
                            Color.clear.aspectRatio(batch.aspect, contentMode: .fit)
                                .overlay {
                                    if phase == .working {
                                        Skeleton()
                                    } else {
                                        ZStack(alignment: .bottomLeading) {
                                            Color.subtle
                                            Image(nsImage: batch.photo).resizable().scaledToFit()
                                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                            Text(batch.kind.title(at: index))
                                                .font(.system(size: 12, weight: .medium))
                                                .padding(.horizontal, 8).padding(.vertical, 6)
                                                .surface().padding(12)
                                        }
                                    }
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .surface()
                        }
                    }
                }.id(phase)
            } else {
                VStack(spacing: 8) {
                    EmptyArtwork().padding(.bottom, 8)
                    Text("暂无生成结果").font(.system(size: 16, weight: .semibold))
                    Text("上传商品图片后，点击「生成」查看效果").foregroundStyle(Color.mutedInk)
                }
                .padding(.bottom, 48)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .surface()
            }
        }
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

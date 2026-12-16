import SwiftUI
import Security

struct Credentials: Codable, Equatable {
    var address = "https://api.dify.ai/v1"
    var key = ""

    private static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "local.junwei.SceneStudio",
        kSecAttrAccount as String: "Dify"
    ]
    enum StorageError: Error { case failed }

    static func read() throws -> Credentials {
        var request = query
        request[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return Credentials() }
        guard status == errSecSuccess, let data = result as? Data else { throw StorageError.failed }
        return try JSONDecoder().decode(Credentials.self, from: data)
    }

    func save() throws {
        let data = try JSONEncoder().encode(self)
        let values = [kSecValueData as String: data]
        var status = SecItemUpdate(Self.query as CFDictionary, values as CFDictionary)
        if status == errSecItemNotFound {
            var record = Self.query
            record[kSecValueData as String] = data
            status = SecItemAdd(record as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw StorageError.failed }
    }
}

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ViewState private var credentials = Credentials()
    @ViewState private var message = ""
    @AppStorage("spaceName") private var spaceName = SidebarTitle.standard
    @AppStorage("followSystemAppearance") private var followSystem = false
    @ViewState private var draftFollowSystem = false
    @ViewState private var draftName = ""
    @ViewState private var original: Credentials?

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("设置").font(.system(size: 18, weight: .semibold))
            FieldGroup("侧栏副标题") {
                TextField(SidebarTitle.standard, text: $draftName)
                    .textFieldStyle(.plain).accessibilityLabel("侧栏副标题")
                    .padding(.horizontal, 12).frame(height: 36).surface()
            }
            Toggle("跟随系统外观", isOn: $draftFollowSystem).toggleStyle(.switch)
            FieldGroup("API 地址") {
                TextField("https://api.dify.ai/v1", text: $credentials.address)
                    .textFieldStyle(.plain).padding(.horizontal, 12).frame(height: 36).surface()
            }
            .disabled(original == nil)
            FieldGroup("API 密钥") {
                SecureField("输入 API 密钥", text: $credentials.key)
                    .textFieldStyle(.plain).padding(.horizontal, 12).frame(height: 36).surface()
                Label("地址和密钥仅保存在 Mac 钥匙串中", systemImage: "lock")
                    .font(.system(size: 12)).foregroundStyle(Color.mutedInk)
            }
            .disabled(original == nil)
            if !message.isEmpty { Text(message).foregroundStyle(Color.errorInk) }
            HStack(spacing: 8) {
                Spacer()
                Button { dismiss() } label: { Text("取消").padding(.horizontal, 16) }
                    .buttonStyle(StudioButton()).keyboardShortcut(.cancelAction)
                Button(action: save) { Text("保存") }
                    .buttonStyle(StudioButton(primary: true))
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24).frame(width: 440).background(Color.panel)
        .font(.system(size: 14)).foregroundStyle(Color.ink)
        .onAppear {
            draftName = SidebarTitle.resolve(spaceName)
            draftFollowSystem = followSystem
            do {
                credentials = try Credentials.read()
                original = credentials
            } catch { message = "无法读取钥匙串，仍可修改侧栏副标题和外观" }
        }
    }

    private func save() {
        if let original, original != credentials {
            guard saveCredentials() else { return }
        }
        spaceName = SidebarTitle.resolve(draftName)
        followSystem = draftFollowSystem
        dismiss()
    }

    private func saveCredentials() -> Bool {
        credentials.address = credentials.address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: credentials.address), url.host != nil,
              ["http", "https"].contains(url.scheme?.lowercased() ?? "") else {
            message = "请输入有效的 API 地址"
            return false
        }
        do {
            try credentials.save()
            return true
        } catch {
            message = "保存失败，请检查钥匙串访问权限"
            return false
        }
    }
}

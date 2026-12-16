import Foundation
import ImageIO
import UniformTypeIdentifiers

struct StudioError: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

struct ImagePayload {
    let data: Data
    let ext: String
    let mime: String
    static let limit = 3_000_000

    init(_ data: Data) throws {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let identifier = CGImageSourceGetType(source),
              let type = UTType(identifier as String), type.conforms(to: .image),
              let ext = type.preferredFilenameExtension, let mime = type.preferredMIMEType
        else { throw StudioError("无法读取图片格式") }
        self.data = data
        self.ext = ext
        self.mime = mime
    }

    func prepare() throws -> ImagePayload {
        if data.count <= Self.limit && ["image/jpeg", "image/png", "image/webp", "image/gif"].contains(mime) {
            return self
        }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            throw StudioError("无法读取商品图片")
        }
        for size in [4096, 3072, 2048, 1536, 1024] {
            try Task.checkCancellation()
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: size
            ]
            guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { continue }
            let alpha = ![CGImageAlphaInfo.none, .noneSkipLast, .noneSkipFirst].contains(image.alphaInfo)
            let format: UTType = alpha ? .png : .jpeg
            for quality in alpha ? [1.0] : [0.9, 0.75, 0.6] {
                let output = NSMutableData()
                guard let encoder = CGImageDestinationCreateWithData(output, format.identifier as CFString, 1, nil) else { continue }
                CGImageDestinationAddImage(encoder, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
                if CGImageDestinationFinalize(encoder), output.length <= Self.limit {
                    return try ImagePayload(output as Data)
                }
            }
        }
        throw StudioError("无法将图片压缩到 3 MB 以内，请换一张图片")
    }
}

private typealias Object = [String: Any]

private func responseError(_ data: Data, status: Int) -> StudioError {
    let object = try? JSONSerialization.jsonObject(with: data) as? Object
    let raw = String(decoding: data, as: UTF8.self)
    return StudioError(object?["message"] as? String ?? object?["error"] as? String ??
                       (raw.isEmpty ? "HTTP \(status)" : raw))
}

struct DifyClient {
    private let endpoint: URL
    private let token: String
    private let user = "scenestudio-local"
    private let session: URLSession
    typealias Progress = @MainActor (String) -> Void

    init() throws {
        let credentials: Credentials
        do { credentials = try Credentials.read() }
        catch { throw StudioError("无法读取钥匙串，请检查设置和访问权限") }
        token = credentials.key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty else { throw StudioError("请先在右上角设置中填写 API 密钥") }
        guard let url = URL(string: credentials.address), url.host != nil,
              url.scheme == "https" || (url.scheme == "http" && ["localhost","127.0.0.1","::1"].contains(url.host)) else {
            throw StudioError("请在设置中填写 HTTPS 地址或本地服务地址")
        }
        endpoint = url
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 300
        config.timeoutIntervalForResource = 1200
        config.urlCache = nil
        session = URLSession(configuration: config)
    }

    private func post(_ path: String, contentType: String, body: Data) -> URLRequest {
        var request = URLRequest(url: endpoint.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        return request
    }

    private func upload(_ image: ImagePayload) async throws -> String {
        let boundary = "SceneStudio-" + UUID().uuidString
        var body = Data()
        func append(_ text: String) { body.append(contentsOf: text.utf8) }
        append("--\(boundary)\r\nContent-Disposition: form-data; name=\"user\"\r\n\r\n\(user)\r\n")
        append("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"product.\(image.ext)\"\r\n")
        append("Content-Type: \(image.mime)\r\n\r\n")
        body.append(image.data)
        append("\r\n--\(boundary)--\r\n")
        let request = post("files/upload", contentType: "multipart/form-data; boundary=\(boundary)", body: body)
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status),
              let json = try? JSONSerialization.jsonObject(with: data) as? Object,
              let id = json["id"] as? String else { throw responseError(data, status: status) }
        return id
    }

    func generate(data: Data, ratio: String, scene: String, count: Int, notes: String,
                  progress: Progress) async throws -> [URL] {
        await progress(data.count > ImagePayload.limit ? "压缩图片" : "准备图片")
        let image = try ImagePayload(data).prepare()
        await progress("上传商品图片")
        let id = try await upload(image)
        let inputs: Object = [
            "product_image": ["type": "image", "transfer_method": "local_file", "upload_file_id": id],
            "ratio": ratio, "scene": scene, "count": count
        ]
        let query = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload: Object = ["inputs": inputs, "query": query.isEmpty ? "开始生成" : query,
                               "user": user, "response_mode": "streaming"]
        var request = post("chat-messages", contentType: "application/json",
                           body: try JSONSerialization.data(withJSONObject: payload))
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        await progress("等待工作流")
        let (bytes, response) = try await session.bytes(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            var body = Data()
            for try await byte in bytes { body.append(byte) }
            throw responseError(body, status: status)
        }

        var nodeError: String?
        var answer = ""
        var files = [Object]()
        var messageFiles = [Object]()
        var ended = false
        var iteration: String?
        for try await line in bytes.lines {
            try Task.checkCancellation()
            guard line.hasPrefix("data:") else {
                if line.hasPrefix("{") { throw responseError(Data(line.utf8), status: status) }
                continue
            }
            let raw = Data(line.dropFirst(5).utf8)
            guard let event = try? JSONSerialization.jsonObject(with: raw) as? Object else { continue }
            let info = event["data"] as? Object ?? [:]
            let title = info["title"] as? String
            switch event["event"] as? String {
            case "iteration_started", "iteration_next":
                iteration = title
                if let title { await progress(title) }
            case "iteration_completed":
                iteration = nil
            case "node_started":
                if let title { await progress(iteration.map { "\($0) · \(title)" } ?? title) }
            case "node_finished":
                if let error = info["error"] as? String, !error.isEmpty { nodeError = error }
            case "message":
                answer += event["answer"] as? String ?? ""
            case "message_file":
                messageFiles.append(event)
            case "message_end":
                ended = true
                files = event["files"] as? [Object] ?? []
            case "workflow_finished":
                if let error = info["error"] as? String, !error.isEmpty, nodeError == nil { nodeError = error }
            case "error":
                throw StudioError(event["message"] as? String ?? String(decoding: raw, as: UTF8.self))
            default: break
            }
        }
        let links = (files.isEmpty ? messageFiles : files).compactMap { file -> URL? in
            guard file["belongs_to"] as? String != "user",
                  (file["type"] as? String ?? "image") == "image",
                  let path = file["url"] as? String, !path.isEmpty,
                  let url = URL(string: path, relativeTo: endpoint)?.absoluteURL,
                  url.scheme == "https" || (url.scheme == "http" && url.host == endpoint.host)
            else { return nil }
            return url
        }
        guard ended, !links.isEmpty else {
            throw StudioError(nodeError ?? (answer.isEmpty ? "Dify 没有返回可用的图片地址" : answer))
        }
        return links
    }

    func download(_ url: URL) async throws -> ImagePayload {
        // Signed file URLs can be hosted on a different origin. Never send the API key here.
        let (data, response) = try await session.data(from: url)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw responseError(data, status: status) }
        return try ImagePayload(data)
    }
}

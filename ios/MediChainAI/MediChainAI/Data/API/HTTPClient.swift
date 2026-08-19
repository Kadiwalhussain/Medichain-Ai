import Foundation

final class HTTPClient: Sendable {
    let baseURL: URL
    let clientHeader: String
    let allowLocalhost: Bool
    let tokenProvider: @Sendable () -> String?
    let onUnauthorized: @Sendable (String?) -> Void
    private let session: URLSession

    init(
        baseURL: URL,
        clientHeader: String,
        allowLocalhost: Bool = false,
        tokenProvider: @escaping @Sendable () -> String?,
        onUnauthorized: @escaping @Sendable (String?) -> Void,
        session: URLSession? = nil
    ) {
        self.baseURL = baseURL
        self.clientHeader = clientHeader
        self.allowLocalhost = allowLocalhost
        self.tokenProvider = tokenProvider
        self.onUnauthorized = onUnauthorized
        if let session {
            self.session = session
        } else {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.timeoutIntervalForRequest = APITimeout.standard
            configuration.timeoutIntervalForResource = APITimeout.ai
            configuration.httpShouldSetCookies = false
            configuration.httpCookieAcceptPolicy = .never
            self.session = URLSession(configuration: configuration)
        }
    }

    func get<T: Decodable>(
        _ path: String,
        query: [String: String?] = [:],
        timeout: TimeInterval = APITimeout.standard,
        clearsSessionOnUnauthorized: Bool = true
    ) async throws -> T {
        let data = try await data(
            method: "GET",
            path: path,
            query: query,
            body: nil,
            contentType: nil,
            timeout: timeout,
            clearsSessionOnUnauthorized: clearsSessionOnUnauthorized
        )
        return try MediChainJSON.decode(T.self, from: data)
    }

    func send<T: Decodable>(
        _ method: String,
        _ path: String,
        body: (any Encodable)? = nil,
        timeout: TimeInterval = APITimeout.standard,
        clearsSessionOnUnauthorized: Bool = true
    ) async throws -> T {
        let payload: Data?
        if let body {
            do {
                payload = try MediChainJSON.encoder().encode(AnyEncodable(body))
            } catch {
                throw APIError.decoding(String(describing: error))
            }
        } else {
            payload = nil
        }
        let data = try await data(
            method: method,
            path: path,
            query: [:],
            body: payload,
            contentType: payload == nil ? nil : "application/json",
            timeout: timeout,
            clearsSessionOnUnauthorized: clearsSessionOnUnauthorized
        )
        return try MediChainJSON.decode(T.self, from: data)
    }

    func raw(
        method: String,
        path: String,
        timeout: TimeInterval = APITimeout.standard,
        clearsSessionOnUnauthorized: Bool = true
    ) async throws -> Data {
        try await data(
            method: method,
            path: path,
            query: [:],
            body: nil,
            contentType: nil,
            timeout: timeout,
            clearsSessionOnUnauthorized: clearsSessionOnUnauthorized
        )
    }

    func upload(
        path: String,
        file: Data,
        fileName: String,
        timeout: TimeInterval = APITimeout.standard
    ) async throws -> IPFSUploadResponse {
        let boundary = "Boundary-\(UUID().uuidString)"
        let body = IPFSMultipart.encode(file: file, fileName: fileName, boundary: boundary)
        let data = try await data(
            method: "POST",
            path: path,
            query: [:],
            body: body,
            contentType: "multipart/form-data; boundary=\(boundary)",
            timeout: timeout,
            clearsSessionOnUnauthorized: true
        )
        return try MediChainJSON.decode(IPFSUploadResponse.self, from: data)
    }

    func stream(
        path: String,
        body: (any Encodable)?,
        timeout: TimeInterval = APITimeout.ai
    ) -> AsyncThrowingStream<ChatSSEEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let payload: Data?
                    if let body {
                        payload = try MediChainJSON.encoder().encode(AnyEncodable(body))
                    } else {
                        payload = nil
                    }
                    var request = try makeRequest(
                        method: "POST",
                        path: path,
                        query: [:],
                        body: payload,
                        contentType: "application/json",
                        timeout: timeout
                    )
                    request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
                    let sentToken = tokenProvider()
                    let (bytes, response) = try await session.bytes(for: request)
                    try throwIfNeeded(
                        response: response,
                        preview: nil,
                        sentToken: sentToken,
                        clearsSessionOnUnauthorized: true
                    )
                    var buffer = Data()
                    for try await byte in bytes {
                        buffer.append(byte)
                        while let event = SSEParser.popEvent(from: &buffer) {
                            continuation.yield(event)
                            if case .done = event { continuation.finish(); return }
                            if case .error = event { continuation.finish(); return }
                        }
                    }
                    if let leftover = SSEParser.flush(buffer) {
                        continuation.yield(leftover)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: mapTransport(error))
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func data(
        method: String,
        path: String,
        query: [String: String?],
        body: Data?,
        contentType: String?,
        timeout: TimeInterval,
        clearsSessionOnUnauthorized: Bool
    ) async throws -> Data {
        let sentToken = tokenProvider()
        let request = try makeRequest(
            method: method,
            path: path,
            query: query,
            body: body,
            contentType: contentType,
            timeout: timeout
        )
        let result: (Data, URLResponse)
        do {
            result = try await session.data(for: request)
        } catch {
            throw mapTransport(error)
        }
        try throwIfNeeded(
            response: result.1,
            preview: result.0,
            sentToken: sentToken,
            clearsSessionOnUnauthorized: clearsSessionOnUnauthorized
        )
        return result.0
    }

    private func makeRequest(
        method: String,
        path: String,
        query: [String: String?],
        body: Data?,
        contentType: String?,
        timeout: TimeInterval
    ) throws -> URLRequest {
        guard var components = URLComponents(url: resolvedURL(path), resolvingAgainstBaseURL: false) else {
            throw APIError.transport("Invalid URL")
        }
        let items = query.compactMap { key, value -> URLQueryItem? in
            guard let value, !value.isEmpty else { return nil }
            return URLQueryItem(name: key, value: value)
        }
        if !items.isEmpty {
            components.queryItems = items
        }
        guard let url = components.url else {
            throw APIError.transport("Invalid URL")
        }
        if let blocked = AppConfig.cleartextRejection(for: url, allowLocalhost: allowLocalhost) {
            throw APIError.transport(blocked)
        }
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(clientHeader, forHTTPHeaderField: "X-MediChain-Client")
        if let token = tokenProvider(), !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let contentType {
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        request.httpBody = body
        return request
    }

    private func resolvedURL(_ path: String) -> URL {
        let trimmed = path.hasPrefix("/") ? path : "/" + path
        let base = baseURL.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return URL(string: base + trimmed) ?? baseURL.appendingPathComponent(trimmed)
    }

    private func throwIfNeeded(
        response: URLResponse,
        preview: Data?,
        sentToken: String?,
        clearsSessionOnUnauthorized: Bool
    ) throws {
        guard let http = response as? HTTPURLResponse else {
            throw APIError.transport("Invalid response")
        }
        guard !(200...299).contains(http.statusCode) else { return }
        let body = preview.flatMap { try? JSONDecoder().decode(APIErrorBody.self, from: $0) }
        let error = APIError.from(status: http.statusCode, body: body)
        if error.isUnauthorized, clearsSessionOnUnauthorized {
            onUnauthorized(sentToken)
        }
        throw error
    }

    private func mapTransport(_ error: Error) -> Error {
        if let api = error as? APIError { return api }
        return APIError.transport(error.localizedDescription)
    }
}

enum IPFSMultipart {
    static func encode(file: Data, fileName: String, boundary: String) -> Data {
        var body = Data()
        body.append(ascii: "--\(boundary)\r\n")
        body.append(ascii: "Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n")
        body.append(ascii: "Content-Type: application/json\r\n\r\n")
        body.append(file)
        body.append(ascii: "\r\n--\(boundary)\r\n")
        body.append(ascii: "Content-Disposition: form-data; name=\"fileName\"\r\n\r\n")
        body.append(ascii: fileName)
        body.append(ascii: "\r\n--\(boundary)--\r\n")
        return body
    }
}

private struct AnyEncodable: Encodable {
    private let encodeClosure: (Encoder) throws -> Void

    init(_ value: any Encodable) {
        encodeClosure = { encoder in
            try value.encode(to: encoder)
        }
    }

    func encode(to encoder: Encoder) throws {
        try encodeClosure(encoder)
    }
}

enum SSEParser {
    private static let eventDelimiter = Data([0x0A, 0x0A])

    static func popEvent(from buffer: inout Data) -> ChatSSEEvent? {
        if let range = buffer.range(of: eventDelimiter) {
            let frame = buffer.subdata(in: buffer.startIndex..<range.lowerBound)
            buffer.removeSubrange(..<range.upperBound)
            return decodeFrame(frame)
        }
        if let newline = buffer.firstIndex(of: 0x0A) {
            let lineData = buffer.subdata(in: buffer.startIndex..<newline)
            guard let line = String(data: lineData, encoding: .utf8) else { return nil }
            if line.hasPrefix("data:") {
                buffer.removeSubrange(...newline)
                return parse(line)
            }
        }
        return nil
    }

    static func flush(_ buffer: Data) -> ChatSSEEvent? {
        guard !buffer.isEmpty else { return nil }
        return decodeFrame(buffer)
    }

    private static func decodeFrame(_ data: Data) -> ChatSSEEvent? {
        guard let raw = String(data: data, encoding: .utf8) else {
            return .error("Stream failed")
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return parse(trimmed)
    }

    private static func parse(_ raw: String) -> ChatSSEEvent? {
        let payload = raw
            .split(separator: "\n")
            .compactMap { line -> String? in
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                guard trimmed.hasPrefix("data:") else { return nil }
                return String(trimmed.dropFirst(5)).trimmingCharacters(in: .whitespaces)
            }
            .joined()
        guard !payload.isEmpty else { return nil }
        guard let data = payload.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(SSEChatPayload.self, from: data)
        else {
            return .error("Stream failed")
        }
        if let error = decoded.error, !error.isEmpty {
            return .error(error)
        }
        if decoded.done == true {
            return .done
        }
        if let text = decoded.text {
            return .text(text)
        }
        return nil
    }
}

private struct SSEChatPayload: Decodable {
    var text: String?
    var done: Bool?
    var error: String?
}

private extension Data {
    mutating func append(ascii: String) {
        if let data = ascii.data(using: .utf8) {
            append(data)
        }
    }
}

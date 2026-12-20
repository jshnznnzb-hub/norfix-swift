// NORFIX licensing client — Swift SDK for the /api/client protocol.

import CryptoKit
import Foundation

public struct NorfixError: Error, CustomStringConvertible {
    public let status: Int
    public let message: String
    public var description: String { message }
}

public func machineHwid() -> String {
    let raw = "\(Host.current().name ?? ""):\(NSUserName()):\(ProcessInfo.processInfo.operatingSystemVersionString)"
    return SHA256.hash(data: Data(raw.utf8)).map { String(format: "%02x", $0) }.joined()
}

public final class NorfixClient {
    public let baseURL: URL
    public let appName: String
    public let ownerId: String
    public let secret: String
    public let version: String
    public let hwid = machineHwid()
    public private(set) var sessionUser: String?
    public private(set) var sessionKey: String?

    public init(baseURL: String, appName: String, ownerId: String, secret: String, version: String = "1.0") {
        var url = baseURL
        if url.hasSuffix("/") { url.removeLast() }
        self.baseURL = URL(string: url)!
        self.appName = appName
        self.ownerId = ownerId
        self.secret = secret
        self.version = version
    }

    @discardableResult
    private func post(_ path: String, fields: [String: Any] = [:]) async throws -> [String: Any] {
        var body: [String: Any] = [
            "owner_id": ownerId,
            "secret": secret,
            "app_name": appName,
            "version": version,
            "hwid": hwid,
        ]
        fields.forEach { if let v = $0.value as? String, !v.isEmpty { body[$0.key] = v } }

        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw NorfixError(status: 0, message: "Connection failed: \(error.localizedDescription)")
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        guard (200..<300).contains(status) else {
            let detail = json["detail"]
            let message = detail as? String ?? (detail.map { "\($0)" } ?? "HTTP \(status)")
            throw NorfixError(status: status, message: message)
        }
        return json
    }

    @discardableResult
    public func handshake() async throws -> [String: Any] {
        try await post("/api/client/handshake")
    }

    @discardableResult
    public func licenseLogin(_ key: String) async throws -> [String: Any] {
        let data = try await post("/api/client/login", fields: ["license_key": key])
        sessionKey = key
        sessionUser = (data["user"] as? [String: Any])?["username"] as? String
        return data
    }

    @discardableResult
    public func login(username: String, password: String) async throws -> [String: Any] {
        let data = try await post("/api/client/login",
                                fields: ["username": username, "password": password])
        sessionUser = username
        return data
    }

    @discardableResult
    public func register(username: String, password: String, licenseKey: String = "") async throws -> [String: Any] {
        try await post("/api/client/register", fields: [
            "username": username, "password": password, "license_key": licenseKey,
        ])
    }

    @discardableResult
    public func sessionCheck() async throws -> [String: Any] {
        guard sessionUser != nil || sessionKey != nil else {
            throw NorfixError(status: 0, message: "No active session - log in first.")
        }
        return try await post("/api/client/session-check", fields: [
            "username": sessionUser ?? "", "license_key": sessionKey ?? "",
        ])
    }

    @discardableResult
    public func log(_ message: String) async throws -> [String: Any] {
        try await post("/api/client/log", fields: [
            "message": message, "username": sessionUser ?? "", "license_key": sessionKey ?? "",
        ])
    }

    @discardableResult
    public func tamperAlert(_ tool: String, details: String = "") async throws -> [String: Any] {
        try await post("/api/client/tamper-alert", fields: [
            "threat_tool": tool, "details": details,
            "username_or_key": sessionUser ?? sessionKey ?? "",
        ])
    }
}

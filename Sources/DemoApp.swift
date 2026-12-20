// NORFIX demo app — SwiftUI window: license login, user login, register, session check.
// Run: swift run   (requires macOS 13+)

import SwiftUI

// --- fill these in from your NORFIX dashboard (Apps -> your app) -------------
private let baseURL = "http://127.0.0.1:8090"
private let appName = "DemoApp"
private let ownerId = "YOUR_OWNER_ID"
private let secret = "YOUR_APP_SECRET"
private let appVersion = "1.0"
// ----------------------------------------------------------------------------

private let client = NorfixClient(baseURL: baseURL, appName: appName,
                                  ownerId: ownerId, secret: secret, version: appVersion)

@main
struct NorfixDemoApp: App {
    var body: some Scene {
        WindowGroup("NORFIX - License Demo") { ContentView() }
            .defaultSize(width: 560, height: 520)
    }
}

struct ContentView: View {
    @State private var license = ""
    @State private var username = ""
    @State private var password = ""
    @State private var logText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Group {
                field("License key", text: $license)
                field("Username", text: $username)
                HStack {
                    Text("Password").frame(width: 80, alignment: .trailing)
                    SecureField("", text: $password).textFieldStyle(.roundedBorder)
                }
            }

            HStack(spacing: 8) {
                Button("Handshake") { run { try await client.handshake() } }
                Button("License login") { run { try await client.licenseLogin(license) } }
                Button("User login") { run { try await client.login(username: username, password: password) } }
                Button("Register") { run { try await client.register(username: username, password: password, licenseKey: license) } }
                Button("Session check") { run { try await client.sessionCheck() } }
            }

            TextEditor(text: .constant(logText))
                .font(.system(.caption, design: .monospaced))
        }
        .padding(16)
        .onAppear {
            write("HWID: \(client.hwid)")
            write("Fill in appName / ownerId / secret at the top of DemoApp.swift, then Handshake.")
        }
    }

    private func field(_ label: String, text: Binding<String>) -> some View {
        HStack {
            Text(label).frame(width: 80, alignment: .trailing)
            TextField("", text: text).textFieldStyle(.roundedBorder)
        }
    }

    private func write(_ line: String) { logText += line + "\n" }

    private func run(_ action: @escaping () async throws -> [String: Any]) {
        Task {
            do {
                let data = try await action()
                let message = data["message"] as? String
                write("[ok] \(message?.isEmpty == false ? message! : data.description)")
            } catch let e as NorfixError {
                write("[\(e.status > 0 ? "HTTP \(e.status)" : "error")] \(e.message)")
            } catch {
                write("[error] \(error.localizedDescription)")
            }
        }
    }
}

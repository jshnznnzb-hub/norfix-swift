# norfix-swift

Swift SDK for the NORFIX licensing API (`/api/client/*`). `URLSession` +
`CryptoKit` only — macOS 13+.

## Layout

- `Sources/Norfix.swift` — the SDK (`NorfixClient`, `NorfixError`, `machineHwid`)
- `Sources/DemoApp.swift` — SwiftUI window demo
- `Package.swift` — SwiftPM executable

## Run the demo

1. Edit `Sources/DemoApp.swift`: set `baseURL`, `appName`, `ownerId`, `secret`.
2. `swift run`
3. Click **Handshake**, then **License login** (or **Register** + **User login**),
   then **Session check**.

To embed in your own app: copy `Sources/Norfix.swift` into your Xcode target.

## Use the SDK

```swift
let client = NorfixClient(baseURL: "https://your-domain", appName: "MyApp",
                          ownerId: "OWNER_ID", secret: "SECRET", version: "1.0")
try await client.handshake()
try await client.licenseLogin("NRFX-XXXX-XXXX-XXXX")
try await client.sessionCheck()   // renew every heartbeat_seconds
```

Failures throw `NorfixError` with `.status` (HTTP code, 0 = connection problem)
and the server's `detail` as `.message`.

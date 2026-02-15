<p align="center">
  <img src="https://img.shields.io/badge/macOS-14.0+-black?style=for-the-badge&logo=apple&logoColor=white" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Swift-5.9-F05138?style=for-the-badge&logo=swift&logoColor=white" alt="Swift 5.9" />
  <img src="https://img.shields.io/badge/Vercel-API-000000?style=for-the-badge&logo=vercel&logoColor=white" alt="Vercel API" />
  <img src="https://img.shields.io/github/license/varundeva/notchlytics?style=for-the-badge" alt="License" />
</p>

<h1 align="center">▲ Notchlytics</h1>

<p align="center">
  <strong>Your Vercel usage analytics, hidden in the notch.</strong>
  <br />
  A macOS menubar-less utility that displays real-time Vercel usage metrics in a sleek floating panel — triggered by hovering over your MacBook's notch.
</p>

---

## ✨ Features

- **🎯 Notch-Activated** — Hover your mouse over the notch area to reveal the dashboard. Move away to dismiss. No menubar icon, no dock icon, no distractions.

- **📊 Real-Time Vercel Usage** — Fetches live data from the Vercel `/v2/usage` API, including:
  - Fast Data Transfer (bandwidth)
  - Fast Origin Transfer
  - Edge Requests
  - Function Invocations
  - Function Duration (GB-Hrs)
  - Edge Middleware Invocations
  - Builds & Build Time

- **🎨 Beautiful Dark UI** — Frosted glass material background with subtle gradient borders, color-coded progress bars, and smooth slide-down animations.

- **🪶 Lightweight** — Runs as a background agent with zero dock/menubar presence. Uses minimal resources when idle.

## 📸 Screenshots

<p align="center">
  <img src="screenshots/screenrecord1.gif" width="600" alt="Notchlytics demo" />
  <br />
  <em>Hover over the notch to reveal your Vercel usage dashboard</em>
</p>

<p align="center">
  <img src="screenshots/screenshot1.png" width="400" alt="Notchlytics panel" />
  <br />
  <em>Real-time usage metrics with color-coded progress bars</em>
</p>

## 🚀 Getting Started

### Prerequisites

- macOS 14.0+ (Sonoma or later)
- Xcode 15+
- A [Vercel](https://vercel.com) account with an API token

### 1. Clone the Repository

```bash
git clone https://github.com/varundeva/notchlytics.git
cd notchlytics
```

### 2. Configure Your Vercel Token

Open `Notchlytics/Services/VercelService.swift` and replace the placeholder values:

```swift
// Line 9 — Your Vercel API token
// Generate at: https://vercel.com/account/tokens
private let token = "YOUR_VERCEL_TOKEN"

// Line 18 — Your Team ID
// Find it by running: curl -H "Authorization: Bearer <token>" https://api.vercel.com/v2/user
// Look for the "defaultTeamId" field
private let teamId: String = "YOUR_TEAM_ID"
```

### 3. Build & Run

1. Open `Notchlytics.xcodeproj` in Xcode
2. Select your Mac as the run destination
3. Press **⌘R** to build and run
4. Hover your mouse over the notch — the dashboard appears!

## 🏗️ Architecture

```
Notchlytics/
├── NotchlyticsApp.swift          # App entry point
├── AppDelegate.swift             # Background agent setup, lifecycle
├── Info.plist                    # LSUIElement = true (hides from dock)
├── Notchlytics.entitlements      # Network access, sandbox disabled
├── Controllers/
│   └── NotchWindowController.swift  # Mouse monitoring, NSPanel animation
├── Models/
│   └── VercelModels.swift        # API response models, usage formatters
├── Services/
│   └── VercelService.swift       # Vercel API integration (/v2/usage)
└── Views/
    └── DashboardView.swift       # SwiftUI floating dashboard UI
```

### Key Design Decisions

| Decision | Rationale |
|----------|-----------|
| **NSPanel** (not NSWindow) | Non-activating floating panel that doesn't steal focus from other apps |
| **Timer-based mouse tracking** | More reliable than `NSTrackingArea` for edge-of-screen detection |
| **Background agent** (`LSUIElement`) | No dock icon, no menubar — truly invisible until needed |
| **SwiftUI + AppKit hybrid** | SwiftUI for the UI, AppKit for window management and system integration |
| **`/v2/usage` API** | The only Vercel endpoint that returns granular usage metrics for personal accounts |

## ⚙️ Configuration

All tunable parameters are in `NotchWindowController.swift`:

```swift
// Window size
private let windowWidth: CGFloat = 320     // Panel width
private let windowHeight: CGFloat = 420    // Panel height

// Trigger zone (area near notch that activates the panel)
private let notchTriggerHeight: CGFloat = 40   // Pixels from top edge
private let notchTriggerWidth: CGFloat = 300   // Width centered on screen

// How far mouse can move from panel before it dismisses
private let dismissMargin: CGFloat = 100
```

## 🔑 Vercel API Endpoints Used

| Endpoint | Purpose |
|----------|---------|
| `GET /v2/usage?type=requests` | Bandwidth, function invocations, edge requests |
| `GET /v2/usage?type=edge` | Edge middleware invocation counts |
| `GET /v2/usage?type=builds` | Build counts and build time |
| `GET /v2/user` | Account info and team ID discovery |

All endpoints require a Bearer token and `teamId` parameter.

## 🗺️ Roadmap

- [ ] Auto-detect team ID from token
- [ ] Support Pro plan limits (currently shows Hobby limits)
- [ ] Add Web Analytics events display
- [ ] Storage (Blob, Postgres, Redis) usage
- [ ] Configurable refresh interval
- [ ] Login with Vercel OAuth (no manual token needed)
- [ ] Menu bar icon option for non-notch Macs
- [ ] Multiple team/account support

## 🤝 Contributing

Contributions are welcome! Feel free to:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

## 🙏 Acknowledgments

- Built with [SwiftUI](https://developer.apple.com/xcode/swiftui/) and [AppKit](https://developer.apple.com/documentation/appkit)
- Powered by the [Vercel API](https://vercel.com/docs/rest-api)
- Inspired by the MacBook Pro notch — turning dead space into useful space

---

<p align="center">
  <sub>Made with ❤️ by <a href="https://github.com/varundeva">Varun Deva</a></sub>
</p>

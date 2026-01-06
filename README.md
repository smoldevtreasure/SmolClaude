# Smol Claude - Native macOS App

A native macOS companion app featuring a 3D character powered by RealityKit with a Claude chat interface.

## Requirements

- **macOS 14.0+** (Sonoma or later)
- **Xcode 15+** (Download from Mac App Store)

## Setup Instructions

### 1. Install Xcode

Download Xcode from the Mac App Store if not already installed.

### 2. Create Xcode Project

1. Open Xcode
2. File → New → Project
3. Select **macOS** → **App**
4. Configure:
   - Product Name: `SmolClaude`
   - Team: (Your team or Personal Team)
   - Organization Identifier: `com.yourname`
   - Interface: **SwiftUI**
   - Language: **Swift**
   - ✓ Include Tests (optional)

### 3. Add Source Files

1. In Xcode, delete the default `ContentView.swift` and `SmolClaudeApp.swift`
2. Right-click on the project → Add Files to "SmolClaude"
3. Add all files from the `Sources/` folder:
   - `SmolClaudeApp.swift`
   - `Views/` folder (all files)
   - `Services/` folder (all files)
   - `Models/` folder (all files)

### 4. Add RealityKit Framework

1. Select project in navigator
2. Select target → General tab
3. Under "Frameworks, Libraries, and Embedded Content"
4. Click + and add: `RealityKit.framework`

### 5. Configure Capabilities

1. Select target → Signing & Capabilities
2. Add capability: **Keychain Sharing** (for secure API key storage)
3. Add capability: **App Sandbox** and configure:
   - Network: Outgoing Connections (Client) ✓

### 6. Add Character Model (Optional)

To use your RealityKit character:
1. Place your `.usdz` or `.reality` file in the project
2. Rename it to `SmolCharacter.usdz` (or `SmolCharacter.reality`)
3. Ensure it's added to the target's "Copy Bundle Resources"

Or place the model in `~/Documents/SmolCharacter.usdz` for runtime loading.

### 7. Build & Run

Press `Cmd + R` to build and run!

## Project Structure

```
SmolClaudeMac/
├── Sources/
│   ├── SmolClaudeApp.swift      # Main app entry + window config
│   ├── Views/
│   │   ├── ContentView.swift    # Main container view
│   │   ├── TitleBar.swift       # Custom title bar
│   │   ├── CharacterView.swift  # RealityKit 3D character
│   │   ├── ChatView.swift       # Chat interface + input
│   │   └── AuthModal.swift      # API key authentication
│   ├── Services/
│   │   ├── ClaudeAPI.swift      # Claude API with streaming
│   │   └── KeychainService.swift # Secure key storage
│   └── Models/
│       ├── ChatStore.swift      # Chat state management
│       └── AuthStore.swift      # Auth state management
└── README.md
```

## Features

- **Transparent floating window** - Always on top, visible on all spaces
- **RealityKit 3D character** - With idle, thinking, speaking, and celebration animations
- **Secure API key storage** - Using macOS Keychain
- **Streaming responses** - Real-time Claude responses
- **Loop Mode** - Autonomous iteration like the Electron version
- **Smol Frens color palette** - Warm, friendly UI

## Color Palette

- Cream: `#FDF8F3` (background)
- Beige: `#F5EDE4` (secondary)
- Tan: `#E8DDD0` (borders)
- Orange: `#D4654A` (primary/accent)
- Yellow: `#F5C542` (highlight)
- Green: `#4A7C59` (success)
- Brown: `#5C4033` (text)

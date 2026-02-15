// NotchWindowController.swift
// Notchlytics
//
// Manages a transparent, borderless NSWindow that floats above all apps.
// Monitors mouse position and triggers a slide-down animation when
// the cursor enters the notch area.

import AppKit
import SwiftUI

// MARK: - Custom Panel (allows key/main status for borderless windows)

class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

class NotchWindowController {

    // MARK: - Properties

    private var window: NotchPanel?
    private var monitorTimer: Timer?
    private var isVisible: Bool = false
    private var isAnimating: Bool = false
    private let vercelService = VercelService()

    // Window dimensions
    private let windowWidth: CGFloat = 320
    private let windowHeight: CGFloat = 420

    // Notch detection zone (wider for easier triggering)
    private let notchTriggerHeight: CGFloat = 40
    private let notchTriggerWidth: CGFloat = 300

    // Dismiss: if mouse moves far from the panel
    private let dismissMargin: CGFloat = 100

    // Computed target frames
    private var screenFrame: NSRect {
        NSScreen.main?.frame ?? .zero
    }

    private var hiddenFrame: NSRect {
        let x = screenFrame.midX - (windowWidth / 2)
        let y = screenFrame.maxY  // Just above visible area
        return NSRect(x: x, y: y, width: windowWidth, height: windowHeight)
    }

    private var visibleFrame: NSRect {
        let x = screenFrame.midX - (windowWidth / 2)
        let y = screenFrame.maxY - windowHeight  // Flush with top — no gap
        return NSRect(x: x, y: y, width: windowWidth, height: windowHeight)
    }

    // MARK: - Setup

    init() {
        setupWindow()
    }

    private func setupWindow() {
        guard let screen = NSScreen.main else {
            print("[Notchlytics] ERROR: No main screen found")
            return
        }

        print("[Notchlytics] Screen frame: \(screen.frame)")

        let contentView = DashboardView(
            service: vercelService,
            onQuit: {
                NSApplication.shared.terminate(nil)
            }
        )

        let hostingView = NSHostingView(rootView: contentView)
        hostingView.autoresizingMask = [.width, .height]

        let panel = NotchPanel(
            contentRect: hiddenFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        // Set the hosting view frame to match window content
        hostingView.frame = panel.contentView?.bounds ?? NSRect(origin: .zero, size: hiddenFrame.size)

        // Configure panel properties
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = true
        panel.ignoresMouseEvents = false
        panel.alphaValue = 0

        // Set content view
        panel.contentView = hostingView

        self.window = panel

        let frame = hiddenFrame
        print("[Notchlytics] Panel configured — hidden frame: \(frame)")
        print("[Notchlytics] Panel contentView size: \(panel.contentView?.frame.size ?? .zero)")
    }

    // MARK: - Mouse Monitoring

    func startMonitoring() {
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.checkMousePosition()
        }
        RunLoop.main.add(timer, forMode: .common)
        monitorTimer = timer
        print("[Notchlytics] Timer added to RunLoop.main in .common mode")
    }

    func stopMonitoring() {
        monitorTimer?.invalidate()
        monitorTimer = nil
    }

    private var debugCounter = 0

    private func checkMousePosition() {
        guard NSScreen.main != nil else { return }

        let mouseLocation = NSEvent.mouseLocation
        let sf = screenFrame

        let triggerMinX = sf.midX - (notchTriggerWidth / 2)
        let triggerMaxX = sf.midX + (notchTriggerWidth / 2)
        let triggerMinY = sf.maxY - notchTriggerHeight

        let isInNotchZone = mouseLocation.x >= triggerMinX
            && mouseLocation.x <= triggerMaxX
            && mouseLocation.y >= triggerMinY

        debugCounter += 1
        if debugCounter % 20 == 0 {
            print("[Notchlytics] Mouse: (\(Int(mouseLocation.x)), \(Int(mouseLocation.y))) | Zone X: \(Int(triggerMinX))–\(Int(triggerMaxX)), Y >= \(Int(triggerMinY)) | inZone: \(isInNotchZone) | visible: \(isVisible)")
        }

        if isInNotchZone && !isVisible && !isAnimating {
            print("[Notchlytics] 🟢 Mouse entered notch zone — showing panel")
            showPanel()
        } else if !isInNotchZone && isVisible && !isAnimating {
            // Only dismiss if mouse is far enough from the panel
            let target = visibleFrame
            let expandedFrame = target.insetBy(dx: -dismissMargin, dy: -dismissMargin)

            if !expandedFrame.contains(mouseLocation) {
                print("[Notchlytics] 🔴 Mouse left panel area — hiding panel")
                hidePanel()
            }
        }
    }

    // MARK: - Show / Hide

    private func showPanel() {
        guard let window = window else { return }
        isVisible = true
        isAnimating = true

        // Fetch fresh data
        Task { @MainActor in
            await vercelService.fetchUsage()
        }

        // 1. Position at hidden frame first (above screen)
        window.setFrame(hiddenFrame, display: false)

        // 2. Set alpha to 1 BEFORE showing (this is the key fix)
        window.alphaValue = 1.0

        // 3. Order window to front
        window.orderFrontRegardless()

        print("[Notchlytics] Panel ordered front — alpha: \(window.alphaValue), frame: \(window.frame)")

        // 4. Animate to visible frame
        let target = visibleFrame
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.4
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            window.animator().setFrame(target, display: true)
        }) { [weak self] in
            self?.isAnimating = false
            print("[Notchlytics] Show animation complete — frame: \(window.frame)")
        }
    }

    private func hidePanel() {
        guard let window = window else { return }
        isVisible = false
        isAnimating = true

        let target = hiddenFrame
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.3
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            window.animator().setFrame(target, display: true)
            window.animator().alphaValue = 0
        }) { [weak self] in
            window.orderOut(nil)
            self?.isAnimating = false
            print("[Notchlytics] Hide animation complete")
        }
    }
}

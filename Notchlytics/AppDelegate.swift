// AppDelegate.swift
// Notchlytics

import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    var notchWindowController: NotchWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide from Dock programmatically (backup for Info.plist flag)
        NSApp.setActivationPolicy(.accessory)

        print("[Notchlytics] App launched — running as background agent")

        // Initialize the notch window controller
        notchWindowController = NotchWindowController()
        notchWindowController?.startMonitoring()

        print("[Notchlytics] Mouse monitoring started")
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // CRITICAL: Return false so the app stays alive when no windows are visible
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        notchWindowController?.stopMonitoring()
        print("[Notchlytics] App terminating")
    }
}

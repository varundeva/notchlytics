// NotchlyticsApp.swift
// Notchlytics - A macOS notch analytics dashboard
//
// The app runs as a background agent (no dock icon, no main window).
// It monitors the mouse position and shows a floating dashboard
// when the cursor enters the notch area.

import SwiftUI

@main
struct NotchlyticsApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // We use a Settings scene as a placeholder.
        // The actual UI is managed by NotchWindowController.
        Settings {
            EmptyView()
        }
    }
}

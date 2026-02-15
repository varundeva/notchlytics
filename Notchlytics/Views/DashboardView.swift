// DashboardView.swift
// Notchlytics
//
// Floating dashboard UI showing Vercel usage analytics.

import SwiftUI

struct DashboardView: View {
    @ObservedObject var service: VercelService
    var onQuit: () -> Void

    var body: some View {
        ZStack {
            // Background — solid dark base + material blur
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(hex: "1A1A2E").opacity(0.92))

            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.25),
                                    Color.white.opacity(0.05),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )

            // Content
            VStack(spacing: 0) {
                // Notch pill
                Capsule()
                    .fill(Color.white.opacity(0.3))
                    .frame(width: 40, height: 4)
                    .padding(.top, 10)

                // Header
                headerView
                    .padding(.top, 10)
                    .padding(.horizontal, 16)

                Divider()
                    .background(Color.white.opacity(0.1))
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                if service.isLoading && service.dashboardData == nil {
                    loadingView
                } else if let data = service.dashboardData {
                    usageListView(data: data)
                } else if let error = service.errorMessage {
                    errorView(message: error)
                } else {
                    loadingView
                }

                Spacer(minLength: 0)

                // Footer
                footerView
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                    .padding(.top, 10)
            }
        }
        .frame(width: 300, height: 400)
        .padding(.horizontal, 10)
        .padding(.bottom, 10)
        .task {
            await service.fetchUsage()
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            Image(systemName: "triangle.fill")
                .font(.system(size: 8, weight: .bold))
                .foregroundColor(.white)

            Text("Notchlytics")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Spacer()

            if service.isLoading {
                ProgressView()
                    .progressViewStyle(.circular)
                    .scaleEffect(0.5)
                    .tint(.white)
            } else {
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 5, height: 5)
                    Text("Live")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(.green)
                }
            }
        }
    }

    // MARK: - Usage List

    private func usageListView(data: VercelDashboardData) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 5) {
                // Section header
                HStack(spacing: 5) {
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.4))
                    Text("Usage · This Month")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.white.opacity(0.5))
                        .textCase(.uppercase)
                        .tracking(0.8)
                    Spacer()
                }
                .padding(.top, 8)

                ForEach(data.usageMetrics) { metric in
                    usageRow(metric: metric)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 8)
        }
    }

    // MARK: - Usage Row

    private func usageRow(metric: UsageMetricItem) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                // Colored indicator dot
                Circle()
                    .fill(usageColor(for: metric.percentage))
                    .frame(width: 5, height: 5)

                Text(metric.name)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
                    .lineLimit(1)

                Spacer()

                // Values
                HStack(spacing: 2) {
                    Text(metric.displayUsed)
                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.95))

                    if metric.hasLimit {
                        Text("/")
                            .font(.system(size: 8))
                            .foregroundColor(.white.opacity(0.3))

                        Text(metric.displayLimit)
                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                            .foregroundColor(.white.opacity(0.4))
                    }
                }
            }

            // Progress bar
            if metric.hasLimit {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Track
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.white.opacity(0.06))
                            .frame(height: 3)

                        // Fill
                        RoundedRectangle(cornerRadius: 2)
                            .fill(usageGradient(for: metric.percentage))
                            .frame(
                                width: max(
                                    geometry.size.width * CGFloat(metric.percentage / 100.0),
                                    metric.used > 0 ? 2 : 0
                                ),
                                height: 3
                            )
                    }
                }
                .frame(height: 3)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.03))
        )
    }

    // MARK: - Loading / Error

    private var loadingView: some View {
        VStack(spacing: 10) {
            Spacer()
            ProgressView()
                .progressViewStyle(.circular)
                .tint(.white)
                .scaleEffect(0.7)
            Text("Fetching from Vercel…")
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.4))
            Spacer()
        }
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 6) {
            Spacer()
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 20))
                .foregroundColor(.orange)
            Text("Error")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
            Text(message)
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.5))
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(.horizontal)
    }

    // MARK: - Footer

    private var footerView: some View {
        HStack {
            Text("Made with 💖 in Swift")
                .font(.system(size: 8, weight: .medium))
                .foregroundColor(.white.opacity(0.25))

            Spacer()

            Button(action: onQuit) {
                HStack(spacing: 3) {
                    Image(systemName: "xmark")
                        .font(.system(size: 7, weight: .bold))
                    Text("Quit")
                        .font(.system(size: 8, weight: .medium))
                }
                .foregroundColor(.white.opacity(0.35))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.06))
                )
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                if hovering { NSCursor.pointingHand.push() }
                else { NSCursor.pop() }
            }
        }
    }

    // MARK: - Helpers

    private func usageColor(for percentage: Double) -> Color {
        if percentage < 25 { return Color(hex: "00D26A") }
        if percentage < 50 { return Color(hex: "42A5F5") }
        if percentage < 75 { return Color(hex: "FFA726") }
        return Color(hex: "EF5350")
    }

    private func usageGradient(for percentage: Double) -> LinearGradient {
        let colors: [Color]
        if percentage < 25 {
            colors = [Color(hex: "00D26A"), Color(hex: "00C853")]
        } else if percentage < 50 {
            colors = [Color(hex: "42A5F5"), Color(hex: "2196F3")]
        } else if percentage < 75 {
            colors = [Color(hex: "FFA726"), Color(hex: "FF9800")]
        } else {
            colors = [Color(hex: "EF5350"), Color(hex: "F44336")]
        }
        return LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
    }
}

// MARK: - Color Hex Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

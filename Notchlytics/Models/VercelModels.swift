// VercelModels.swift
// Notchlytics
//
// Data models for Vercel API responses and app-level data.

import Foundation

// MARK: - App-Level Data (what the UI consumes)

/// Top-level data container for the dashboard
struct VercelDashboardData {
    let usageMetrics: [UsageMetricItem]
}

/// A single usage metric row (e.g. "Fast Data Transfer: 414.51 MB / 100 GB")
struct UsageMetricItem: Identifiable {
    let id = UUID()
    let name: String
    let used: Double        // raw value in base unit
    let limit: Double       // raw value in base unit (0 = unlimited)
    let displayUsed: String // pre-formatted "414.51 MB"
    let displayLimit: String // pre-formatted "100 GB" or "–"

    var percentage: Double {
        guard limit > 0 else { return 0 }
        return min((used / limit) * 100.0, 100.0)
    }

    var hasLimit: Bool {
        return limit > 0
    }
}

// MARK: - Vercel /v2/usage?type=requests Response

struct VercelRequestsUsageResponse: Codable {
    let granularity: String?
    let lastUpdate: String?
    let data: [RequestsDayData]
}

struct RequestsDayData: Codable {
    let date: String?
    let request_hit_count: Double?
    let request_miss_count: Double?
    let bandwidth_outgoing_bytes: Double?
    let bandwidth_incoming_bytes: Double?
    let function_execution_successful_gb_hours: Double?
    let function_execution_error_gb_hours: Double?
    let function_execution_timeout_gb_hours: Double?
    let function_invocation_successful_count: Double?
    let function_invocation_error_count: Double?
    let function_invocation_throttle_count: Double?
    let function_invocation_timeout_count: Double?
    let monitoring_metric_count: Double?
}

// MARK: - Vercel /v2/usage?type=edge Response

struct VercelEdgeUsageResponse: Codable {
    let granularity: String?
    let lastUpdate: String?
    let data: [EdgeDayData]
}

struct EdgeDayData: Codable {
    let date: String?
    let worker_invocation_count: Double?
}

// MARK: - Vercel /v2/usage?type=builds Response

struct VercelBuildsUsageResponse: Codable {
    let granularity: String?
    let lastUpdate: String?
    let data: [BuildsDayData]
}

struct BuildsDayData: Codable {
    let date: String?
    let build_completed_count: Double?
    let build_failed_count: Double?
    let build_build_seconds: Double?
    let build_queued_seconds: Double?
}

// MARK: - Usage Formatting Helpers

struct UsageFormatter {

    /// Hobby plan limits
    static let hobbyLimits: [String: Double] = [
        "Fast Data Transfer":       100 * 1_073_741_824,     // 100 GB in bytes
        "Fast Origin Transfer":     10 * 1_073_741_824,      // 10 GB
        "Edge Requests":            1_000_000,
        "Function Invocations":     1_000_000,
        "Function Duration":        100,                      // GB-Hrs
        "Edge Middleware Invocations": 1_000_000,
        "Web Analytics Events":     50_000,
        "Builds":                   6000,                     // per month
    ]

    /// Format a byte count into human-readable string
    static func formatBytes(_ bytes: Double) -> String {
        if bytes == 0 { return "0 B" }
        let units = ["B", "KB", "MB", "GB", "TB"]
        var value = bytes
        var unitIndex = 0
        while value >= 1024 && unitIndex < units.count - 1 {
            value /= 1024
            unitIndex += 1
        }
        if value == floor(value) && unitIndex > 0 {
            return "\(Int(value)) \(units[unitIndex])"
        }
        return String(format: "%.2f \(units[unitIndex])", value)
    }

    /// Format a count into human-readable string
    static func formatCount(_ count: Double) -> String {
        if count == 0 { return "0" }
        if count >= 1_000_000 {
            let val = count / 1_000_000
            if val == floor(val) { return "\(Int(val))M" }
            return String(format: "%.1fM", val)
        }
        if count >= 1_000 {
            let val = count / 1_000
            if val == floor(val) { return "\(Int(val))K" }
            return String(format: "%.1fK", val)
        }
        if count == floor(count) {
            return "\(Int(count))"
        }
        return String(format: "%.1f", count)
    }

    /// Format seconds into human-readable string
    static func formatDuration(_ seconds: Double) -> String {
        if seconds == 0 { return "0s" }
        if seconds < 60 { return String(format: "%.0fs", seconds) }
        if seconds < 3600 {
            let m = Int(seconds / 60)
            let s = Int(seconds.truncatingRemainder(dividingBy: 60))
            if s == 0 { return "\(m)m" }
            return "\(m)m \(s)s"
        }
        let h = Int(seconds / 3600)
        let m = Int((seconds.truncatingRemainder(dividingBy: 3600)) / 60)
        if m == 0 { return "\(h)h" }
        return "\(h)h \(m)m"
    }

    /// Format GB-Hrs
    static func formatGBHrs(_ value: Double) -> String {
        if value == 0 { return "0 GB-Hrs" }
        if value < 0.01 { return String(format: "%.4f GB-Hrs", value) }
        if value < 1 { return String(format: "%.2f GB-Hrs", value) }
        return String(format: "%.1f GB-Hrs", value)
    }
}

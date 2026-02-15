// VercelService.swift
// Notchlytics
//
// Fetches real Vercel usage data from the /v2/usage API.
// Types: requests (bandwidth, functions), edge, builds

import Foundation

private let token = "YOUR_VERCEL_TOKEN"

class VercelService: ObservableObject {
    @Published var dashboardData: VercelDashboardData?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let baseURL = "https://api.vercel.com"

    // Your team ID (from /v2/user → defaultTeamId)
    private let teamId: String = "YOUR_TEAM_ID"

    init(useMockData: Bool = false) {}

    // MARK: - Main Fetch

    @MainActor
    func fetchUsage() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil

        // Calculate billing period: 1st of current month (UTC) → now
        let (fromDate, toDate) = billingPeriod()

        print("[Notchlytics] 📊 Fetching usage from \(fromDate) to \(toDate)")

        do {
            // Fetch all three usage types in parallel
            async let requestsTask = fetchUsageType(type: "requests", from: fromDate, to: toDate)
            async let edgeTask = fetchUsageType(type: "edge", from: fromDate, to: toDate)
            async let buildsTask = fetchUsageType(type: "builds", from: fromDate, to: toDate)

            let requestsData = try await requestsTask
            let edgeData = try await edgeTask
            let buildsData = try await buildsTask

            let metrics = buildMetrics(
                requestsData: requestsData,
                edgeData: edgeData,
                buildsData: buildsData
            )

            self.dashboardData = VercelDashboardData(usageMetrics: metrics)
            self.errorMessage = nil

            print("[Notchlytics] ✅ Built \(metrics.count) usage metrics")
            for m in metrics {
                print("[Notchlytics]   → \(m.name): \(m.displayUsed) / \(m.displayLimit)")
            }

        } catch {
            print("[Notchlytics] ❌ Error: \(error.localizedDescription)")
            self.errorMessage = error.localizedDescription
        }

        self.isLoading = false
    }

    // MARK: - Billing Period

    private func billingPeriod() -> (String, String) {
        // 1st of current month at midnight UTC
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!

        let now = Date()
        let components = calendar.dateComponents([.year, .month], from: now)
        let firstOfMonth = calendar.date(from: components)!

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(identifier: "UTC")

        return (formatter.string(from: firstOfMonth), formatter.string(from: now))
    }

    // MARK: - Fetch Usage Type

    private func fetchUsageType(type: String, from: String, to: String) async throws -> Data {
        var urlString = "\(baseURL)/v2/usage?type=\(type)&from=\(from)&to=\(to)"
        urlString += "&teamId=\(teamId)"

        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }

        return try await makeRequest(url: url)
    }

    // MARK: - Build Metrics

    private func buildMetrics(requestsData: Data, edgeData: Data, buildsData: Data) -> [UsageMetricItem] {
        let decoder = JSONDecoder()
        var metrics: [UsageMetricItem] = []
        let limits = UsageFormatter.hobbyLimits

        // Parse requests data
        if let requestsResponse = try? decoder.decode(VercelRequestsUsageResponse.self, from: requestsData) {
            let days = requestsResponse.data

            // Sum all daily values using explicit loops (Swift type checker is happier)
            var totalBandwidth: Double = 0
            var originTransfer: Double = 0
            var totalRequests: Double = 0
            var totalInvocations: Double = 0
            var totalGBHrs: Double = 0

            for day in days {
                let outgoing = day.bandwidth_outgoing_bytes ?? 0
                let incoming = day.bandwidth_incoming_bytes ?? 0
                totalBandwidth += outgoing + incoming
                originTransfer += outgoing

                let hits = day.request_hit_count ?? 0
                let misses = day.request_miss_count ?? 0
                totalRequests += hits + misses

                let invocSuccess = day.function_invocation_successful_count ?? 0
                let invocError = day.function_invocation_error_count ?? 0
                let invocThrottle = day.function_invocation_throttle_count ?? 0
                let invocTimeout = day.function_invocation_timeout_count ?? 0
                totalInvocations += invocSuccess + invocError + invocThrottle + invocTimeout

                let execSuccess = day.function_execution_successful_gb_hours ?? 0
                let execError = day.function_execution_error_gb_hours ?? 0
                let execTimeout = day.function_execution_timeout_gb_hours ?? 0
                totalGBHrs += execSuccess + execError + execTimeout
            }

            // Fast Data Transfer
            let bwLimit = limits["Fast Data Transfer"] ?? 0
            metrics.append(UsageMetricItem(
                name: "Fast Data Transfer",
                used: totalBandwidth,
                limit: bwLimit,
                displayUsed: UsageFormatter.formatBytes(totalBandwidth),
                displayLimit: UsageFormatter.formatBytes(bwLimit)
            ))

            // Fast Origin Transfer
            let otLimit = limits["Fast Origin Transfer"] ?? 0
            metrics.append(UsageMetricItem(
                name: "Fast Origin Transfer",
                used: originTransfer,
                limit: otLimit,
                displayUsed: UsageFormatter.formatBytes(originTransfer),
                displayLimit: UsageFormatter.formatBytes(otLimit)
            ))

            // Edge Requests
            let erLimit = limits["Edge Requests"] ?? 0
            metrics.append(UsageMetricItem(
                name: "Edge Requests",
                used: totalRequests,
                limit: erLimit,
                displayUsed: UsageFormatter.formatCount(totalRequests),
                displayLimit: UsageFormatter.formatCount(erLimit)
            ))

            // Function Invocations
            let fiLimit = limits["Function Invocations"] ?? 0
            metrics.append(UsageMetricItem(
                name: "Function Invocations",
                used: totalInvocations,
                limit: fiLimit,
                displayUsed: UsageFormatter.formatCount(totalInvocations),
                displayLimit: UsageFormatter.formatCount(fiLimit)
            ))

            // Function Duration (GB-Hrs)
            let fdLimit = limits["Function Duration"] ?? 0
            metrics.append(UsageMetricItem(
                name: "Function Duration",
                used: totalGBHrs,
                limit: fdLimit,
                displayUsed: UsageFormatter.formatGBHrs(totalGBHrs),
                displayLimit: "\(Int(fdLimit)) GB-Hrs"
            ))
        }

        // Parse edge data
        if let edgeResponse = try? decoder.decode(VercelEdgeUsageResponse.self, from: edgeData) {
            var totalEdge: Double = 0
            for day in edgeResponse.data {
                totalEdge += day.worker_invocation_count ?? 0
            }
            let emLimit = limits["Edge Middleware Invocations"] ?? 0
            metrics.append(UsageMetricItem(
                name: "Edge Middleware Invocations",
                used: totalEdge,
                limit: emLimit,
                displayUsed: UsageFormatter.formatCount(totalEdge),
                displayLimit: UsageFormatter.formatCount(emLimit)
            ))
        }

        // Parse builds data
        if let buildsResponse = try? decoder.decode(VercelBuildsUsageResponse.self, from: buildsData) {
            var totalBuilds: Double = 0
            var totalBuildTime: Double = 0
            for day in buildsResponse.data {
                totalBuilds += (day.build_completed_count ?? 0) + (day.build_failed_count ?? 0)
                totalBuildTime += day.build_build_seconds ?? 0
            }

            let bLimit = limits["Builds"] ?? 0
            metrics.append(UsageMetricItem(
                name: "Builds",
                used: totalBuilds,
                limit: bLimit,
                displayUsed: UsageFormatter.formatCount(totalBuilds),
                displayLimit: UsageFormatter.formatCount(bLimit)
            ))

            if totalBuildTime > 0 {
                metrics.append(UsageMetricItem(
                    name: "Build Time",
                    used: totalBuildTime,
                    limit: 0,
                    displayUsed: UsageFormatter.formatDuration(totalBuildTime),
                    displayLimit: "–"
                ))
            }
        }

        return metrics
    }

    // MARK: - Network

    private func makeRequest(url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        print("[Notchlytics] API \(url.path): HTTP \(httpResponse.statusCode)")

        guard httpResponse.statusCode == 200 else {
            if let errorText = String(data: data, encoding: .utf8) {
                print("[Notchlytics] Error: \(errorText.prefix(200))")
            }
            throw URLError(.init(rawValue: httpResponse.statusCode))
        }

        return data
    }
}

//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Foundation
import MatrixRustSDK
import Synchronization

/// Makes the older `/sync` endpoint affordable on a watch, by spacing out its requests and trimming its first response.
/// Every other request, sliding sync included, passes through unchanged.
nonisolated final class ClassicSyncTransport: HttpTransport {
    /// Each response wakes the radio and the SDK, so a busy account gets its updates in batches.
    /// Nothing waits on a quiet account: its long poll is already open when a message arrives.
    static let minimumPollInterval: Duration = .seconds(3)

    private static let paths = ["/_matrix/client/v3/sync", "/_matrix/client/r0/sync"]

    private enum SyncKind {
        /// Everything in the account, once per sign-in.
        case initial
        /// Whatever is new, without waiting for more.
        case catchUp
        case poll
    }

    private let transport: HttpTransport
    private let pollInterval: Duration
    private let nextPoll = Mutex<ContinuousClock.Instant?>(nil)

    init(wrapping transport: HttpTransport, pollInterval: Duration = minimumPollInterval) {
        self.transport = transport
        self.pollInterval = pollInterval
    }

    func execute(request: HttpTransportRequest) async throws -> HttpTransportResponse {
        switch Self.syncKind(of: request) {
        case .initial:
            return try await executeInitialSync(request)
        case .poll:
            await waitForNextPoll()
            return try await transport.execute(request: request)
        case .catchUp, nil:
            return try await transport.execute(request: request)
        }
    }

    private static func syncKind(of request: HttpTransportRequest) -> SyncKind? {
        guard request.method == "GET", let components = URLComponents(string: request.url), paths.contains(components.path) else { return nil }
        let queryItems = components.queryItems ?? []
        guard queryItems.contains(where: { $0.name == "since" }) else { return .initial }
        return queryItems.contains { $0.name == "timeout" && $0.value == "0" } ? .catchUp : .poll
    }

    private func executeInitialSync(_ request: HttpTransportRequest) async throws -> HttpTransportResponse {
        // The server can take minutes to prepare it for an account with many rooms.
        var request = request
        request.timeoutMs = UInt64(URLSessionTransport.maximumTimeout * 1000)

        var response = try await transport.execute(request: request)
        guard response.status == 200 else { return response }

        let originalSize = response.body.count
        response.body = await ClassicSyncTrimmer.trim(response.body, ownUserID: loadOwnUserID(for: request))
        MXLog.info("Trimmed the first sync from \(originalSize / 1024) KB to \(response.body.count / 1024) KB")
        return response
    }

    /// The response doesn't say whose account it is, so this asks with the same credentials.
    private func loadOwnUserID(for request: HttpTransportRequest) async -> String? {
        guard var components = URLComponents(string: request.url) else { return nil }
        components.path = "/_matrix/client/v3/account/whoami"
        components.query = nil
        guard let url = components.string else { return nil }

        let whoAmIRequest = HttpTransportRequest(method: "GET", url: url, headers: request.headers, body: Data(), timeoutMs: 30000)
        guard let response = try? await transport.execute(request: whoAmIRequest) else { return nil }
        let object = try? JSONSerialization.jsonObject(with: response.body) as? [String: Any]
        return object?["user_id"] as? String
    }

    private func waitForNextPoll() async {
        let now = ContinuousClock.now
        let start = nextPoll.withLock { nextPoll in
            let start = max(now, nextPoll ?? now)
            nextPoll = start + pollInterval
            return start
        }
        guard start > now else { return }
        // If the SDK cancels the request meanwhile, the wrapped transport fails it straight away.
        try? await Task.sleep(until: start, clock: .continuous)
    }
}

//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Combine
import Foundation
import MatrixRustSDK

/// Syncs through the older `/sync` endpoint, for homeservers whose sliding sync leaves chats out.
///
/// It makes one catch-up request, then long polls, with growing pauses after errors.
/// `ClassicSyncTransport` keeps the cost of those requests down.
///
/// The loop keeps this object alive until `stop()` is called.
final class ClassicSyncService {
    static let minimumRetryDelay: Duration = .seconds(5)
    static let maximumRetryDelay: Duration = .seconds(60)

    private let requestCatchUp: () async throws -> Void
    private let startPolling: (SyncListenerV2) -> AnyCancellable
    private let clock: any Clock<Duration>
    private let stateSubject = CurrentValueSubject<SyncState, Never>(.idle)

    private var loopTask: Task<Void, Never>?
    private var pollCancellable: AnyCancellable?
    /// The SDK can't cancel this request, so one that outlives `stop()` is picked up by the next `start()`.
    private var catchUpTask: Task<Bool, Never>?

    var statePublisher: AnyPublisher<SyncState, Never> {
        stateSubject.removeDuplicates().eraseToAnyPublisher()
    }

    convenience init(client: Client, clock: any Clock<Duration> = ContinuousClock()) {
        self.init(requestCatchUp: { _ = try await client.syncOnceV2(settings: .init(timeoutMs: 0)) },
                  startPolling: { listener in
                      let handle = client.syncV2(settings: .init(), listener: listener)
                      return AnyCancellable { handle.cancel() }
                  },
                  clock: clock)
    }

    /// - Parameters:
    ///   - requestCatchUp: Fetches whatever is new and returns without waiting for more.
    ///   - startPolling: Starts the SDK's long-poll loop, which releases the listener once it ends.
    init(requestCatchUp: @escaping () async throws -> Void,
         startPolling: @escaping (SyncListenerV2) -> AnyCancellable,
         clock: any Clock<Duration> = ContinuousClock()) {
        self.requestCatchUp = requestCatchUp
        self.startPolling = startPolling
        self.clock = clock
    }

    /// Beeper's sliding sync only returns native Matrix rooms, not the chats bridged from other networks.
    static func isNeeded(forHomeserver homeserver: String) -> Bool {
        guard let host = URL(string: homeserver)?.host()?.lowercased() else { return false }
        return host == "beeper.com" || host.hasSuffix(".beeper.com")
    }

    func start() {
        guard loopTask == nil else { return }
        loopTask = Task { await run() }
    }

    func stop() {
        loopTask?.cancel()
        loopTask = nil
        pollCancellable = nil
        stateSubject.send(.idle)
    }

    private func run() async {
        var retryDelay = Self.minimumRetryDelay

        while !Task.isCancelled {
            let didCatchUp = await catchUp()
            guard !Task.isCancelled else { return }

            if didCatchUp {
                stateSubject.send(.running)
                if await poll() {
                    retryDelay = Self.minimumRetryDelay
                }
                guard !Task.isCancelled else { return }
            }

            MXLog.info("Classic sync interrupted, retrying in \(retryDelay)")
            stateSubject.send(.offline)
            try? await clock.sleep(for: retryDelay)
            retryDelay = min(retryDelay * 2, Self.maximumRetryDelay)
        }
    }

    private func catchUp() async -> Bool {
        if let catchUpTask {
            return await catchUpTask.value
        }

        let task = Task {
            defer { catchUpTask = nil }
            do {
                try await requestCatchUp()
                return true
            } catch {
                MXLog.error("Classic sync failed to catch up: \(type(of: error))")
                return false
            }
        }
        catchUpTask = task
        return await task.value
    }

    /// Returns once the SDK's loop has ended, which it does on any error. The result is whether it received anything.
    private func poll() async -> Bool {
        var hasReceivedUpdate = false
        for await _ in startPollingUpdates() {
            hasReceivedUpdate = true
        }
        return hasReceivedUpdate
    }

    /// Separate from `poll()` so that only the SDK holds the listener: the stream ends when it's released.
    private func startPollingUpdates() -> AsyncStream<SyncResponseV2> {
        let (updates, listener) = SDKListener<SyncResponseV2>.makeStream()
        pollCancellable = startPolling(listener)
        return updates
    }
}

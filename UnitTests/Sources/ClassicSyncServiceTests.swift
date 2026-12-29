//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

@testable import AetherXWatch
import Combine
import Foundation
import MatrixRustSDK
import Testing

struct ClassicSyncServiceTests {
    @Test(arguments: [("https://matrix.beeper.com", true),
                      ("https://matrix.beeper.com/", true),
                      ("https://beeper.com", true),
                      ("https://matrix.org", false),
                      ("https://notbeeper.com", false),
                      ("https://beeper.com.example.org", false),
                      ("", false)])
    func onlyBeeperNeedsIt(homeserver: String, isNeeded: Bool) {
        #expect(ClassicSyncService.isNeeded(forHomeserver: homeserver) == isNeeded)
    }

    @Test
    func catchesUpOnceThenPolls() async throws {
        let sdk = FakeClassicSync()
        let service = sdk.makeService()
        defer { service.stop() }

        service.start()
        service.start()
        try await waitUntil { sdk.listener != nil }
        sdk.receiveUpdate()
        sdk.receiveUpdate()

        #expect(sdk.catchUpCount == 1)
        #expect(sdk.pollCount == 1)
        #expect(sdk.states == [.idle, .running])
    }

    @Test
    func restartsAfterThePollLoopEnds() async throws {
        let sdk = FakeClassicSync()
        let service = sdk.makeService()
        defer { service.stop() }
        service.start()
        try await waitUntil { sdk.listener != nil }

        sdk.endPolling()
        try await waitUntil { sdk.clock.sleeperCount == 1 }
        #expect(sdk.states.last == .offline)
        #expect(sdk.pollCount == 1)

        sdk.clock.advance(by: ClassicSyncService.minimumRetryDelay)
        try await waitUntil { sdk.pollCount == 2 }
        #expect(sdk.catchUpCount == 2)
        #expect(sdk.states == [.idle, .running, .offline, .running])
    }

    @Test
    func waitsLongerAfterEachFailureUpToALimit() async throws {
        let sdk = FakeClassicSync()
        sdk.catchUpError = URLError(.notConnectedToInternet)
        let service = sdk.makeService()
        defer { service.stop() }
        service.start()

        var delays: [Duration] = []
        for _ in 0..<6 {
            try await waitUntil { sdk.clock.sleeperCount == 1 }
            let delay = try #require(sdk.clock.deadlines.first) - sdk.clock.now.offset
            delays.append(delay)
            sdk.clock.advance(by: delay)
            try await waitUntil { sdk.catchUpCount == delays.count + 1 }
        }

        #expect(delays == [.seconds(5), .seconds(10), .seconds(20), .seconds(40), .seconds(60), .seconds(60)])
        #expect(sdk.pollCount == 0)
        #expect(sdk.states == [.idle, .offline])
    }

    @Test
    func receivingAnUpdateResetsTheRetryDelay() async throws {
        let sdk = FakeClassicSync()
        let service = sdk.makeService()
        defer { service.stop() }
        service.start()

        // The first poll ends without an update, so the next delay grows; the second receives one.
        try await waitUntil { sdk.listener != nil }
        sdk.endPolling()
        try await waitUntil { sdk.clock.sleeperCount == 1 }
        sdk.clock.advance(by: .seconds(5))
        try await waitUntil { sdk.pollCount == 2 }
        sdk.receiveUpdate()
        sdk.endPolling()
        try await waitUntil { sdk.clock.sleeperCount == 1 }

        #expect(sdk.clock.deadlines.first == sdk.clock.now.offset + .seconds(5))
    }

    @Test
    func stoppingCancelsThePollAndRetries() async throws {
        let sdk = FakeClassicSync()
        let service = sdk.makeService()
        service.start()
        try await waitUntil { sdk.listener != nil }

        service.stop()

        #expect(sdk.cancelledPollCount == 1)
        #expect(sdk.states.last == .idle)
        sdk.endPolling()
        try await Task.sleep(for: .milliseconds(50))
        #expect(sdk.clock.sleeperCount == 0)
        #expect(sdk.states.last == .idle)
    }

    @Test
    func restartingReusesACatchUpThatIsStillRunning() async throws {
        let sdk = FakeClassicSync()
        let gate = AsyncGate()
        sdk.catchUpGate = gate
        let service = sdk.makeService()
        defer { service.stop() }
        service.start()
        try await waitUntil { sdk.catchUpCount == 1 }

        service.stop()
        service.start()
        await gate.open()
        try await waitUntil { sdk.pollCount == 1 }

        #expect(sdk.catchUpCount == 1)
        #expect(sdk.states == [.idle, .running])
    }
}

/// Stands in for the SDK: it holds the listener for as long as its poll loop runs, then releases it.
private final class FakeClassicSync {
    let clock = TestClock()
    var catchUpError: Error?
    var catchUpGate: AsyncGate?

    private(set) var catchUpCount = 0
    private(set) var pollCount = 0
    private(set) var cancelledPollCount = 0
    private(set) var listener: SyncListenerV2?
    private(set) var states: [SyncState] = []
    private var cancellable: AnyCancellable?

    func makeService() -> ClassicSyncService {
        let service = ClassicSyncService(requestCatchUp: { [self] in
            catchUpCount += 1
            await catchUpGate?.wait()
            if let catchUpError { throw catchUpError }
        }, startPolling: { [self] listener in
            pollCount += 1
            self.listener = listener
            return AnyCancellable { [self] in cancelledPollCount += 1 }
        }, clock: clock)
        cancellable = service.statePublisher.sink { [self] in states.append($0) }
        return service
    }

    func receiveUpdate() {
        listener?.onUpdate(response: SyncResponseV2(nextBatch: "s1", rooms: .init(invited: [], joined: [], left: [], knocked: [])))
    }

    func endPolling() {
        listener = nil
    }
}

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

/// Runs the real SDK against a fake homeserver.
@Suite(.serialized)
struct ClassicSyncIntegrationTests {
    @Test
    func bridgedChatsReachTheRoomList() async throws {
        let room = ClassicSyncFixtures.room(memberCount: 50, heroes: ["@ghost1:beeper.local"], messageSender: "@ghost2:beeper.local")
        try await withSignedInClient(rooms: ["!crew:beeper.local": room]) { client, _ in
            // The same setup as `ClientProxy`: the room list comes from a sync service that's never started.
            let syncService = try await client.syncService().finish()
            let provider = RoomSummaryProvider(roomListService: syncService.roomListService())
            var rooms: [RoomSummary] = []
            let cancellable = provider.roomsPublisher.sink { rooms = $0 }
            defer { cancellable.cancel() }
            await provider.start()

            let service = ClassicSyncService(client: client)
            defer { service.stop() }
            service.start()
            try await waitUntil { rooms.first?.lastMessage != nil }

            #expect(rooms.map(\.name) == ["Climbing crew"])
            #expect(rooms.first?.lastMessage == "Name of @ghost2:beeper.local: Saturday?")
        }
    }

    @Test
    func noticesWhenTheSDKStopsPollingAndRecovers() async throws {
        try await withSignedInClient(rooms: [:]) { client, homeserver in
            let clock = TestClock()
            let service = ClassicSyncService(client: client, clock: clock)
            defer { service.stop() }
            var state = SyncState.idle
            let cancellable = service.statePublisher.sink { state = $0 }
            defer { cancellable.cancel() }

            service.start()
            try await waitUntil { state == .running }

            homeserver.refusesPolls.withLock { $0 = true }
            try await waitUntil { state == .offline && clock.sleeperCount == 1 }

            homeserver.refusesPolls.withLock { $0 = false }
            clock.advance(by: ClassicSyncService.maximumRetryDelay)
            try await waitUntil { state == .running }
        }
    }

    private func withSignedInClient(rooms: [String: [String: Any]], perform: (Client, FakeHomeserver) async throws -> Void) async throws {
        let homeserver = try FakeHomeserver(initialSync: JSONSerialization.data(withJSONObject: ["next_batch": "s1", "rooms": ["join": rooms]]))
        let transport = ClassicSyncTransport(wrapping: homeserver, pollInterval: .milliseconds(10))
        let factory = ClientFactory(transport: transport, sessionDelegate: SessionDelegate(keychainStore: KeychainStoreMock()))
        let directories = SessionDirectories()
        try directories.create()
        defer { directories.delete() }

        let client = try await factory.makeLoginClient(serverName: "https://matrix.beeper.com", directories: directories, passphrase: Data(repeating: 7, count: 32))
        try await client.login(username: "me", password: "password", initialDeviceName: nil, deviceId: nil)
        try await perform(client, homeserver)
    }
}

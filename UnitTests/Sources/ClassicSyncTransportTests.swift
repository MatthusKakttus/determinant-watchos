//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

@testable import AetherXWatch
import Foundation
import MatrixRustSDK
import Testing

struct ClassicSyncTransportTests {
    private nonisolated static let syncURL = "https://matrix.beeper.com/_matrix/client/v3/sync"

    @Test
    func trimsTheFirstSyncForTheAccountItBelongsTo() async throws {
        let room = ClassicSyncFixtures.room(memberCount: 50, heroes: [], messageSender: "@ghost1:beeper.local")
        let body = try ClassicSyncFixtures.response(rooms: ["!a:beeper.local": room])
        let server = StubTransport { request in
            request.url.hasSuffix("/whoami") ? Data(#"{"user_id":"@me:beeper.com"}"#.utf8) : body
        }

        let response = try await ClassicSyncTransport(wrapping: server).execute(request: makeRequest("\(Self.syncURL)?timeout=0"))

        // Compared once parsed, as the key order varies.
        let expected = try JSONSerialization.jsonObject(with: ClassicSyncTrimmer.trim(body, ownUserID: "@me:beeper.com")) as? NSDictionary
        #expect(try JSONSerialization.jsonObject(with: response.body) as? NSDictionary == expected)
        #expect(response.body.count < body.count)
        let requests = await server.requests
        #expect(requests.map(\.url) == ["\(Self.syncURL)?timeout=0", "https://matrix.beeper.com/_matrix/client/v3/account/whoami"])
        #expect(requests.allSatisfy { $0.headers.map(\.value) == ["Bearer secret"] })
        #expect(requests.first?.timeoutMs == 300_000)
    }

    @Test
    func passesAFailedFirstSyncThrough() async throws {
        let server = StubTransport(status: 401) { _ in Data(#"{"errcode":"M_UNKNOWN_TOKEN"}"#.utf8) }

        let response = try await ClassicSyncTransport(wrapping: server).execute(request: makeRequest(Self.syncURL))

        #expect(response.status == 401)
        #expect(await server.requests.count == 1)
    }

    @Test(arguments: ["\(syncURL)?since=s1&timeout=0",
                      "\(syncURL)?since=s1&timeout=30000",
                      "https://matrix.org/_matrix/client/unstable/org.matrix.simplified_msc3575/sync?timeout=0",
                      "https://matrix.beeper.com/_matrix/client/versions"])
    func otherRequestsAndResponsesAreUnchanged(url: String) async throws {
        let body = try ClassicSyncFixtures.response(rooms: ["!a:beeper.local": ClassicSyncFixtures.room(memberCount: 50, heroes: [], messageSender: "@me:beeper.com")])
        let server = StubTransport { _ in body }
        let request = makeRequest(url)

        let response = try await ClassicSyncTransport(wrapping: server).execute(request: request)

        #expect(response.body == body)
        #expect(await server.requests == [request])
    }

    @Test
    func spacesOutPollsButNotCatchUps() async throws {
        let transport = ClassicSyncTransport(wrapping: StubTransport { _ in Data() }, pollInterval: .milliseconds(200))
        let clock = ContinuousClock()

        let firstPoll = try await clock.measure { _ = try await transport.execute(request: makeRequest("\(Self.syncURL)?since=s1&timeout=30000")) }
        let catchUp = try await clock.measure { _ = try await transport.execute(request: makeRequest("\(Self.syncURL)?since=s2&timeout=0")) }
        let secondPoll = try await clock.measure { _ = try await transport.execute(request: makeRequest("\(Self.syncURL)?since=s3&timeout=30000")) }

        #expect(firstPoll < .milliseconds(100))
        #expect(catchUp < .milliseconds(100))
        #expect(firstPoll + catchUp + secondPoll >= .milliseconds(200))
    }

    private func makeRequest(_ url: String) -> HttpTransportRequest {
        HttpTransportRequest(method: "GET", url: url, headers: [.init(name: "Authorization", value: "Bearer secret")], body: Data(), timeoutMs: 60000)
    }
}

private actor StubTransport: HttpTransport {
    private let status: UInt16
    private let respond: @Sendable (HttpTransportRequest) -> Data
    private(set) var requests: [HttpTransportRequest] = []

    init(status: UInt16 = 200, respond: @escaping @Sendable (HttpTransportRequest) -> Data) {
        self.status = status
        self.respond = respond
    }

    func execute(request: HttpTransportRequest) async throws -> HttpTransportResponse {
        requests.append(request)
        return HttpTransportResponse(status: status, headers: [], body: respond(request))
    }
}

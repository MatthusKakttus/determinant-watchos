//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Foundation
import MatrixRustSDK
import Synchronization

nonisolated enum ClassicSyncFixtures {
    /// A bridged group as Beeper sends it: `@me:beeper.com` and ghosts numbered from 1.
    static func room(memberCount: Int, heroes: [String], messageSender: String) -> [String: Any] {
        let members = ["@me:beeper.com"] + (1..<max(memberCount, 1)).map { "@ghost\($0):beeper.local" }
        let state = [stateEvent("m.room.create", content: ["creator": "@bot:beeper.local", "room_version": "11"]),
                     stateEvent("m.room.name", content: ["name": "Climbing crew"]),
                     stateEvent("m.room.encryption", content: ["algorithm": "m.megolm.v1.aes-sha2"]),
                     stateEvent("com.beeper.room_features", content: ["id": "features"])]
            + members.map { stateEvent("m.room.member", stateKey: $0, sender: $0, content: ["membership": "join", "displayname": "Name of \($0)"]) }
        let message: [String: Any] = ["type": "m.room.message", "sender": messageSender, "event_id": "$message", "origin_server_ts": 1_700_000_000_000,
                                      "content": ["msgtype": "m.text", "body": "Saturday?"]]
        return ["state": ["events": state],
                "summary": ["m.heroes": heroes, "m.joined_member_count": memberCount],
                "timeline": ["events": [message], "limited": true, "prev_batch": "p1"]]
    }

    static func response(rooms: [String: [String: Any]]) throws -> Data {
        try JSONSerialization.data(withJSONObject: ["next_batch": "s1", "rooms": ["join": rooms], "to_device": ["events": [["type": "m.room_key"]]]])
    }

    private static func stateEvent(_ type: String, stateKey: String = "", sender: String = "@bot:beeper.local", content: [String: Any]) -> [String: Any] {
        ["type": type, "state_key": stateKey, "sender": sender, "event_id": "$\(type)\(stateKey)", "origin_server_ts": 1_700_000_000_000, "content": content]
    }
}

/// Just enough of a homeserver to sign in and sync, for running the real SDK without a network.
nonisolated final class FakeHomeserver: HttpTransport {
    private let initialSync: Data
    /// While set, long polls are refused with an error the SDK doesn't retry.
    let refusesPolls = Mutex(false)

    init(initialSync: Data) {
        self.initialSync = initialSync
    }

    func execute(request: HttpTransportRequest) async throws -> HttpTransportResponse {
        guard let components = URLComponents(string: request.url) else { throw HttpTransportError.Network(msg: "Invalid URL") }

        switch (request.method, components.path) {
        case (_, "/_matrix/client/versions"):
            return json(#"{"versions":["v1.11"],"unstable_features":{"org.matrix.simplified_msc3575":true}}"#)
        case ("GET", "/_matrix/client/v3/login"):
            return json(#"{"flows":[{"type":"m.login.password"}]}"#)
        case ("POST", "/_matrix/client/v3/login"):
            return json(#"{"user_id":"@me:beeper.com","access_token":"secret","device_id":"WATCH"}"#)
        case (_, "/_matrix/client/v3/account/whoami"):
            return json(#"{"user_id":"@me:beeper.com"}"#)
        case (_, "/_matrix/client/v3/keys/upload"):
            return json(#"{"one_time_key_counts":{"signed_curve25519":50}}"#)
        case (_, "/_matrix/client/v3/keys/query"):
            return json(#"{"device_keys":{}}"#)
        case (_, "/_matrix/client/v3/sync"):
            let queryItems = components.queryItems ?? []
            guard queryItems.contains(where: { $0.name == "since" }) else { return HttpTransportResponse(status: 200, headers: [], body: initialSync) }
            guard !queryItems.contains(where: { $0.name == "timeout" && $0.value == "0" }) else { return json(#"{"next_batch":"s2"}"#) }
            if refusesPolls.withLock({ $0 }) { return json(#"{"errcode":"M_FORBIDDEN","error":"Refused"}"#, status: 403) }
            try? await Task.sleep(for: .milliseconds(100))
            return json(#"{"next_batch":"s2"}"#)
        default:
            return json(#"{"errcode":"M_NOT_FOUND","error":"Not found"}"#, status: 404)
        }
    }

    private func json(_ body: String, status: UInt16 = 200) -> HttpTransportResponse {
        HttpTransportResponse(status: status, headers: [.init(name: "Content-Type", value: "application/json")], body: Data(body.utf8))
    }
}

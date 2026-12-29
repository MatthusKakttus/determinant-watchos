//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

@testable import AetherXWatch
import Foundation
import Testing

struct ClassicSyncTrimmerTests {
    @Test
    func bigRoomsOnlyKeepTheMembersTheyNeed() throws {
        let room = try trim(ClassicSyncFixtures.room(memberCount: 50, heroes: ["@ghost1:beeper.local"], messageSender: "@ghost2:beeper.local"))

        #expect(stateKeys(of: "m.room.member", in: room) == ["@me:beeper.com", "@ghost1:beeper.local", "@ghost2:beeper.local"])
    }

    @Test
    func smallRoomsKeepEveryMember() throws {
        let count = ClassicSyncTrimmer.maximumUntrimmedMembers
        let room = try trim(ClassicSyncFixtures.room(memberCount: count, heroes: [], messageSender: "@ghost1:beeper.local"))

        #expect(stateKeys(of: "m.room.member", in: room).count == count)
    }

    @Test
    func keepsUsefulStateAndDropsTheRest() throws {
        let room = try trim(ClassicSyncFixtures.room(memberCount: 2, heroes: [], messageSender: "@ghost1:beeper.local"))

        #expect(stateKeys(of: "m.room.name", in: room).count == 1)
        #expect(stateKeys(of: "m.room.encryption", in: room).count == 1)
        #expect(stateKeys(of: "com.beeper.room_features", in: room).isEmpty)
    }

    @Test
    func leavesEverythingElseAlone() throws {
        let original = ClassicSyncFixtures.room(memberCount: 50, heroes: ["@ghost1:beeper.local"], messageSender: "@ghost2:beeper.local")
        let body = try ClassicSyncFixtures.response(rooms: ["!a:beeper.local": original])

        let response = try #require(try JSONSerialization.jsonObject(with: ClassicSyncTrimmer.trim(body, ownUserID: nil)) as? NSDictionary)

        #expect(response["next_batch"] as? String == "s1")
        #expect(response["to_device"] as? NSDictionary == ["events": [["type": "m.room_key"]]])
        let room = try #require(response.value(forKeyPath: "rooms.join") as? [String: NSDictionary])["!a:beeper.local"]
        #expect(room?["timeline"] as? NSDictionary == original["timeline"] as? NSDictionary)
        #expect(room?["summary"] as? NSDictionary == original["summary"] as? NSDictionary)
    }

    @Test(arguments: ["", "not JSON", #"{"next_batch":"s1"}"#])
    func returnsAnythingElseUnchanged(body: String) {
        #expect(ClassicSyncTrimmer.trim(Data(body.utf8), ownUserID: nil) == Data(body.utf8))
    }

    private func trim(_ room: [String: Any]) throws -> [String: Any] {
        let body = try ClassicSyncFixtures.response(rooms: ["!a:beeper.local": room])
        let trimmed = ClassicSyncTrimmer.trim(body, ownUserID: "@me:beeper.com")
        let response = try #require(try JSONSerialization.jsonObject(with: trimmed) as? [String: Any])
        let rooms = try #require(response["rooms"] as? [String: [String: [String: Any]]])
        return try #require(rooms["join"]?["!a:beeper.local"])
    }

    private func stateKeys(of type: String, in room: [String: Any]) -> Set<String> {
        let events = (room["state"] as? [String: Any])?["events"] as? [[String: Any]] ?? []
        return Set(events.filter { $0["type"] as? String == type }.compactMap { $0["state_key"] as? String })
    }
}

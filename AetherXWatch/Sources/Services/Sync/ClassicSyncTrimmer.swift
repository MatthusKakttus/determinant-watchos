//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Foundation

/// Cuts a first `/sync` response down to what the watch uses, before the SDK parses and stores it.
///
/// Beeper ignores sync filters (inline and uploaded alike) and sends every member of every bridged room.
/// They're most of the response, and the SDK would write each one to its database. Dropping them is safe
/// because the SDK treats the member list as incomplete until it has fetched it, as with lazy loading.
nonisolated enum ClassicSyncTrimmer {
    /// Rooms up to this size keep every member, so their previews can always name the sender.
    static let maximumUntrimmedMembers = 20

    /// The state that the SDK's sliding sync room list asks for (`DEFAULT_REQUIRED_STATE`), minus calls and retention.
    private static let stateTypes: Set = ["m.room.avatar",
                                          "m.room.canonical_alias",
                                          "m.room.create",
                                          "m.room.encryption",
                                          "m.room.history_visibility",
                                          "m.room.join_rules",
                                          "m.room.name",
                                          "m.room.pinned_events",
                                          "m.room.power_levels",
                                          "m.room.tombstone",
                                          "m.room.topic",
                                          "m.member_hints",
                                          "m.space.child",
                                          "m.space.parent",
                                          "m.beacon_info",
                                          "org.matrix.msc3672.beacon_info"]

    /// Returns the body unchanged if it isn't a sync response.
    static func trim(_ body: Data, ownUserID: String?) -> Data {
        // The parsed response is many times larger than the body, so it's released before the SDK starts on the result.
        autoreleasepool {
            guard var response = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
                  var rooms = response["rooms"] as? [String: Any],
                  let joinedRooms = rooms["join"] as? [String: [String: Any]] else {
                return body
            }

            rooms["join"] = joinedRooms.mapValues { trim(room: $0, ownUserID: ownUserID) }
            response["rooms"] = rooms
            return (try? JSONSerialization.data(withJSONObject: response)) ?? body
        }
    }

    private static func trim(room: [String: Any], ownUserID: String?) -> [String: Any] {
        guard var state = room["state"] as? [String: Any], let events = state["events"] as? [[String: Any]] else { return room }

        let memberCount = events.count { $0["type"] as? String == "m.room.member" }
        let keptMembers = memberCount > maximumUntrimmedMembers ? requiredMembers(of: room, ownUserID: ownUserID) : nil

        state["events"] = events.filter { event in
            guard let type = event["type"] as? String else { return false }
            guard type == "m.room.member" else { return stateTypes.contains(type) }
            guard let keptMembers, let userID = event["state_key"] as? String else { return true }
            return keptMembers.contains(userID)
        }

        var room = room
        room["state"] = state
        return room
    }

    /// Ourselves, the members who name the room, and whoever sent the message in its preview.
    private static func requiredMembers(of room: [String: Any], ownUserID: String?) -> Set<String> {
        let summary = room["summary"] as? [String: Any]
        let heroes = summary?["m.heroes"] as? [String] ?? []
        let timeline = room["timeline"] as? [String: Any]
        let timelineEvents = timeline?["events"] as? [[String: Any]] ?? []

        return Set(heroes)
            .union(timelineEvents.compactMap { $0["sender"] as? String })
            .union([ownUserID].compactMap { $0 })
    }
}

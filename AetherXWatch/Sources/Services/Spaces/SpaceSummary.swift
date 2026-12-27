//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Foundation
import MatrixRustSDK

/// A top-level space, with every chat found in it or in its joined sub-spaces.
struct SpaceSummary: Identifiable, Equatable {
    let id: String
    let name: String
    let avatarURL: URL?
    /// May also hold the IDs of sub-spaces and of rooms that aren't joined.
    let roomIDs: Set<String>
}

extension SpaceSummary {
    /// The SDK lists each top-level space (level 0, direct children only) followed by its sub-spaces
    /// (level 1, everything below them), so a space's chats are spread over that whole run.
    static func summaries(from filters: [SpaceFilter]) -> [SpaceSummary] {
        var summaries: [SpaceSummary] = []
        for filter in filters {
            if filter.level == 0 {
                summaries.append(SpaceSummary(id: filter.spaceRoom.roomId,
                                              name: filter.spaceRoom.displayName,
                                              avatarURL: filter.spaceRoom.avatarUrl.flatMap(URL.init(string:)),
                                              roomIDs: Set(filter.descendants)))
            } else if let parent = summaries.popLast() {
                summaries.append(SpaceSummary(id: parent.id,
                                              name: parent.name,
                                              avatarURL: parent.avatarURL,
                                              roomIDs: parent.roomIDs.union(filter.descendants)))
            }
        }
        return summaries
    }
}

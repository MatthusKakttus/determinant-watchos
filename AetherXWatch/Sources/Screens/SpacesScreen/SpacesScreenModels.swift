//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Foundation

enum SpacesScreenViewModelAction {
    case spaceSelected
}

struct SpacesScreenViewState: BindableState {
    var spaces: [SpaceItem] = []
    /// `nil` for all spaces.
    var selectedSpaceID: String?
    var isLoading = true
}

struct SpaceItem: Identifiable, Equatable {
    let id: String
    let name: String
    let avatarURL: URL?
    let hasUnread: Bool
    let hasUnreadMentions: Bool
}

extension SpaceItem {
    init(space: SpaceSummary, rooms: [RoomSummary]) {
        let unreadRooms = rooms.filter { $0.hasUnread && space.roomIDs.contains($0.id) }
        self.init(id: space.id, name: space.name, avatarURL: space.avatarURL,
                  hasUnread: !unreadRooms.isEmpty, hasUnreadMentions: unreadRooms.contains(where: \.hasUnreadMentions))
    }
}

enum SpacesScreenViewAction {
    /// `nil` for all spaces.
    case selectSpace(String?)
}

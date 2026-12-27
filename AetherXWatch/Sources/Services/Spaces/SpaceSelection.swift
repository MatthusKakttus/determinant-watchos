//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Combine
import Foundation

/// The space whose chats are shown, shared by the Spaces and Chats screens and kept across relaunches.
final class SpaceSelection {
    private let key: String
    private let defaults: UserDefaults
    private let spaceIDSubject: CurrentValueSubject<String?, Never>

    /// `nil` for all spaces. The space may be unknown, e.g. after leaving it or before it has synced.
    var spaceIDPublisher: AnyPublisher<String?, Never> {
        spaceIDSubject.removeDuplicates().eraseToAnyPublisher()
    }

    init(userID: String, defaults: UserDefaults = .standard) {
        key = "selectedSpace.\(userID)"
        self.defaults = defaults
        spaceIDSubject = CurrentValueSubject(defaults.string(forKey: key))
    }

    func select(_ spaceID: String?) {
        if let spaceID {
            defaults.set(spaceID, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
        spaceIDSubject.send(spaceID)
    }
}

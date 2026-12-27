//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Combine
@testable import AetherXWatch
import Foundation
import Testing

@Suite
struct SpaceSelectionTests {
    @Test
    func theSelectionIsKeptPerUser() throws {
        let suiteName = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        SpaceSelection(userID: "@alice:x", defaults: defaults).select("!space:x")

        #expect(selectedID(userID: "@alice:x", defaults: defaults) == "!space:x")
        #expect(selectedID(userID: "@bob:x", defaults: defaults) == nil)
    }

    @Test
    func selectingAllSpacesClearsIt() throws {
        let suiteName = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let selection = SpaceSelection(userID: "@alice:x", defaults: defaults)
        selection.select("!space:x")

        selection.select(nil)

        #expect(selectedID(userID: "@alice:x", defaults: defaults) == nil)
    }

    // MARK: - Helpers

    /// What a relaunched app would read.
    private func selectedID(userID: String, defaults: UserDefaults) -> String? {
        var spaceID: String?
        _ = SpaceSelection(userID: userID, defaults: defaults).spaceIDPublisher.sink { spaceID = $0 }
        return spaceID
    }
}

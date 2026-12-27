//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

@testable import AetherXWatch
import MatrixRustSDK
import Testing

@Suite
struct SpaceSummaryTests {
    @Test
    func subSpaceChatsBelongToTheirTopLevelSpace() {
        let summaries = SpaceSummary.summaries(from: [
            .fixture(id: "!work:x", name: "Work", level: 0, descendants: ["!general:x", "!team:x"]),
            .fixture(id: "!team:x", name: "Team", level: 1, descendants: ["!standup:x", "!team:x"])
        ])

        #expect(summaries.map(\.id) == ["!work:x"])
        #expect(summaries.first?.name == "Work")
        #expect(summaries.first?.roomIDs == ["!general:x", "!team:x", "!standup:x"])
    }

    @Test
    func topLevelSpacesKeepTheirOwnChatsAndOrder() {
        let summaries = SpaceSummary.summaries(from: [
            .fixture(id: "!b:x", level: 0, descendants: ["!1:x"]),
            .fixture(id: "!sub:x", level: 1, descendants: ["!2:x"]),
            .fixture(id: "!a:x", level: 0, descendants: ["!3:x"])
        ])

        #expect(summaries.map(\.id) == ["!b:x", "!a:x"])
        #expect(summaries.map(\.roomIDs) == [["!1:x", "!2:x"], ["!3:x"]])
    }

    @Test
    func aChatCanBeInSeveralSpaces() {
        let summaries = SpaceSummary.summaries(from: [
            .fixture(id: "!a:x", level: 0, descendants: ["!shared:x"]),
            .fixture(id: "!b:x", level: 0, descendants: ["!shared:x"])
        ])

        #expect(summaries.allSatisfy { $0.roomIDs == ["!shared:x"] })
    }

    @Test
    func thePictureIsKept() {
        let summaries = SpaceSummary.summaries(from: [.fixture(id: "!a:x", level: 0, descendants: [], avatarURL: "mxc://x/a")])

        #expect(summaries.first?.avatarURL?.absoluteString == "mxc://x/a")
    }
}

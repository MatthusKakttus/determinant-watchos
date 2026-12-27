//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Combine
@testable import AetherXWatch
import Testing

@Suite
struct SpacesScreenViewModelTests {
    @Test
    func spacesShowBeforeTheChatsHaveLoaded() async throws {
        let setup = Setup()
        let provider = RoomSummaryProviderMock()
        provider.roomsPublisher = Empty(completeImmediately: false).eraseToAnyPublisher()
        setup.clientProxy.roomSummaryProvider = provider
        let viewModel = SpacesScreenViewModel(clientProxy: setup.clientProxy, spaceSelection: setup.spaceSelection)
        #expect(viewModel.context.viewState.isLoading)

        setup.spaces.send([.fixture(id: "!a:x", name: "Work")])

        try await waitUntil { viewModel.context.viewState.spaces.map(\.name) == ["Work"] }
        #expect(!viewModel.context.viewState.isLoading)
        #expect(viewModel.context.viewState.selectedSpaceID == nil)
    }

    @Test
    func unreadChatsMarkTheirSpaces() async throws {
        let setup = Setup()
        let viewModel = SpacesScreenViewModel(clientProxy: setup.clientProxy, spaceSelection: setup.spaceSelection)

        setup.spaces.send([
            .fixture(id: "!read:x", roomIDs: ["!1:x"]),
            .fixture(id: "!unread:x", roomIDs: ["!1:x", "!2:x"]),
            .fixture(id: "!mention:x", roomIDs: ["!2:x", "!3:x"])
        ])
        setup.rooms.send([
            .fixture(id: "!1:x", name: "Read"),
            .fixture(id: "!2:x", name: "Unread", unreadCount: 1),
            .fixture(id: "!3:x", name: "Mention", unreadCount: 1, hasUnreadMentions: true)
        ])

        try await waitUntil { viewModel.context.viewState.spaces.map(\.hasUnread) == [false, true, true] }
        #expect(viewModel.context.viewState.spaces.map(\.hasUnreadMentions) == [false, false, true])
    }

    @Test
    func selectingASpaceKeepsItAndGoesBack() async throws {
        let setup = Setup()
        let viewModel = SpacesScreenViewModel(clientProxy: setup.clientProxy, spaceSelection: setup.spaceSelection)
        setup.spaces.send([.fixture(id: "!a:x")])
        var selectedCount = 0
        let cancellable = viewModel.actionsPublisher.sink { if case .spaceSelected = $0 { selectedCount += 1 } }

        viewModel.context.send(viewAction: .selectSpace("!a:x"))
        try await waitUntil { viewModel.context.viewState.selectedSpaceID == "!a:x" }
        viewModel.context.send(viewAction: .selectSpace(nil))
        try await waitUntil { viewModel.context.viewState.selectedSpaceID == nil }

        #expect(selectedCount == 2)
        cancellable.cancel()
    }

    @Test
    func anUnknownSelectionShowsAsAllSpaces() async throws {
        let setup = Setup()
        setup.spaceSelection.select("!left:x")
        let viewModel = SpacesScreenViewModel(clientProxy: setup.clientProxy, spaceSelection: setup.spaceSelection)

        setup.spaces.send([.fixture(id: "!a:x")])

        try await waitUntil { !viewModel.context.viewState.isLoading }
        #expect(viewModel.context.viewState.selectedSpaceID == nil)
    }
}

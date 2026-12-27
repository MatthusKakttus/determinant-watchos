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
struct ChatsScreenViewModelTests {
    @Test
    func roomsAndSyncStateAreShown() async throws {
        let setup = Setup()
        let viewModel = ChatsScreenViewModel(clientProxy: setup.clientProxy, spaceSelection: setup.spaceSelection)
        #expect(viewModel.context.viewState.isLoading)

        setup.rooms.send([.fixture(id: "!a:x", name: "Alice")])
        setup.syncState.send(.offline)

        try await waitUntil { viewModel.context.viewState.rooms.map(\.id) == ["!a:x"] }
        #expect(!viewModel.context.viewState.isLoading)
        #expect(viewModel.context.viewState.syncState == .offline)
    }

    @Test
    func selectingARoomOpensIt() async throws {
        let setup = Setup()
        let viewModel = ChatsScreenViewModel(clientProxy: setup.clientProxy, spaceSelection: setup.spaceSelection)
        setup.rooms.send([.fixture(id: "!a:x", name: "Alice")])
        try await waitUntil { !viewModel.context.viewState.rooms.isEmpty }
        var opened: RoomSummary?
        let cancellable = viewModel.actionsPublisher.sink { if case .openRoom(let room) = $0 { opened = room } }

        viewModel.context.send(viewAction: .selectRoom("!a:x"))

        #expect(opened?.name == "Alice")
        cancellable.cancel()
    }

    @Test
    func settingsCanBeOpened() {
        let setup = Setup()
        let viewModel = ChatsScreenViewModel(clientProxy: setup.clientProxy, spaceSelection: setup.spaceSelection)
        var openedSettings = false
        let cancellable = viewModel.actionsPublisher.sink { if case .openSettings = $0 { openedSettings = true } }

        viewModel.context.send(viewAction: .openSettings)

        #expect(openedSettings)
        cancellable.cancel()
    }

    @Test
    func onlyTheSelectedSpacesChatsAreShown() async throws {
        let setup = Setup()
        let viewModel = ChatsScreenViewModel(clientProxy: setup.clientProxy, spaceSelection: setup.spaceSelection)
        setup.rooms.send([.fixture(id: "!a:x", name: "Alice"), .fixture(id: "!b:x", name: "Team"), .fixture(id: "!c:x", name: "Standup")])
        setup.spaces.send([.fixture(id: "!work:x", name: "Work", roomIDs: ["!b:x"])])
        try await waitUntil { viewModel.context.viewState.rooms.count == 3 }
        #expect(viewModel.context.viewState.space == nil)

        setup.spaceSelection.select("!work:x")
        try await waitUntil { viewModel.context.viewState.rooms.map(\.id) == ["!b:x"] }
        #expect(viewModel.context.viewState.space?.name == "Work")

        setup.spaces.send([.fixture(id: "!work:x", name: "Work", roomIDs: ["!b:x", "!c:x"])])
        try await waitUntil { viewModel.context.viewState.rooms.map(\.id) == ["!b:x", "!c:x"] }

        setup.spaceSelection.select(nil)
        try await waitUntil { viewModel.context.viewState.rooms.count == 3 }
        #expect(viewModel.context.viewState.space == nil)
    }

    /// Otherwise a relaunch would flash every chat before the saved space's.
    @Test
    func aSavedSpaceKeepsLoadingUntilTheSpacesAreKnown() async throws {
        let setup = Setup()
        setup.spaceSelection.select("!work:x")
        let viewModel = ChatsScreenViewModel(clientProxy: setup.clientProxy, spaceSelection: setup.spaceSelection)
        setup.rooms.send([.fixture(id: "!a:x", name: "Alice"), .fixture(id: "!b:x", name: "Team")])
        // Sent after the rooms on the same queue, so they have been handled once it shows.
        setup.syncState.send(.offline)
        try await waitUntil { viewModel.context.viewState.syncState == .offline }
        #expect(viewModel.context.viewState.isLoading)
        #expect(viewModel.context.viewState.rooms.isEmpty)

        setup.spaces.send([.fixture(id: "!work:x", roomIDs: ["!b:x"])])

        try await waitUntil { !viewModel.context.viewState.isLoading }
        #expect(viewModel.context.viewState.rooms.map(\.id) == ["!b:x"])
    }

    @Test
    func anUnknownSpaceShowsEveryChatUntilItComesBack() async throws {
        let setup = Setup()
        setup.spaceSelection.select("!work:x")
        let viewModel = ChatsScreenViewModel(clientProxy: setup.clientProxy, spaceSelection: setup.spaceSelection)
        setup.rooms.send([.fixture(id: "!a:x", name: "Alice"), .fixture(id: "!b:x", name: "Team")])

        setup.spaces.send([])
        try await waitUntil { viewModel.context.viewState.rooms.count == 2 }
        #expect(viewModel.context.viewState.space == nil)

        setup.spaces.send([.fixture(id: "!work:x", roomIDs: ["!b:x"])])
        try await waitUntil { viewModel.context.viewState.rooms.map(\.id) == ["!b:x"] }
    }
}

//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Combine
import Foundation

typealias ChatsScreenViewModelType = StateStoreViewModelV2<ChatsScreenViewState, ChatsScreenViewAction>

final class ChatsScreenViewModel: ChatsScreenViewModelType, ChatsScreenViewModelProtocol {
    private let actionsSubject = PassthroughSubject<ChatsScreenViewModelAction, Never>()

    var actionsPublisher: AnyPublisher<ChatsScreenViewModelAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }

    init(clientProxy: ClientProxyProtocol, spaceSelection: SpaceSelection) {
        super.init(initialViewState: ChatsScreenViewState())

        // Filtered here as the provider's other users need every room.
        Publishers.CombineLatest3(clientProxy.roomSummaryProvider.roomsPublisher,
                                  clientProxy.spaceSummaryProvider.spacesPublisher.map(Optional.some).prepend(nil),
                                  spaceSelection.spaceIDPublisher)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] rooms, spaces, selectedSpaceID in
                self?.update(rooms: rooms, spaces: spaces, selectedSpaceID: selectedSpaceID)
            }
            .store(in: &cancellables)

        clientProxy.syncStatePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] syncState in self?.state.syncState = syncState }
            .store(in: &cancellables)
    }

    override func process(viewAction: ChatsScreenViewAction) {
        switch viewAction {
        case .selectRoom(let roomID):
            guard let room = state.rooms.first(where: { $0.id == roomID }) else { return }
            actionsSubject.send(.openRoom(room))
        case .openSettings:
            actionsSubject.send(.openSettings)
        }
    }

    /// Shows every chat when the selected space is unknown, e.g. after leaving it on another device.
    private func update(rooms: [RoomSummary], spaces: [SpaceSummary]?, selectedSpaceID: String?) {
        // Keeps loading rather than flashing every chat before the selected space is known.
        guard selectedSpaceID == nil || spaces != nil else { return }

        let space = spaces?.first { $0.id == selectedSpaceID }
        state.space = space
        state.rooms = if let space { rooms.filter { space.roomIDs.contains($0.id) } } else { rooms }
        state.isLoading = false
    }
}

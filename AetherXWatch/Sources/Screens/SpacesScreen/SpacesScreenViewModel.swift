//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Combine
import Foundation

typealias SpacesScreenViewModelType = StateStoreViewModelV2<SpacesScreenViewState, SpacesScreenViewAction>

final class SpacesScreenViewModel: SpacesScreenViewModelType, SpacesScreenViewModelProtocol {
    private let spaceSelection: SpaceSelection
    private let actionsSubject = PassthroughSubject<SpacesScreenViewModelAction, Never>()

    var actionsPublisher: AnyPublisher<SpacesScreenViewModelAction, Never> {
        actionsSubject.eraseToAnyPublisher()
    }

    init(clientProxy: ClientProxyProtocol, spaceSelection: SpaceSelection) {
        self.spaceSelection = spaceSelection
        super.init(initialViewState: SpacesScreenViewState())

        // The spaces can show before the chats have loaded, just without their unread dots.
        Publishers.CombineLatest3(clientProxy.spaceSummaryProvider.spacesPublisher,
                                  clientProxy.roomSummaryProvider.roomsPublisher.prepend([]),
                                  spaceSelection.spaceIDPublisher)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] spaces, rooms, selectedSpaceID in
                self?.state.spaces = spaces.map { SpaceItem(space: $0, rooms: rooms) }
                // The chats screen shows every chat when the selected space is unknown.
                self?.state.selectedSpaceID = spaces.first { $0.id == selectedSpaceID }?.id
                self?.state.isLoading = false
            }
            .store(in: &cancellables)
    }

    override func process(viewAction: SpacesScreenViewAction) {
        switch viewAction {
        case .selectSpace(let spaceID):
            spaceSelection.select(spaceID)
            actionsSubject.send(.spaceSelected)
        }
    }
}

//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Combine
import SwiftUI

final class SpacesScreenCoordinator: CoordinatorProtocol {
    private let viewModel: SpacesScreenViewModel

    var actionsPublisher: AnyPublisher<SpacesScreenViewModelAction, Never> {
        viewModel.actionsPublisher
    }

    /// Test hook.
    var context: SpacesScreenViewModel.Context {
        viewModel.context
    }

    init(clientProxy: ClientProxyProtocol, spaceSelection: SpaceSelection) {
        viewModel = SpacesScreenViewModel(clientProxy: clientProxy, spaceSelection: spaceSelection)
    }

    func toPresentable() -> AnyView {
        AnyView(SpacesScreen(context: viewModel.context))
    }
}

//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Combine
import MatrixRustSDK

// sourcery: AutoMockable
protocol SpaceSummaryProviderProtocol: AnyObject {
    /// The joined top-level spaces, in the SDK's order. Nothing is published until they have loaded.
    var spacesPublisher: AnyPublisher<[SpaceSummary], Never> { get }
    func start() async
}

final class SpaceSummaryProvider: SpaceSummaryProviderProtocol {
    private let subscribe: (SpaceServiceSpaceFiltersListener) async -> AnyObject
    private let spacesSubject = CurrentValueSubject<[SpaceSummary]?, Never>(nil)

    private var filters: [SpaceFilter] = []
    /// Set before the first `await` so overlapping `start()` calls can't both subscribe.
    private var isStarted = false
    /// Updates stop once this is released.
    // periphery:ignore - retaining purpose
    private var subscription: AnyObject?

    var spacesPublisher: AnyPublisher<[SpaceSummary], Never> {
        spacesSubject.compactMap { $0 }.removeDuplicates().eraseToAnyPublisher()
    }

    convenience init(client: Client) {
        self.init { listener in
            let service = await client.spaceService()
            return await SpaceFiltersSubscription(service: service, handle: service.subscribeToSpaceFilters(listener: listener))
        }
    }

    init(subscribe: @escaping (SpaceServiceSpaceFiltersListener) async -> AnyObject) {
        self.subscribe = subscribe
    }

    func start() async {
        guard !isStarted else { return }
        isStarted = true

        subscription = await subscribe(SDKListener<[SpaceFilterUpdate]>.onMainActor { [weak self] updates in
            self?.handle(updates)
        })
    }

    private func handle(_ updates: [SpaceFilterUpdate]) {
        for update in updates {
            filters.apply(ListDiff(update))
        }
        spacesSubject.send(SpaceSummary.summaries(from: filters))
    }
}

/// Owns the space service with its subscription: the service stops following room changes once it's released.
private final class SpaceFiltersSubscription {
    // periphery:ignore - retaining purpose
    private let service: SpaceService
    private let handle: TaskHandle

    init(service: SpaceService, handle: TaskHandle) {
        self.service = service
        self.handle = handle
    }

    deinit {
        handle.cancel()
    }
}

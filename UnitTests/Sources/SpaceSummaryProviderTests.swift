//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Combine
@testable import AetherXWatch
import MatrixRustSDK
import Testing

@Suite
struct SpaceSummaryProviderTests {
    @Test
    func startingTwiceSubscribesOnce() async {
        let spy = SubscriptionSpy()
        let provider = SpaceSummaryProvider(subscribe: spy.subscribe)

        await provider.start()
        await provider.start()

        #expect(spy.subscribeCount == 1)
        #expect(spy.subscription != nil)
        withExtendedLifetime(provider) { }
    }

    @Test
    func releasingTheProviderReleasesTheSubscription() async {
        let spy = SubscriptionSpy()
        var provider: SpaceSummaryProvider? = SpaceSummaryProvider(subscribe: spy.subscribe)
        await provider?.start()

        provider = nil

        #expect(spy.subscription == nil)
    }

    @Test
    func spacesArePublishedOnceLoadedThenFollowUpdates() async throws {
        let spy = SubscriptionSpy()
        let provider = SpaceSummaryProvider(subscribe: spy.subscribe)
        let published = Recorder<[String]>()
        let cancellable = provider.spacesPublisher.sink { published.values.append($0.map(\.id)) }
        await provider.start()
        #expect(published.values.isEmpty)

        spy.listener?.onUpdate(filterUpdates: [.reset(values: [])])
        try await waitUntil { published.values == [[]] }

        // How the SDK replaces the whole list: as one batch, so no empty list shows in between.
        spy.listener?.onUpdate(filterUpdates: [.clear, .append(values: [.fixture(id: "!a:x", level: 0, descendants: [])])])
        try await waitUntil { published.values == [[], ["!a:x"]] }
        cancellable.cancel()
    }
}

// MARK: - Helpers

private final class SubscriptionSpy {
    private(set) var subscribeCount = 0
    private(set) var listener: SpaceServiceSpaceFiltersListener?
    /// Weak so the tests see whether the provider keeps it alive.
    private(set) weak var subscription: SubscriptionFake?

    func subscribe(_ listener: SpaceServiceSpaceFiltersListener) async -> AnyObject {
        subscribeCount += 1
        self.listener = listener
        let subscription = SubscriptionFake()
        self.subscription = subscription
        return subscription
    }
}

private final class SubscriptionFake { }

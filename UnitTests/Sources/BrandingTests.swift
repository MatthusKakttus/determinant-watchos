//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

@testable import AetherXWatch
import Foundation
import Testing

/// Checks that `Config/Branding.xcconfig` reaches the app. Only exists in the Determinant fork.
@Suite
struct BrandingTests {
    @Test
    func nameComesFromBranding() {
        #expect(WatchStrings.appName == "Determinant")
        #expect(WatchAppSettings.deviceName == "Determinant Watch")
        #expect(WatchAppSettings.userAgent.hasPrefix("DeterminantWatch/"))
    }

    /// A different service name would sign out everyone who is already signed in.
    @Test
    func keychainServiceIsStable() {
        #expect(WatchAppSettings.keychainService == "com.matthusk.determinant.watch.sessions")
    }

    /// `//` starts a comment in xcconfig files, which would cut the URL short.
    @Test
    func websiteURLIsComplete() throws {
        let url = try #require(URL(string: WatchAppSettings.websiteURL))
        #expect(url.scheme == "https")
        #expect(url.host()?.isEmpty == false)
        #expect(WatchAppSettings.oAuthConfiguration.logoUri == "\(WatchAppSettings.websiteURL)/logo.png")
    }
}

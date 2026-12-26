//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Foundation
import MatrixRustSDK

/// Static configuration for the watch app.
nonisolated enum WatchAppSettings {
    static let defaultServerName = "matrix.org"
    static let keychainService = "com.matthusk.determinant.watch.sessions"
    static let userAgent = "DeterminantWatch/0.4.0 (watchOS)"

    /// OAuth client metadata for dynamic registration with the account's MAS.
    /// All URIs share one host, as MAS requires; the redirect is never used by the device-code QR flow.
    // TODO: Replace the example.com placeholders with real pages (site, logo, terms, privacy) on a domain we control.
    static var oAuthConfiguration: OAuthConfiguration {
        OAuthConfiguration(clientName: "Determinant Watch",
                           redirectUri: "https://example.com/determinant-watch/oauth",
                           clientUri: "https://example.com/determinant-watch",
                           logoUri: "https://example.com/determinant-watch/logo.png",
                           tosUri: "https://example.com/determinant-watch/terms",
                           policyUri: "https://example.com/determinant-watch/privacy",
                           staticRegistrations: [:])
    }
}

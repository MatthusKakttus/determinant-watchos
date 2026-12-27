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
    /// The name, bundle ID and website come from `Config/Branding.xcconfig`, through Info.plist.
    static let appName = infoValue("CFBundleDisplayName")
    static let bundleIdentifier = infoValue("CFBundleIdentifier")
    static let websiteURL = infoValue("AppWebsiteURL")
    static let deviceName = "\(appName) Watch"
    static let keychainService = "\(bundleIdentifier).sessions"
    static let userAgent = "\(appName.replacing(" ", with: ""))Watch/\(infoValue("CFBundleShortVersionString")) (watchOS)"

    /// OAuth client metadata for dynamic registration with the account's MAS.
    /// All URIs share one host, as MAS requires; the redirect is never used by the device-code QR flow.
    static var oAuthConfiguration: OAuthConfiguration {
        OAuthConfiguration(clientName: deviceName,
                           redirectUri: "\(websiteURL)/oauth",
                           clientUri: websiteURL,
                           logoUri: "\(websiteURL)/logo.png",
                           tosUri: "\(websiteURL)/terms",
                           policyUri: "\(websiteURL)/privacy",
                           staticRegistrations: [:])
    }

    private static func infoValue(_ key: String) -> String {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String, !value.isEmpty else {
            preconditionFailure("\(key) is missing from Info.plist, check Config/Branding.xcconfig")
        }
        return value
    }
}

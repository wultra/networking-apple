//
// Copyright 2026 Wultra s.r.o.
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
// http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions
// and limitations under the License.
//

import Foundation
import Testing
@testable import WultraPowerAuthNetworking

@Suite("Config")
final class WPNConfigTests {

    @Test("Build URL strips leading slash")
    func buildURLStripsLeadingSlash() {
        let config = WPNConfig(baseUrl: URL(string: "https://example.com/api")!)

        let url = config.buildURL("/v1/action")

        #expect(url.absoluteString == "https://example.com/api/v1/action")
    }

    @Test("Build URL appends relative path")
    func buildURLAppendsRelativePath() {
        let config = WPNConfig(baseUrl: URL(string: "https://example.com/api/")!)

        let url = config.buildURL("v2/items")

        #expect(url.absoluteString == "https://example.com/api/v2/items")
    }

    @Test("Build URL handles both trailing and leading slash")
    func buildURLHandlesBothSlashes() {
        let config = WPNConfig(baseUrl: URL(string: "https://example.com/api/")!)

        let url = config.buildURL("/v1/action")

        #expect(url.absoluteString == "https://example.com/api/v1/action")
    }

    @Test("Build URL handles no trailing and no leading slash")
    func buildURLHandlesNoSlashes() {
        let config = WPNConfig(baseUrl: URL(string: "https://example.com/api")!)

        let url = config.buildURL("v2/items")

        #expect(url.absoluteString == "https://example.com/api/v2/items")
    }

    @Test("Request interceptors default to an empty array")
    func requestInterceptorsDefaultToEmptyArray() {
        let config = WPNConfig(baseUrl: URL(string: "https://example.com/api")!)

        #expect(config.requestInterceptors.isEmpty)
    }

    @Test("Request interceptors are stored in declaration order")
    func requestInterceptorsAreStoredInDeclarationOrder() {
        final class NamedInterceptor: WPNInterceptor {
            let name: String
            init(_ name: String) { self.name = name }
            func processRequest(_ request: NSMutableURLRequest) { }
        }

        let first = NamedInterceptor("first")
        let second = NamedInterceptor("second")
        let config = WPNConfig(baseUrl: URL(string: "https://example.com/api")!, requestInterceptors: [first, second])

        let names = config.requestInterceptors.compactMap { ($0 as? NamedInterceptor)?.name }
        #expect(names == ["first", "second"])
    }

    @Test("Default userAgentProvider uses WPNDefaultUserAgentProvider")
    func defaultUserAgentProviderUsesLibraryDefault() throws {
        let config = WPNConfig(baseUrl: URL(string: "https://example.com/api")!)

        #expect(config.userAgentProvider is WPNDefaultUserAgentProvider)
        let value = try #require(config.userAgentProvider.getUserAgent())
        #expect(value.hasPrefix("PowerAuthNetworking/\(WPNConstants.sdkVersionName) ("))
    }

    @Test("Custom userAgentProvider is preserved")
    func customUserAgentProviderIsPreserved() {
        let customConfig = WPNConfig(
            baseUrl: URL(string: "https://example.com/api")!,
            userAgentProvider: StaticUserAgentProvider("MyApp/2.0")
        )
        let nilConfig = WPNConfig(
            baseUrl: URL(string: "https://example.com/api")!,
            userAgentProvider: StaticUserAgentProvider(nil)
        )

        #expect(customConfig.userAgentProvider.getUserAgent() == "MyApp/2.0")
        #expect(nilConfig.userAgentProvider.getUserAgent() == nil)
    }

    @Test("Deprecated userAgent initializer preserves behavior via provider and round-trips through userAgent property")
    @available(*, deprecated)
    func deprecatedUserAgentInitializerPreservesBehavior() throws {
        let customConfig = WPNConfig(baseUrl: URL(string: "https://example.com/api")!, userAgent: .custom("Legacy/1.0"))
        let systemConfig = WPNConfig(baseUrl: URL(string: "https://example.com/api")!, userAgent: .systemDefault)
        let defaultConfig = WPNConfig(baseUrl: URL(string: "https://example.com/api")!, userAgent: .libraryDefault)
        let providerConfig = WPNConfig(
            baseUrl: URL(string: "https://example.com/api")!,
            userAgentProvider: StaticUserAgentProvider("Provider/1.0")
        )

        #expect(customConfig.userAgentProvider.getUserAgent() == "Legacy/1.0")
        #expect(systemConfig.userAgentProvider.getUserAgent() == nil)
        let defaultValue = try #require(defaultConfig.userAgentProvider.getUserAgent())
        #expect(defaultValue.hasPrefix("PowerAuthNetworking/\(WPNConstants.sdkVersionName) ("))

        // Deprecated property preserves legacy WPNUserAgent values and falls back to .libraryDefault for provider-based configs
        if case .custom(let value) = customConfig.userAgent {
            #expect(value == "Legacy/1.0")
        } else {
            Issue.record("Expected .custom(\"Legacy/1.0\")")
        }
        if case .systemDefault = systemConfig.userAgent {} else { Issue.record("Expected .systemDefault") }
        if case .libraryDefault = defaultConfig.userAgent {} else { Issue.record("Expected .libraryDefault") }
        if case .libraryDefault = providerConfig.userAgent {} else { Issue.record("Expected .libraryDefault") }
    }

    // MARK: - Helpers

    private struct StaticUserAgentProvider: WPNUserAgentProvider {
        private let value: String?

        init(_ value: String?) {
            self.value = value
        }

        func getUserAgent() -> String? {
            value
        }
    }
}

@Suite("SSL validation")
final class WPNSSLValidationStrategyTests {

    @Test("Default strategy uses default handling")
    func defaultStrategyUsesDefaultHandling() {
        var disposition: URLSession.AuthChallengeDisposition?

        WPNSSLValidationStrategy.default.validate(challenge: makeChallenge()) { resolvedDisposition, _ in
            disposition = resolvedDisposition
        }

        #expect(disposition == .performDefaultHandling)
    }

    @Test("No-validation falls back when trust is missing")
    func noValidationFallsBackWhenTrustIsMissing() {
        var disposition: URLSession.AuthChallengeDisposition?

        WPNSSLValidationStrategy.noValidation.validate(challenge: makeChallenge()) { resolvedDisposition, _ in
            disposition = resolvedDisposition
        }

        #expect(disposition == .performDefaultHandling)
    }

    @Test("SSL pinning accepts validated challenge")
    func sslPinningAcceptsValidatedChallenge() {
        var disposition: URLSession.AuthChallengeDisposition?

        WPNSSLValidationStrategy.sslPinning(DummyPinningProvider(shouldValidate: true))
            .validate(challenge: makeChallenge()) { resolvedDisposition, _ in
                disposition = resolvedDisposition
            }

        #expect(disposition == .performDefaultHandling)
    }

    @Test("SSL pinning rejects invalid challenge")
    func sslPinningRejectsInvalidChallenge() {
        var disposition: URLSession.AuthChallengeDisposition?

        WPNSSLValidationStrategy.sslPinning(DummyPinningProvider(shouldValidate: false))
            .validate(challenge: makeChallenge()) { resolvedDisposition, _ in
                disposition = resolvedDisposition
            }

        #expect(disposition == .cancelAuthenticationChallenge)
    }

    // MARK: - Helpers

    private func makeChallenge() -> URLAuthenticationChallenge {
        let protectionSpace = URLProtectionSpace(
            host: "example.com",
            port: 443,
            protocol: "https",
            realm: nil,
            authenticationMethod: NSURLAuthenticationMethodServerTrust
        )

        return URLAuthenticationChallenge(
            protectionSpace: protectionSpace,
            proposedCredential: nil,
            previousFailureCount: 0,
            failureResponse: nil,
            error: nil,
            sender: DummyChallengeSender()
        )
    }

    private final class DummyPinningProvider: WPNPinningProvider {
        private let shouldValidate: Bool

        init(shouldValidate: Bool) {
            self.shouldValidate = shouldValidate
        }

        func validate(challenge: URLAuthenticationChallenge) -> Bool {
            shouldValidate
        }
    }

    private final class DummyChallengeSender: NSObject, URLAuthenticationChallengeSender {
        func use(_ credential: URLCredential, for challenge: URLAuthenticationChallenge) { }
        func continueWithoutCredential(for challenge: URLAuthenticationChallenge) { }
        func cancel(_ challenge: URLAuthenticationChallenge) { }
        func performDefaultHandling(for challenge: URLAuthenticationChallenge) { }
        func rejectProtectionSpaceAndContinue(with challenge: URLAuthenticationChallenge) { }
    }
}

//
// Copyright 2021 Wultra s.r.o.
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

/// Configuration of the library.
public struct WPNConfig {
    
    /// Base URL for service requests.
    public let baseUrl: URL
    
    /// SSL validation strategy for the request.
    public let sslValidation: WPNSSLValidationStrategy
    
    /// The timeout interval to use when waiting for backend data.
    ///
    /// Value can be overridden for each `post` call in `WPNNetworkingService`.
    /// Default value is 20.
    public let timeoutIntervalForRequest: TimeInterval
    
    /// Provider that supplies the content of the User-Agent request header.
    ///
    /// Note that this value can be overridden in each request by setting the User-Agent header.
    public let userAgentProvider: WPNUserAgentProvider

    /// Deprecated `User-Agent` configuration property.
    ///
    /// - Warning: This property is deprecated and will be removed in an upcoming major release.
    ///   Use ``userAgentProvider`` instead. When initialized via the deprecated `userAgent`
    ///   initializer, this property returns the provided `WPNUserAgent`; otherwise it returns
    ///   `.libraryDefault`.
    @available(*, deprecated, message: "Use userAgentProvider instead. Will be removed in an upcoming major release.")
    public var userAgent: WPNUserAgent {
        (userAgentProvider as? WPNLegacyUserAgentProvider)?.userAgent ?? .libraryDefault
    }

    /// Interceptors applied, in declaration order, to the final mutable request before it is sent
    /// via `URLSession`. Default value is an empty array. See `WPNInterceptor` for details.
    public let requestInterceptors: [WPNInterceptor]

    /// Enables standard `URLSession` redirects. Defaults to `false`; an unfollowed redirect
    /// is reported as `WPNErrorReason.network_errorStatusCode`. Prefer pointing `baseUrl`
    /// and endpoint paths directly at the final destination.
    /// A `WPNResponseDelegate` can veto individual redirects when enabled.
    ///
    /// - Warning: When enabled, custom headers (including `X-PowerAuth-*`) may be forwarded
    ///   to another host or over plain HTTP if allowed by `URLSession` and App Transport Security.
    ///   `URLSession` may also change the request method. Enable this only for trusted destinations.
    public let followRedirects: Bool

    /// Create instance of the config
    /// - Parameters:
    ///   - baseUrl: Base URL for service requests.
    ///   - sslValidation: SSL validation strategy for the request.
    ///                    Default value is `.default`
    ///   - timeoutIntervalForRequest: The timeout interval to use when waiting for backend data.
    ///                                Value can be overridden for each `post` call in `WPNNetworkingService`.
    ///                                Default value is 20.
    ///   - userAgentProvider: Provider for the default User-Agent request header.
    ///                        Value can be overridden in each `post` call in the `WPNNetworkingService` by setting the User-Agent header.
    ///                        When `nil`, ``WPNDefaultUserAgentProvider`` is used. Default value is `nil`.
    ///   - requestInterceptors: Interceptors applied, in declaration order, before the request is sent.
    ///                          Default value is an empty array.
    ///   - followRedirects: Whether to opt in to standard `URLSession` redirects. Defaults to `false`.
    public init(
        baseUrl: URL,
        sslValidation: WPNSSLValidationStrategy = .default,
        timeoutIntervalForRequest: TimeInterval = 20,
        userAgentProvider: WPNUserAgentProvider? = nil,
        requestInterceptors: [WPNInterceptor] = [],
        followRedirects: Bool = false
    ) {
        self.baseUrl = baseUrl
        self.sslValidation = sslValidation
        self.timeoutIntervalForRequest = timeoutIntervalForRequest
        self.userAgentProvider = userAgentProvider ?? WPNDefaultUserAgentProvider()
        self.requestInterceptors = requestInterceptors
        self.followRedirects = followRedirects
    }
    
    func buildURL(_ endpoint: String) -> URL {
        
        var relativePath = endpoint
        var url = baseUrl
        
        // if relative path starts with "/", lets remove it to create valid URL
        if relativePath.hasPrefix("/") {
            relativePath.removeFirst()
        }
        
        url.appendPathComponent(relativePath)
        
        return url
    }
}

// MARK: - Deprecated

public extension WPNConfig {

    /// Create instance of the config with a legacy `WPNUserAgent` value.
    ///
    /// - Warning: Deprecated. Use `init(baseUrl:sslValidation:timeoutIntervalForRequest:userAgentProvider:requestInterceptors:followRedirects:)` instead.
    ///   This initializer will be removed in an upcoming major release.
    /// - Parameters:
    ///   - baseUrl: Base URL for service requests.
    ///   - sslValidation: SSL validation strategy for the request.
    ///                    Default value is `.default`
    ///   - timeoutIntervalForRequest: The timeout interval to use when waiting for backend data.
    ///                                Value can be overridden for each `post` call in `WPNNetworkingService`.
    ///                                Default value is 20.
    ///   - userAgent: Default User-Agent request header.
    ///                Value can be overridden in each `post` call in the `WPNNetworkingService` by setting the User-Agent header.
    ///   - requestInterceptors: Interceptors applied, in declaration order, before the request is sent.
    ///                          Default value is an empty array.
    ///   - followRedirects: Whether to opt in to standard `URLSession` redirects. Defaults to `false`.
    @available(*, deprecated, message: "Use init(baseUrl:sslValidation:timeoutIntervalForRequest:userAgentProvider:requestInterceptors:followRedirects:) instead. Will be removed in an upcoming major release.")
    init(
        baseUrl: URL,
        sslValidation: WPNSSLValidationStrategy = .default,
        timeoutIntervalForRequest: TimeInterval = 20,
        userAgent: WPNUserAgent,
        requestInterceptors: [WPNInterceptor] = [],
        followRedirects: Bool = false
    ) {
        self.init(
            baseUrl: baseUrl,
            sslValidation: sslValidation,
            timeoutIntervalForRequest: timeoutIntervalForRequest,
            userAgentProvider: WPNLegacyUserAgentProvider(userAgent),
            requestInterceptors: requestInterceptors,
            followRedirects: followRedirects
        )
    }
}

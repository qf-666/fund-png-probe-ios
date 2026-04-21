import Foundation
import UIKit

enum ProbeEndpoint: String, CaseIterable, Identifiable {
    case directJ4 = "直连 j4"
    case proxy = "代理 bronze-fire.exe.xyz"

    var id: String { rawValue }

    func url(for code: String, cacheSeed: String) -> URL? {
        let trimmedCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCode.isEmpty else { return nil }

        switch self {
        case .directJ4:
            // Upstream base: https://j4.dfcfw.com/charts/pic6/
            var components = URLComponents()
            components.scheme = "https"
            components.host = "j4.dfcfw.com"
            components.path = "/charts/pic6/\(trimmedCode).png"
            components.queryItems = [
                URLQueryItem(name: "t", value: cacheSeed)
            ]
            return components.url

        case .proxy:
            let baseURL = URL(string: "https://bronze-fire.exe.xyz/fund-manager-ios/valuation-png/\(trimmedCode).png")!
            guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
                return baseURL
            }
            components.queryItems = [
                URLQueryItem(name: "t", value: cacheSeed)
            ]
            return components.url
        }
    }
}

enum ProbeSessionMode: String, CaseIterable, Identifiable {
    case shared = "shared"
    case ephemeral = "ephemeral"

    var id: String { rawValue }
}

enum ProbeRenderMode: String, CaseIterable, Identifiable {
    case downloadOnly = "只下载"
    case decodeAndDisplay = "下载并解码"

    var id: String { rawValue }
}

struct ProbeHistoryItem: Identifiable, Hashable {
    let id = UUID()
    let timestamp: Date
    let endpoint: ProbeEndpoint
    let attempt: Int
    let sessionMode: ProbeSessionMode
    let renderMode: ProbeRenderMode
    let urlText: String
    let statusCode: Int?
    let contentType: String?
    let byteCount: Int
    let didDecode: Bool
    let errorMessage: String?
}

private struct ProbeFetchOutcome {
    let url: URL
    let statusCode: Int?
    let contentType: String?
    let byteCount: Int
    let image: UIImage?
    let errorMessage: String?
}

@MainActor
final class PNGProbeLoader: ObservableObject {
    @Published private(set) var image: UIImage?
    @Published private(set) var isLoading = false
    @Published private(set) var lastURL = "--"
    @Published private(set) var lastStatusCode: Int?
    @Published private(set) var lastContentType = "--"
    @Published private(set) var lastByteCount = 0
    @Published private(set) var lastError = "--"
    @Published private(set) var lastAttempt = 0
    @Published private(set) var history: [ProbeHistoryItem] = []

    private var task: Task<Void, Never>?
    private var generation = 0

    func runSingleRequest(
        code: String,
        endpoint: ProbeEndpoint,
        sessionMode: ProbeSessionMode,
        renderMode: ProbeRenderMode
    ) {
        startRun(
            code: code,
            endpoint: endpoint,
            sessionMode: sessionMode,
            renderMode: renderMode,
            repeatCount: 1
        )
    }

    func runSequentialStress(
        code: String,
        endpoint: ProbeEndpoint,
        sessionMode: ProbeSessionMode,
        renderMode: ProbeRenderMode,
        repeatCount: Int = 20
    ) {
        startRun(
            code: code,
            endpoint: endpoint,
            sessionMode: sessionMode,
            renderMode: renderMode,
            repeatCount: max(1, repeatCount)
        )
    }

    func clear() {
        task?.cancel()
        task = nil
        generation += 1
        image = nil
        isLoading = false
        lastURL = "--"
        lastStatusCode = nil
        lastContentType = "--"
        lastByteCount = 0
        lastError = "--"
        lastAttempt = 0
        history = []
    }

    private func startRun(
        code: String,
        endpoint: ProbeEndpoint,
        sessionMode: ProbeSessionMode,
        renderMode: ProbeRenderMode,
        repeatCount: Int
    ) {
        task?.cancel()
        generation += 1
        let currentGeneration = generation

        isLoading = true
        image = nil
        history = []
        lastError = "--"
        lastAttempt = 0

        task = Task { [weak self] in
            guard let self else { return }
            await self.performRun(
                code: code,
                endpoint: endpoint,
                sessionMode: sessionMode,
                renderMode: renderMode,
                repeatCount: repeatCount,
                generation: currentGeneration
            )
        }
    }

    private func performRun(
        code: String,
        endpoint: ProbeEndpoint,
        sessionMode: ProbeSessionMode,
        renderMode: ProbeRenderMode,
        repeatCount: Int,
        generation currentGeneration: Int
    ) async {
        defer {
            if generation == currentGeneration {
                isLoading = false
                task = nil
            }
        }

        for attempt in 1...repeatCount {
            guard !Task.isCancelled, generation == currentGeneration else { return }
            let cacheSeed = "\(Int(Date().timeIntervalSince1970))-\(attempt)"

            do {
                guard let url = endpoint.url(for: code, cacheSeed: cacheSeed) else {
                    throw URLError(.badURL)
                }
                lastURL = url.absoluteString

                let outcome = try await Self.fetch(
                    url: url,
                    sessionMode: sessionMode,
                    renderMode: renderMode
                )

                guard generation == currentGeneration else { return }

                lastURL = outcome.url.absoluteString
                lastStatusCode = outcome.statusCode
                lastContentType = outcome.contentType ?? "--"
                lastByteCount = outcome.byteCount
                lastAttempt = attempt
                lastError = outcome.errorMessage ?? "--"
                image = outcome.image

                appendHistory(
                    ProbeHistoryItem(
                        timestamp: Date(),
                        endpoint: endpoint,
                        attempt: attempt,
                        sessionMode: sessionMode,
                        renderMode: renderMode,
                        urlText: outcome.url.absoluteString,
                        statusCode: outcome.statusCode,
                        contentType: outcome.contentType,
                        byteCount: outcome.byteCount,
                        didDecode: outcome.image != nil,
                        errorMessage: outcome.errorMessage
                    )
                )
            } catch {
                guard generation == currentGeneration else { return }

                lastAttempt = attempt
                lastStatusCode = nil
                lastContentType = "--"
                lastByteCount = 0
                image = nil
                lastError = String(describing: error)

                appendHistory(
                    ProbeHistoryItem(
                        timestamp: Date(),
                        endpoint: endpoint,
                        attempt: attempt,
                        sessionMode: sessionMode,
                        renderMode: renderMode,
                        urlText: lastURL,
                        statusCode: nil,
                        contentType: nil,
                        byteCount: 0,
                        didDecode: false,
                        errorMessage: String(describing: error)
                    )
                )
            }
        }
    }

    private func appendHistory(_ item: ProbeHistoryItem) {
        history.insert(item, at: 0)
        if history.count > 30 {
            history = Array(history.prefix(30))
        }
    }

    nonisolated private static func fetch(
        url: URL,
        sessionMode: ProbeSessionMode,
        renderMode: ProbeRenderMode
    ) async throws -> ProbeFetchOutcome {
        let request = makeRequest(url: url)
        let session = session(for: sessionMode)
        let (data, response) = try await session.data(for: request)

        let http = response as? HTTPURLResponse
        let statusCode = http?.statusCode
        let contentType = http?.value(forHTTPHeaderField: "Content-Type") ?? response.mimeType

        var image: UIImage?
        var errorMessage: String?

        if let statusCode, !(200..<300).contains(statusCode) {
            errorMessage = "HTTP \(statusCode)"
        } else if renderMode == .decodeAndDisplay {
            image = UIImage(data: data)
            if image == nil {
                errorMessage = "图片解码失败"
            }
        }

        return ProbeFetchOutcome(
            url: url,
            statusCode: statusCode,
            contentType: contentType,
            byteCount: data.count,
            image: image,
            errorMessage: errorMessage
        )
    }

    nonisolated private static func makeRequest(url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148",
            forHTTPHeaderField: "User-Agent"
        )
        return request
    }

    nonisolated private static func session(for mode: ProbeSessionMode) -> URLSession {
        switch mode {
        case .shared:
            return .shared
        case .ephemeral:
            let configuration = URLSessionConfiguration.ephemeral
            configuration.urlCache = nil
            configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
            configuration.httpCookieStorage = nil
            configuration.httpCookieAcceptPolicy = .never
            configuration.httpShouldSetCookies = false
            configuration.urlCredentialStorage = nil
            configuration.waitsForConnectivity = false
            configuration.timeoutIntervalForRequest = 20
            configuration.timeoutIntervalForResource = 30
            return URLSession(configuration: configuration)
        }
    }
}

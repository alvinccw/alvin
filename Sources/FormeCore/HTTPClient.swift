import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct HTTPFailure: Error {
    var status: Int
}

actor HTTPClient {
    private let session: URLSession
    private var inFlight = 0
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private let limit: Int

    init(limit: Int = 6) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 12
        configuration.timeoutIntervalForResource = 20
        configuration.httpAdditionalHeaders = ["Accept": "application/json"]
        session = URLSession(configuration: configuration)
        self.limit = limit
    }

    func data(_ request: URLRequest) async throws -> Data {
        await acquire()
        defer { release() }
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw HTTPFailure(status: http.statusCode)
        }
        if data.first == UInt8(ascii: "<") {
            throw HTTPFailure(status: -1)
        }
        return data
    }

    private func acquire() async {
        if inFlight < limit {
            inFlight += 1
            return
        }
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            waiters.append(continuation)
        }
    }

    private func release() {
        if waiters.isEmpty {
            inFlight -= 1
        } else {
            waiters.removeFirst().resume()
        }
    }
}

enum FormeHTTP {
    static let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1"

    static func request(url: URL, clientID: String?, timeout: TimeInterval) -> URLRequest {
        var request = URLRequest(url: url)
        request.timeoutInterval = timeout
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let clientID {
            request.setValue(clientID, forHTTPHeaderField: "x-fr-clientid")
        }
        return request
    }
}

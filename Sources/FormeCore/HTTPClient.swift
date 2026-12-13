import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct HTTPFailure: Error {
    var status: Int
}

actor HTTPClient {
    private struct Waiter {
        var id: UUID
        var continuation: CheckedContinuation<Void, Error>
    }

    private let session: URLSession
    private var inFlight = 0
    private var waiters: [Waiter] = []
    private let limit: Int

    init(limit: Int = 12) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 12
        configuration.timeoutIntervalForResource = 20
        configuration.httpAdditionalHeaders = ["Accept": "application/json"]
        session = URLSession(configuration: configuration)
        self.limit = limit
    }

    func data(_ request: URLRequest) async throws -> Data {
        try await acquire()
        defer { release() }
        try Task.checkCancellation()
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw HTTPFailure(status: http.statusCode)
        }
        if data.first == UInt8(ascii: "<") {
            throw HTTPFailure(status: -1)
        }
        return data
    }

    /// A cancelled search must leave the queue. Resuming the same continuation twice crashes the process.
    private func acquire() async throws {
        try Task.checkCancellation()
        if inFlight < limit {
            inFlight += 1
            return
        }
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                if Task.isCancelled {
                    continuation.resume(throwing: CancellationError())
                    return
                }
                waiters.append(Waiter(id: id, continuation: continuation))
            }
        } onCancel: {
            Task { await self.cancelWait(id) }
        }
    }

    private func cancelWait(_ id: UUID) {
        guard let index = waiters.firstIndex(where: { $0.id == id }) else { return }
        waiters.remove(at: index).continuation.resume(throwing: CancellationError())
    }

    private func release() {
        guard !waiters.isEmpty else {
            inFlight = max(0, inFlight - 1)
            return
        }
        waiters.removeFirst().continuation.resume()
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

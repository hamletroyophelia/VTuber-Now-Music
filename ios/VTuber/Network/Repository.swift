#if os(iOS)
import Foundation

private final class Redirects: NSObject, URLSessionTaskDelegate {
    let endpoint: Endpoint

    init(_ endpoint: Endpoint) { self.endpoint = endpoint }

    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        guard let destination = request.url, endpoint.allowsRedirect(to: destination),
              response.url == endpoint.url else {
            completionHandler(nil)
            return
        }
        completionHandler(request)
    }
}

private actor Transport {
    let session: URLSession
    private var last = [String: Date]()
    private var retryAfter = [String: Date]()

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieStorage = nil
        config.httpShouldSetCookies = false
        config.urlCredentialStorage = nil
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.timeoutIntervalForRequest = 14
        config.timeoutIntervalForResource = 35
        config.httpMaximumConnectionsPerHost = 1
        session = URLSession(configuration: config)
    }

    func get(_ endpoint: Endpoint) async throws -> Data {
        guard let url = endpoint.url, let host = url.host, url.scheme == "https" else { throw SourceError.invalid }
        if let next = retryAfter[host], next > Date() { throw SourceError.throttled }
        if let previous = last[host] {
            let delay = min(1, 0.8 - Date().timeIntervalSince(previous))
            if delay > 0 { try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000)) }
        }
        try Task.checkCancellation()
        last[host] = Date()
        var request = URLRequest(url: url)
        request.setValue("text/html, application/json, application/rss+xml, application/xml, text/xml", forHTTPHeaderField: "Accept")
        let (stream, response) = try await session.bytes(for: request, delegate: Redirects(endpoint))
        guard let http = response as? HTTPURLResponse, let end = http.url,
              end == url || endpoint.allowsRedirect(to: end) else {
            stream.task.cancel()
            throw SourceError.identity
        }
        if http.statusCode != 200 {
            stream.task.cancel()
            switch http.statusCode {
            case 401, 403: throw SourceError.restricted
            case 429:
                let wait = TimeInterval(http.value(forHTTPHeaderField: "Retry-After") ?? "") ?? 60
                retryAfter[host] = Date().addingTimeInterval(max(60, wait))
                throw SourceError.throttled
            default: throw SourceError.unavailable
            }
        }
        let limit = 12 * 1024 * 1024
        guard response.expectedContentLength <= Int64(limit) else {
            stream.task.cancel()
            throw SourceError.tooLarge
        }
        var data = Data()
        for try await byte in stream {
            if data.count == limit { stream.task.cancel(); throw SourceError.tooLarge }
            data.append(byte)
        }
        return data
    }
}

/// The UI always starts with the read-only archive and merges the persistent
/// delta. A bad file is kept intact for recovery instead of being overwritten.
actor Repository {
    static let shared = Repository()
    private let client = Transport()
    private var cache = Archive()
    private var location: URL?
    private var restored = false
    private var busy = false
    private var bulletinFile: URL?
    private var latestGuide: Bulletin?
    private var updatingGuide = false
    private var waiting = [CheckedContinuation<GuideUpdate, Never>]()

    func restoreBulletin(at now: Int64) -> Bulletin {
        if let latestGuide { return latestGuide }
        let fm = FileManager.default
        var feed = Bulletin.offline
        do {
            let directory = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                       appropriateFor: nil, create: true)
            let file = directory.appendingPathComponent("bulletin-v1.json")
            if fm.fileExists(atPath: file.path) {
                let handle = try FileHandle(forReadingFrom: file)
                defer { try? handle.close() }
                let bytes = try handle.read(upToCount: GuideCache.byteLimit + 1) ?? Data()
                let cache = try? GuideCache.recover(bytes, now: now, over: feed)
                if let cache { feed = cache.feed }
                if cache?.rejected.isEmpty != true {
                    // An interrupted write or schema error must not prevent
                    // future refreshes. Retain the original before replacing it.
                    let backup = directory.appendingPathComponent("bulletin-v1.recovery")
                    if !fm.fileExists(atPath: backup.path) {
                        try fm.copyItem(at: file, to: backup)
                    }
                }
            }
            bulletinFile = file
        } catch {
            // File protection or a full disk can prevent recovery. Continue
            // in memory and never overwrite an unreadable on-disk guide.
            bulletinFile = nil
        }
        latestGuide = feed
        return feed
    }

    /// The repository owns the newest guide across iPad windows. A second
    /// window joins the in-flight request instead of writing its older cache.
    func refreshGuide(force: Bool, publish: @escaping @Sendable (Bulletin) async -> Void) async -> GuideUpdate {
        if updatingGuide {
            return await withCheckedContinuation { waiting.append($0) }
        }
        let now = Int64(Date().timeIntervalSince1970)
        let feed = restoreBulletin(at: now)
        updatingGuide = true
        let transport = client
        var out = await GuideRefresh.execute(from: feed, at: now, force: force, publish: publish) { source in
            let bytes = try await transport.get(.bulletin(source))
            guard let text = String(data: bytes, encoding: .utf8) else { throw SourceError.invalid }
            return text
        }
        if out.updated > 0 {
            latestGuide = out.feed
            do {
                guard let url = bulletinFile else { throw SourceError.unavailable }
                let bytes = try JSONEncoder().encode(out.feed)
                guard bytes.count <= GuideCache.byteLimit else { throw SourceError.tooLarge }
                try bytes.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            } catch {
                out.cacheFailure = true
            }
        }
        updatingGuide = false
        for waiter in waiting { waiter.resume(returning: out) }
        waiting = []
        return out
    }

    func restore() -> UpdateResult {
        if restored { return UpdateResult(update: cache) }
        restored = true
        do {
            let fm = FileManager.default
            let directory = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                       appropriateFor: nil, create: true)
            let file = directory.appendingPathComponent("observations-v1.json")
            if fm.fileExists(atPath: file.path) {
                cache = try CacheEnvelope.decode(Data(contentsOf: file), people: Library.people, today: UTC.today)
            }
            location = file
            return UpdateResult(update: cache)
        } catch {
            location = nil
            return UpdateResult(message: "本地历史读取失败，原文件已保留。此次更新仅在内存中生效。")
        }
    }

    func refresh(artist: Artist?, metric: Metric, priority: Set<String>,
                 progress: @escaping @Sendable (Int, Int) async -> Void) async -> UpdateResult {
        guard !busy else { return UpdateResult(message: "正在更新其他记录") }
        busy = true
        defer { busy = false }
        let people = Library.people
        let jobs = FetchJob.jobs(for: artist, metric: metric, priority: priority, people: people)
        let transport = client
        var result = await Refresh.execute(jobs: jobs, cached: cache, people: people,
                                           now: { Date().timeIntervalSince1970 }, progress: progress,
                                           request: { try await transport.get($0) })
        if !result.update.records.isEmpty || !result.update.catalogues.isEmpty {
            persist(&result)
        }
        return result
    }

    func importHistory(_ url: URL, existing: Archive) -> UpdateResult {
        guard !busy else { return UpdateResult(message: "正在更新其他记录") }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            let data = try handle.read(upToCount: HistoryExchange.byteLimit + 1) ?? Data()
            let update = try HistoryExchange.imported(data, existing: existing, people: Library.people, today: UTC.today)
            guard update.count != 0 else { return UpdateResult(message: "没有需要补充的记录") }
            var result = UpdateResult(update: update, message: "已补充 \(update.count) 条历史记录")
            persist(&result)
            return result
        } catch SourceError.tooLarge {
            return UpdateResult(message: "文件超过 24 MB，未导入")
        } catch {
            return UpdateResult(message: "无法读取此历史文件，现有记录未更改")
        }
    }

    private func persist(_ result: inout UpdateResult) {
        var next = cache
        next.merge(result.update)
        do {
            guard let file = location else { throw SourceError.unavailable }
            let data = try JSONEncoder().encode(CacheEnvelope(archive: next))
            try data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            cache = next
        } catch {
            result.message += "。未能写入本地文件，原记录已保留。"
        }
    }
}
#endif

import Foundation
import SwiftUI

@MainActor
final class NewsStore: ObservableObject {
    @Published private(set) var articles: [Article] = []
    @Published private(set) var saved: [Article] = []
    @Published private(set) var readIDs: Set<String> = []
    @Published private(set) var newIDs: Set<String> = []
    @Published private(set) var isLoading = false
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var failedFeeds = 0

    private let dir: URL
    private let keepDays: Double = 14

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        dir = base.appendingPathComponent("NewsWorld", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        articles = Self.read([Article].self, from: dir.appendingPathComponent("articles.json")) ?? []
        saved = Self.read([Article].self, from: dir.appendingPathComponent("saved.json")) ?? []
        readIDs = Set(Self.read([String].self, from: dir.appendingPathComponent("read.json")) ?? [])
        lastUpdated = UserDefaults.standard.object(forKey: "lastUpdated") as? Date
    }

    // MARK: Refresh

    var isStale: Bool {
        guard let last = lastUpdated else { return true }
        return Date().timeIntervalSince(last) > 15 * 60
    }

    func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        let sources = FeedSources.all
        let results: [[Article]] = await withTaskGroup(of: [Article].self) { group -> [[Article]] in
            for s in sources {
                group.addTask { await FeedLoader.fetch(s) }
            }
            var all: [[Article]] = []
            for await r in group { all.append(r) }
            return all
        }
        failedFeeds = results.filter { $0.isEmpty }.count

        let fetched = results.flatMap { $0 }
        if fetched.isEmpty { return }   // offline: keep what we have

        let oldIDs = Set(articles.map { $0.id })
        var merged: [String: Article] = [:]
        for a in articles { merged[a.id] = a }
        var fresh: Set<String> = []
        for a in fetched {
            if merged[a.id] == nil && !oldIDs.isEmpty { fresh.insert(a.id) }
            merged[a.id] = a
        }

        let cutoff = Date().addingTimeInterval(-keepDays * 86400)
        let savedIDs = Set(saved.map { $0.id })
        var list = merged.values.filter { $0.date > cutoff || savedIDs.contains($0.id) }
        list.sort { $0.date > $1.date }
        if list.count > 3000 { list = Array(list.prefix(3000)) }

        articles = list
        newIDs = fresh
        lastUpdated = Date()
        UserDefaults.standard.set(lastUpdated, forKey: "lastUpdated")
        write(articles, name: "articles.json")
    }

    // MARK: Read / saved

    func isRead(_ a: Article) -> Bool { readIDs.contains(a.id) }
    func isSaved(_ a: Article) -> Bool { saved.contains { $0.id == a.id } }

    func markRead(_ a: Article) {
        if readIDs.insert(a.id).inserted { persistRead() }
    }

    func toggleRead(_ a: Article) {
        if readIDs.contains(a.id) { readIDs.remove(a.id) } else { readIDs.insert(a.id) }
        persistRead()
    }

    func markAllRead(_ list: [Article]) {
        for a in list { readIDs.insert(a.id) }
        persistRead()
    }

    func toggleSaved(_ a: Article) {
        if let i = saved.firstIndex(where: { $0.id == a.id }) {
            saved.remove(at: i)
        } else {
            saved.insert(a, at: 0)
        }
        write(saved, name: "saved.json")
    }

    func unreadCount(category: String?) -> Int {
        articles.filter { !readIDs.contains($0.id) && (category == nil || $0.category == category) }.count
    }

    private func persistRead() {
        // keep the list from growing forever
        if readIDs.count > 20000 { readIDs = Set(articles.map { $0.id }.filter { readIDs.contains($0) }) }
        write(Array(readIDs), name: "read.json")
    }

    // MARK: Disk

    private static func read<T: Decodable>(_ type: T.Type, from url: URL) -> T? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        return try? dec.decode(T.self, from: data)
    }

    private func write<T: Encodable>(_ value: T, name: String) {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        if let data = try? enc.encode(value) {
            try? data.write(to: dir.appendingPathComponent(name), options: .atomic)
        }
    }
}

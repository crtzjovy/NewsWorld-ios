import Foundation

enum FeedLoader {
    private static let userAgent =
        "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1 NewsWorld/1.0"

    /// Downloads one feed. Tries https first, then the original address. Returns [] on failure.
    static func fetch(_ source: FeedSource) async -> [Article] {
        var candidates = [source.url]
        if source.url.hasPrefix("http://") {
            candidates.insert("https://" + source.url.dropFirst(7), at: 0)
        }
        for address in candidates {
            guard let url = URL(string: address) else { continue }
            var request = URLRequest(url: url, timeoutInterval: 15)
            request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
            request.setValue("application/rss+xml, application/atom+xml, application/xml, text/xml, */*",
                             forHTTPHeaderField: "Accept")
            guard let (data, response) = try? await URLSession.shared.data(for: request) else { continue }
            if let http = response as? HTTPURLResponse, http.statusCode >= 400 { continue }
            let items = FeedParser.parse(data: data)
            if items.isEmpty { continue }
            let now = Date()
            return items.prefix(40).map { item in
                Article(id: item.link,
                        title: item.title,
                        summary: item.summary,
                        link: item.link,
                        imageURL: item.image,
                        source: source.name,
                        category: source.category,
                        region: source.region,
                        date: min(item.date ?? now, now))
            }
        }
        return []
    }
}

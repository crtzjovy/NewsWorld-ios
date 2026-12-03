import Foundation

/// Small RSS / Atom / RDF parser.
final class FeedParser: NSObject, XMLParserDelegate {
    struct Item {
        var title = ""
        var summary = ""
        var link = ""
        var image: String?
        var date: Date?
    }

    private var items: [Item] = []
    private var current = Item()
    private var inItem = false
    private var text = ""

    static func parse(data: Data) -> [Item] {
        let handler = FeedParser()
        let parser = XMLParser(data: data)
        parser.delegate = handler
        parser.shouldProcessNamespaces = false
        parser.parse()
        return handler.items
    }

    // MARK: XMLParserDelegate

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        let n = elementName.lowercased()
        text = ""
        if n == "item" || n == "entry" {
            current = Item()
            inItem = true
            return
        }
        guard inItem else { return }
        switch n {
        case "link":
            if let href = attributeDict["href"], !href.isEmpty {
                let rel = attributeDict["rel"] ?? "alternate"
                if rel == "alternate" { current.link = href }
            }
        case "media:thumbnail":
            if current.image == nil, let u = attributeDict["url"] { current.image = u }
        case "media:content":
            if current.image == nil, let u = attributeDict["url"] {
                let kind = (attributeDict["medium"] ?? attributeDict["type"] ?? "image").lowercased()
                if kind.contains("image") { current.image = u }
            }
        case "enclosure":
            if current.image == nil, let u = attributeDict["url"],
               (attributeDict["type"] ?? "").lowercased().contains("image") {
                current.image = u
            }
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        text += string
    }

    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        if let s = String(data: CDATABlock, encoding: .utf8) { text += s }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?) {
        let n = elementName.lowercased()
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)

        if n == "item" || n == "entry" {
            if inItem {
                current.title = HTML.clean(current.title)
                current.summary = HTML.clean(current.summary)
                if !current.title.isEmpty && !current.link.isEmpty { items.append(current) }
            }
            inItem = false
            text = ""
            return
        }
        guard inItem else { text = ""; return }

        switch n {
        case "title":
            if current.title.isEmpty { current.title = t }
        case "link":
            if current.link.isEmpty && !t.isEmpty { current.link = t }
        case "guid":
            if current.link.isEmpty && t.hasPrefix("http") { current.link = t }
        case "description", "summary":
            if current.summary.isEmpty { current.summary = t }
            if current.image == nil { current.image = HTML.firstImage(in: t) }
        case "content:encoded", "content":
            if current.image == nil { current.image = HTML.firstImage(in: t) }
            if current.summary.isEmpty { current.summary = t }
        case "pubdate", "published", "updated", "dc:date":
            if current.date == nil { current.date = DateParsing.parse(t) }
        default: break
        }
        text = ""
    }
}

enum HTML {
    static func clean(_ s: String) -> String {
        var r = s
        r = r.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        r = decodeEntities(r)
        r = r.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        return r.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func firstImage(in html: String) -> String? {
        guard let range = html.range(of: "<img[^>]+src=[\"']([^\"']+)[\"']", options: .regularExpression) else { return nil }
        let tag = String(html[range])
        guard let s = tag.range(of: "src=[\"']", options: .regularExpression) else { return nil }
        let rest = tag[s.upperBound...]
        guard let end = rest.firstIndex(where: { $0 == "\"" || $0 == "'" }) else { return nil }
        let url = String(rest[..<end])
        return url.hasPrefix("http") ? url : nil
    }

    static func decodeEntities(_ s: String) -> String {
        var r = s
        let named = ["&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&apos;": "'",
                     "&nbsp;": " ", "&#39;": "'", "&hellip;": "…", "&ndash;": "–", "&mdash;": "—",
                     "&rsquo;": "’", "&lsquo;": "‘", "&rdquo;": "”", "&ldquo;": "“"]
        for (k, v) in named { r = r.replacingOccurrences(of: k, with: v) }
        // numeric entities like &#8217; or &#x2019;
        while let m = r.range(of: "&#[xX]?[0-9a-fA-F]+;", options: .regularExpression) {
            let body = r[m].dropFirst(2).dropLast()
            var scalar: UInt32?
            if body.first == "x" || body.first == "X" {
                scalar = UInt32(body.dropFirst(), radix: 16)
            } else {
                scalar = UInt32(body, radix: 10)
            }
            if let sc = scalar, let u = Unicode.Scalar(sc) {
                r.replaceSubrange(m, with: String(Character(u)))
            } else {
                r.replaceSubrange(m, with: "")
            }
        }
        return r
    }
}

enum DateParsing {
    private static let formats = [
        "EEE, dd MMM yyyy HH:mm:ss Z",
        "EEE, d MMM yyyy HH:mm:ss Z",
        "EEE, dd MMM yyyy HH:mm:ss zzz",
        "EEE, d MMM yyyy HH:mm:ss zzz",
        "EEE, dd MMM yyyy HH:mm Z",
        "dd MMM yyyy HH:mm:ss Z",
        "yyyy-MM-dd'T'HH:mm:ssZ",
        "yyyy-MM-dd'T'HH:mm:ss.SSSZ",
        "yyyy-MM-dd HH:mm:ss",
        "yyyy-MM-dd"
    ]

    private static let formatters: [DateFormatter] = formats.map { f in
        let d = DateFormatter()
        d.locale = Locale(identifier: "en_US_POSIX")
        d.dateFormat = f
        return d
    }

    private static let iso: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    private static let isoFrac: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    static func parse(_ s: String) -> Date? {
        if let d = iso.date(from: s) { return d }
        if let d = isoFrac.date(from: s) { return d }
        for f in formatters { if let d = f.date(from: s) { return d } }
        return nil
    }
}

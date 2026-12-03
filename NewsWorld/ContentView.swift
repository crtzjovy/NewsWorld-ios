import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: NewsStore
    @State private var filter = "All"
    @State private var search = ""
    @State private var range: TimeRange = .any
    @State private var web: WebItem?
    @State private var detail: Article?

    private var filters: [String] { ["All", "Unread", "Saved"] + Categories.all }

    private var shown: [Article] {
        var base: [Article]
        switch filter {
        case "All": base = store.articles
        case "Unread": base = store.articles.filter { !store.readIDs.contains($0.id) }
        case "Saved": base = store.saved
        default: base = store.articles.filter { $0.category == filter }
        }
        if let secs = range.seconds {
            let cutoff = Date().addingTimeInterval(-secs)
            base = base.filter { $0.date > cutoff }
        }
        let q = search.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            base = base.filter {
                $0.title.localizedCaseInsensitiveContains(q) ||
                $0.summary.localizedCaseInsensitiveContains(q) ||
                $0.source.localizedCaseInsensitiveContains(q)
            }
        }
        return base
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                chipBar
                Divider()
                list
            }
            .navigationTitle("NewsWorld")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $search, prompt: "Search headlines")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Picker("Time", selection: $range) {
                            ForEach(TimeRange.allCases) { r in Text(r.rawValue).tag(r) }
                        }
                        Divider()
                        Button {
                            store.markAllRead(shown)
                        } label: {
                            Label("Mark all in view as read", systemImage: "checkmark.circle")
                        }
                    } label: {
                        Image(systemName: range == .any ? "line.3.horizontal.decrease.circle"
                                                        : "line.3.horizontal.decrease.circle.fill")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if store.isLoading {
                        ProgressView()
                    } else {
                        Button {
                            Task { await store.refresh() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
            }
            .sheet(item: $web) { item in
                SafariView(url: item.url).ignoresSafeArea()
            }
            .sheet(item: $detail) { article in
                DetailSheet(article: article) { url in
                    detail = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { web = WebItem(url: url) }
                }
                .environmentObject(store)
                .presentationDetents([.medium, .large])
            }
        }
    }

    // MARK: Pieces

    private var chipBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(filters, id: \.self) { f in
                    chip(f)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
    }

    private func chip(_ f: String) -> some View {
        let selected = filter == f
        let color: Color = Categories.all.contains(f) ? Categories.color(f) : .orange
        var label = f
        if f == "Unread" { label += " \(store.unreadCount(category: nil))" }
        else if Categories.all.contains(f) {
            let n = store.unreadCount(category: f)
            if n > 0 { label += " \(n)" }
        }
        return Button {
            filter = f
        } label: {
            Text(label)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundColor(selected ? .white : color)
                .background(selected ? color : color.opacity(0.14))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var list: some View {
        if shown.isEmpty {
            VStack(spacing: 12) {
                Spacer()
                Image(systemName: store.isLoading ? "antenna.radiowaves.left.and.right" : "newspaper")
                    .font(.system(size: 48))
                    .foregroundColor(.orange)
                Text(store.isLoading ? "Fetching the latest headlines…"
                                     : (filter == "Saved" ? "No saved stories yet" : "Nothing to show"))
                    .font(.headline)
                if !store.isLoading && filter != "Saved" {
                    Text("Pull down to refresh.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity)
        } else {
            List {
                ForEach(shown) { article in
                    Button {
                        open(article)
                    } label: {
                        ArticleRow(article: article)
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing) {
                        Button {
                            store.toggleSaved(article)
                        } label: {
                            Label(store.isSaved(article) ? "Unsave" : "Save", systemImage: "bookmark")
                        }
                        .tint(.orange)
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            store.toggleRead(article)
                        } label: {
                            Label(store.isRead(article) ? "Unread" : "Read", systemImage: "envelope.open")
                        }
                        .tint(.blue)
                    }
                    .contextMenu {
                        Button { detail = article } label: { Label("Summary", systemImage: "text.alignleft") }
                        if let url = URL(string: article.link) {
                            ShareLink(item: url) { Label("Share link", systemImage: "square.and.arrow.up") }
                        }
                        Button { UIPasteboard.general.string = article.link } label: {
                            Label("Copy link", systemImage: "link")
                        }
                    }
                }
            }
            .listStyle(.plain)
            .refreshable { await store.refresh() }
        }
    }

    private func open(_ article: Article) {
        store.markRead(article)
        detail = article
    }
}

struct DetailSheet: View {
    @EnvironmentObject var store: NewsStore
    let article: Article
    let openWeb: (URL) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let s = article.imageURL, let url = URL(string: s) {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                                .frame(maxWidth: .infinity)
                                .frame(height: 200)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
                Text(article.category.uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Categories.color(article.category))
                    .clipShape(Capsule())
                Text(article.title)
                    .font(.title3.weight(.bold))
                Text("\(article.source) · \(article.date.formatted(date: .abbreviated, time: .shortened))")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                if !article.summary.isEmpty {
                    Text(article.summary)
                        .font(.body)
                }
                HStack(spacing: 10) {
                    Button {
                        if let url = URL(string: article.link) { openWeb(url) }
                    } label: {
                        Label("Read full story", systemImage: "safari")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    Button {
                        store.toggleSaved(article)
                    } label: {
                        Image(systemName: store.isSaved(article) ? "bookmark.fill" : "bookmark")
                    }
                    .buttonStyle(.bordered)

                    if let url = URL(string: article.link) {
                        ShareLink(item: url) { Image(systemName: "square.and.arrow.up") }
                            .buttonStyle(.bordered)
                    }
                }
                .controlSize(.large)
            }
            .padding(20)
        }
    }
}

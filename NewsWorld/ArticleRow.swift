import SwiftUI

struct ArticleRow: View {
    @EnvironmentObject var store: NewsStore
    let article: Article

    private static let relative: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f
    }()

    var body: some View {
        let read = store.isRead(article)
        HStack(alignment: .top, spacing: 12) {
            thumbnail
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(article.category.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Categories.color(article.category))
                        .clipShape(Capsule())
                    if store.newIDs.contains(article.id) && !read {
                        Text("NEW")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green)
                            .clipShape(Capsule())
                    }
                    if store.isSaved(article) {
                        Image(systemName: "bookmark.fill")
                            .font(.caption2)
                            .foregroundColor(.orange)
                    }
                    Spacer(minLength: 0)
                }
                Text(article.title)
                    .font(.subheadline)
                    .fontWeight(read ? .regular : .semibold)
                    .foregroundColor(read ? .secondary : .primary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                Text("\(article.source) · \(ArticleRow.relative.localizedString(for: article.date, relativeTo: Date()))")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var thumbnail: some View {
        let color = Categories.color(article.category)
        ZStack {
            RoundedRectangle(cornerRadius: 10).fill(color.opacity(0.18))
            Text(String(article.category.prefix(1)))
                .font(.title2.weight(.bold))
                .foregroundColor(color)
            if let s = article.imageURL, let url = URL(string: s) {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        Color.clear
                    }
                }
            }
        }
        .frame(width: 84, height: 84)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

import Foundation
import SwiftUI

struct FeedSource: Identifiable, Hashable {
    let name: String
    let url: String
    let category: String
    let region: String
    var id: String { url }
}

struct Article: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    var summary: String
    var link: String
    var imageURL: String?
    var source: String
    var category: String
    var region: String
    var date: Date
}

enum Categories {
    static let all = ["World", "Africa", "Uganda", "Business", "Technology", "Science",
                      "Health", "Sports", "Entertainment", "Movies", "Premier League", "Forex"]

    static func color(_ c: String) -> Color {
        switch c {
        case "World": return .blue
        case "Africa": return .green
        case "Uganda": return Color(red: 0.85, green: 0.65, blue: 0.0)
        case "Business": return .teal
        case "Technology": return .purple
        case "Science": return .cyan
        case "Health": return .red
        case "Sports": return .orange
        case "Entertainment": return .pink
        case "Movies": return .indigo
        case "Premier League": return Color(red: 0.35, green: 0.1, blue: 0.55)
        case "Forex": return .mint
        default: return .gray
        }
    }
}

enum TimeRange: String, CaseIterable, Identifiable {
    case any = "Any time"
    case hour = "Last hour"
    case six = "Last 6 hours"
    case day = "Last 24 hours"
    case week = "Last 7 days"

    var id: String { rawValue }
    var seconds: TimeInterval? {
        switch self {
        case .any: return nil
        case .hour: return 3600
        case .six: return 6 * 3600
        case .day: return 24 * 3600
        case .week: return 7 * 24 * 3600
        }
    }
}

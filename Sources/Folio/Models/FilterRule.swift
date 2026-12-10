import Foundation

enum FilterRuleType: String, Codable, CaseIterable, Identifiable {
    case highlight
    case mute

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .highlight: return "Highlight"
        case .mute: return "Mute"
        }
    }
}

struct FilterRule: Identifiable, Codable, Hashable {
    var id: UUID
    var keyword: String
    var ruleType: FilterRuleType
    var isEnabled: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        keyword: String,
        ruleType: FilterRuleType = .highlight,
        isEnabled: Bool = true,
        createdAt: Date = .now
    ) {
        self.id = id
        self.keyword = keyword
        self.ruleType = ruleType
        self.isEnabled = isEnabled
        self.createdAt = createdAt
    }
}

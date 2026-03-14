import Foundation

struct ChecklistItem: Identifiable, Codable {
    let id: UUID
    var title: String
    var subtitle: String
    var isCompleted: Bool
    var tag: ItemTag?

    init(id: UUID = UUID(), title: String, subtitle: String, isCompleted: Bool = false, tag: ItemTag? = nil) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.isCompleted = isCompleted
        self.tag = tag
    }
}

enum ItemTag: String, Codable {
    case added = "ADDED"
    case updated = "UPDATED"
    case avoid = "AVOID"
}

struct ChecklistSection: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String?
    var items: [ChecklistItem]

    init(title: String, subtitle: String? = nil, items: [ChecklistItem]) {
        self.title = title
        self.subtitle = subtitle
        self.items = items
    }
}

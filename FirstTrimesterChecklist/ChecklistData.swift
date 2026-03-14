import Foundation

class ChecklistData: ObservableObject {
    @Published var sections: [ChecklistSection]
    @Published var dailyHistory: [String: Int] = [:]

    private let saveKey = "FirstTrimesterChecklist"
    private let historyKey = "FirstTrimesterHistory"
    private let lastDateKey = "FirstTrimesterLastDate"

    var todayKey: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    var todayFormatted: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: Date())
    }

    init() {
        self.sections = ChecklistData.createDefaultSections()
        loadHistory()
        checkForNewDay()
        loadData()
    }

    static func createDefaultSections() -> [ChecklistSection] {
        return [
            ChecklistSection(title: "SUPPLEMENT", items: [
                ChecklistItem(title: "Take prenatal vitamin", subtitle: "2 tablets with food"),
                ChecklistItem(title: "DHA supplement or fatty fish today", subtitle: "Mayo Clinic flags omega-3s for brain & eye development — not in your prenatal", tag: .added)
            ]),

            ChecklistSection(title: "CALCIUM", subtitle: "1,000 mg/day", items: [
                ChecklistItem(title: "3 servings dairy or equivalent", subtitle: "yogurt, milk, paneer, fortified plant milk — largest gap in your prenatal")
            ]),

            ChecklistSection(title: "PROTEIN", subtitle: "71 g/day", items: [
                ChecklistItem(title: "Protein at every meal", subtitle: "lean meat, poultry, fish, eggs, dal, paneer, Greek yogurt", tag: .updated)
            ]),

            ChecklistSection(title: "IRON", subtitle: "27 mg/day (prenatal covers 18 mg)", items: [
                ChecklistItem(title: "Iron-rich food at one meal", subtitle: "lentils, spinach, fortified cereal, lean meat"),
                ChecklistItem(title: "Pair with vitamin C to boost absorption", subtitle: "lemon on dal/greens, citrus, berries, bell peppers")
            ]),

            ChecklistSection(title: "FOLATE & B VITAMINS", subtitle: "well covered by prenatal", items: [
                ChecklistItem(title: "Dark leafy greens", subtitle: "spinach, methi, kale — folate + iron + calcium"),
                ChecklistItem(title: "Whole grains or fortified cereal", subtitle: "brown rice, oats, fortified bread — B vitamins + fiber")
            ]),

            ChecklistSection(title: "VITAMIN C & PRODUCE", items: [
                ChecklistItem(title: "2–3 servings fruit", subtitle: "citrus, berries, melon — bone & gum development for baby"),
                ChecklistItem(title: "Cruciferous vegetable", subtitle: "broccoli, cauliflower, cabbage — vitamin C + calcium")
            ]),

            ChecklistSection(title: "HYDRATION", items: [
                ChecklistItem(title: "8–10 glasses water", subtitle: "needs increase in pregnancy; aids with constipation common in 1st trimester")
            ]),

            ChecklistSection(title: "MOVEMENT", items: [
                ChecklistItem(title: "20–30 min gentle movement", subtitle: "walking is ideal; avoid high-impact, contact sports, or lying flat for long periods")
            ])
        ]
    }

    func toggleItem(sectionIndex: Int, itemIndex: Int) {
        sections[sectionIndex].items[itemIndex].isCompleted.toggle()
        saveData()
        saveTodayProgress()
    }

    func resetAll() {
        for sectionIndex in sections.indices {
            for itemIndex in sections[sectionIndex].items.indices {
                sections[sectionIndex].items[itemIndex].isCompleted = false
            }
        }
        saveData()
        saveTodayProgress()
    }

    var completedCount: Int {
        sections.flatMap { $0.items }.filter { $0.isCompleted }.count
    }

    var totalCount: Int {
        sections.flatMap { $0.items }.count
    }

    private func checkForNewDay() {
        let lastDate = UserDefaults.standard.string(forKey: lastDateKey)
        if lastDate != todayKey {
            for sectionIndex in sections.indices {
                for itemIndex in sections[sectionIndex].items.indices {
                    sections[sectionIndex].items[itemIndex].isCompleted = false
                }
            }
            UserDefaults.standard.set(todayKey, forKey: lastDateKey)
            UserDefaults.standard.removeObject(forKey: saveKey)
        }
    }

    private func saveTodayProgress() {
        dailyHistory[todayKey] = completedCount
        saveHistory()
    }

    private func saveData() {
        let completedIds = sections.flatMap { $0.items }.filter { $0.isCompleted }.map { $0.id.uuidString }
        UserDefaults.standard.set(completedIds, forKey: saveKey)
    }

    private func loadData() {
        guard let completedIds = UserDefaults.standard.array(forKey: saveKey) as? [String] else { return }
        let completedSet = Set(completedIds)

        for sectionIndex in sections.indices {
            for itemIndex in sections[sectionIndex].items.indices {
                if completedSet.contains(sections[sectionIndex].items[itemIndex].id.uuidString) {
                    sections[sectionIndex].items[itemIndex].isCompleted = true
                }
            }
        }
    }

    private func saveHistory() {
        UserDefaults.standard.set(dailyHistory, forKey: historyKey)
    }

    private func loadHistory() {
        if let history = UserDefaults.standard.dictionary(forKey: historyKey) as? [String: Int] {
            dailyHistory = history
        }
    }

    func getMonthData() -> [(day: Int, count: Int, date: Date)] {
        let calendar = Calendar.current
        let today = Date()
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: today))!

        var result: [(day: Int, count: Int, date: Date)] = []
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        let range = calendar.range(of: .day, in: .month, for: today)!

        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: startOfMonth) {
                let key = formatter.string(from: date)
                let count = dailyHistory[key] ?? 0

                if date <= today {
                    result.append((day: day, count: count, date: date))
                }
            }
        }

        return result
    }

    var currentMonthName: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: Date())
    }

    var averageCompletion: Double {
        let data = getMonthData()
        guard !data.isEmpty else { return 0 }
        let total = data.reduce(0) { $0 + $1.count }
        return Double(total) / Double(data.count)
    }

    var bestDay: Int {
        let data = getMonthData()
        return data.max(by: { $0.count < $1.count })?.count ?? 0
    }

    var streakDays: Int {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        var streak = 0
        var currentDate = Date()

        while true {
            let key = formatter.string(from: currentDate)
            if let count = dailyHistory[key], count > 0 {
                streak += 1
                currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate)!
            } else {
                break
            }
        }

        return streak
    }
}

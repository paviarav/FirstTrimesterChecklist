import SwiftUI

struct ContentView: View {
    @StateObject private var checklistData = ChecklistData()

    var body: some View {
        TabView {
            TodayView(checklistData: checklistData)
                .tabItem {
                    Label("Today", systemImage: "checklist")
                }

            ProgressView(checklistData: checklistData)
                .tabItem {
                    Label("Progress", systemImage: "chart.bar.fill")
                }
        }
        .tint(.pink)
    }
}

struct TodayView: View {
    @ObservedObject var checklistData: ChecklistData

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    ProgressHeader(completed: checklistData.completedCount, total: checklistData.totalCount, dateString: checklistData.todayFormatted)

                    ForEach(Array(checklistData.sections.enumerated()), id: \.element.id) { sectionIndex, section in
                        SectionView(
                            section: section,
                            sectionIndex: sectionIndex,
                            onToggle: { itemIndex in
                                checklistData.toggleItem(sectionIndex: sectionIndex, itemIndex: itemIndex)
                            }
                        )
                    }

                    FooterView()
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Today")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Reset") {
                        checklistData.resetAll()
                    }
                    .foregroundColor(.pink)
                }
            }
        }
    }
}

struct ProgressView: View {
    @ObservedObject var checklistData: ChecklistData

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    StatsCards(checklistData: checklistData)

                    MonthlyChart(checklistData: checklistData)

                    Spacer()
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Progress")
        }
    }
}

struct StatsCards: View {
    @ObservedObject var checklistData: ChecklistData

    var body: some View {
        HStack(spacing: 12) {
            StatCard(title: "Streak", value: "\(checklistData.streakDays)", unit: "days", color: .orange)
            StatCard(title: "Best Day", value: "\(checklistData.bestDay)", unit: "of \(checklistData.totalCount)", color: .green)
            StatCard(title: "Average", value: String(format: "%.1f", checklistData.averageCompletion), unit: "daily", color: .blue)
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let unit: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(unit)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
    }
}

struct MonthlyChart: View {
    @ObservedObject var checklistData: ChecklistData

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(checklistData.currentMonthName)
                .font(.title2)
                .fontWeight(.semibold)

            let data = checklistData.getMonthData()
            let maxCount = max(checklistData.totalCount, 1)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(data, id: \.day) { item in
                        VStack(spacing: 4) {
                            ZStack(alignment: .bottom) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color(.systemGray5))
                                    .frame(width: 24, height: 120)

                                RoundedRectangle(cornerRadius: 4)
                                    .fill(barGradient(for: item.count, max: maxCount))
                                    .frame(width: 24, height: CGFloat(item.count) / CGFloat(maxCount) * 120)
                            }

                            Text("\(item.day)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.vertical, 8)
            }

            HStack(spacing: 16) {
                LegendItem(color: .green, label: "Great (15+)")
                LegendItem(color: .orange, label: "Good (8-14)")
                LegendItem(color: .red, label: "Low (<8)")
            }
            .font(.caption)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
    }

    func barGradient(for count: Int, max: Int) -> LinearGradient {
        let color: Color
        if count >= 15 {
            color = .green
        } else if count >= 8 {
            color = .orange
        } else if count > 0 {
            color = .red
        } else {
            color = .clear
        }
        return LinearGradient(colors: [color.opacity(0.7), color], startPoint: .bottom, endPoint: .top)
    }
}

struct LegendItem: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .foregroundColor(.secondary)
        }
    }
}

struct ProgressHeader: View {
    let completed: Int
    let total: Int
    let dateString: String

    var progress: Double {
        total > 0 ? Double(completed) / Double(total) : 0
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Daily Checklist")
                        .font(.title2)
                        .fontWeight(.semibold)
                    Text(dateString)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text("\(completed)/\(total)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(.systemGray5))
                        .frame(height: 8)

                    RoundedRectangle(cornerRadius: 8)
                        .fill(LinearGradient(colors: [.pink, .orange], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geometry.size.width * progress, height: 8)
                        .animation(.easeInOut(duration: 0.3), value: progress)
                }
            }
            .frame(height: 8)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
    }
}

struct SectionView: View {
    let section: ChecklistSection
    let sectionIndex: Int
    let onToggle: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(section.title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)

                if let subtitle = section.subtitle {
                    Text("— \(subtitle)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 4)

            VStack(spacing: 8) {
                ForEach(Array(section.items.enumerated()), id: \.element.id) { itemIndex, item in
                    ChecklistItemView(item: item) {
                        onToggle(itemIndex)
                    }
                }
            }
        }
    }
}

struct ChecklistItemView: View {
    let item: ChecklistItem
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(alignment: .top, spacing: 16) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundColor(item.isCompleted ? .green : .gray)

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(item.title)
                            .font(.body)
                            .fontWeight(.medium)
                            .foregroundColor(item.isCompleted ? .secondary : .primary)
                            .strikethrough(item.isCompleted)
                            .multilineTextAlignment(.leading)

                        if let tag = item.tag {
                            TagView(tag: tag)
                        }
                    }

                    Text(item.subtitle)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer()
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(12)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct TagView: View {
    let tag: ItemTag

    var color: Color {
        switch tag {
        case .added: return .orange
        case .updated: return .orange
        case .avoid: return .red
        }
    }

    var body: some View {
        Text(tag.rawValue)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundColor(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .cornerRadius(4)
    }
}

struct FooterView: View {
    var body: some View {
        Text("Based on Mayo Clinic pregnancy nutrition guidance")
            .font(.caption)
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.top, 8)
    }
}

#Preview {
    ContentView()
}

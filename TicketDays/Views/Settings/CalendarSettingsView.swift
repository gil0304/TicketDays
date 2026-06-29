import SwiftData
import SwiftUI

struct CalendarSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var authManager: GoogleAuthManager
    @EnvironmentObject private var syncManager: CalendarSyncManager
    @EnvironmentObject private var notificationManager: NotificationManager

    @Query(sort: \CalendarSource.name) private var calendars: [CalendarSource]
    @Query(sort: \CalendarEvent.startDate, order: .reverse) private var events: [CalendarEvent]
    @Query(sort: \CalendarColorCategoryRule.label) private var colorRules: [CalendarColorCategoryRule]

    private let selector = TicketDesignSelector()

    private var colorOptions: [CalendarColorOption] {
        var optionsByKey: [String: CalendarColorOption] = [:]

        for calendar in calendars {
            guard let colorHex = calendar.colorHex else { continue }
            let normalizedHex = GoogleCalendarColorPalette.normalizedHex(colorHex)
            let key = GoogleCalendarColorPalette.calendarColorKey(hex: normalizedHex)
            optionsByKey[key] = CalendarColorOption(
                colorKey: key,
                colorHex: normalizedHex,
                label: "カレンダー色 \(normalizedHex.uppercased())"
            )
        }

        for event in events {
            guard let colorKey = event.googleColorKey,
                  let colorHex = event.googleColorHex else { continue }

            if colorKey.hasPrefix("event:"), let colorId = event.colorId {
                optionsByKey[colorKey] = CalendarColorOption(
                    colorKey: colorKey,
                    colorHex: colorHex,
                    label: "イベント色 \(colorId)"
                )
            } else if optionsByKey[colorKey] == nil {
                optionsByKey[colorKey] = CalendarColorOption(
                    colorKey: colorKey,
                    colorHex: colorHex,
                    label: "カレンダー色 \(colorHex.uppercased())"
                )
            }
        }

        return optionsByKey.values.sorted { $0.label.localizedStandardCompare($1.label) == .orderedAscending }
    }

    var body: some View {
        List {
            Section {
                Button {
                    Task {
                        await syncManager.sync(
                            context: modelContext,
                            authManager: authManager,
                            notificationManager: notificationManager
                        )
                    }
                } label: {
                    if syncManager.isSyncing {
                        Label("同期中", systemImage: "arrow.clockwise")
                    } else {
                        Label("カレンダー一覧を同期", systemImage: "arrow.clockwise")
                    }
                }
                .disabled(syncManager.isSyncing)
                .buttonStyle(TicketDaysButtonStyle(variant: .secondary, accent: TicketDaysTheme.blue))
            }

            Section("同期するカレンダー") {
                if calendars.isEmpty {
                    Text("まだカレンダーがありません。同期すると一覧が表示されます。")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(calendars) { calendar in
                        CalendarSourceRow(source: calendar) {
                            save()
                        }
                    }
                }
            }

            Section("色ごとのカテゴリ") {
                if colorOptions.isEmpty {
                    Text("カレンダーを同期すると、Google Calendarの色ごとにカテゴリを設定できます。")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(colorOptions) { option in
                        ColorCategoryRuleRow(option: option, selection: selection(for: option))
                    }
                }
            }

            Section("読み取り専用") {
                Text("Ticket DaysはGoogleカレンダーの予定を直接編集しません。取得した予定をローカルのチケットとして保存し、使用済み状態やメモだけをアプリ内で管理します。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Calendar Settings")
        .scrollContentBackground(.hidden)
        .background(TicketDaysTheme.paper)
    }

    private func save() {
        try? modelContext.save()
    }

    private func selection(for option: CalendarColorOption) -> Binding<String> {
        Binding(
            get: {
                rule(for: option)?.categoryRawValue ?? automaticCategoryTag
            },
            set: { newValue in
                setCategoryRule(newValue, for: option)
            }
        )
    }

    private func rule(for option: CalendarColorOption) -> CalendarColorCategoryRule? {
        colorRules.first { $0.colorKey == option.colorKey }
    }

    private func setCategoryRule(_ rawValue: String, for option: CalendarColorOption) {
        if rawValue == automaticCategoryTag {
            if let existingRule = rule(for: option) {
                modelContext.delete(existingRule)
            }
            save()
            return
        }

        guard let category = EventCategory(rawValue: rawValue) else { return }

        if let existingRule = rule(for: option) {
            existingRule.colorHex = option.colorHex
            existingRule.label = option.label
            existingRule.category = category
            existingRule.updatedAt = .now
        } else {
            modelContext.insert(
                CalendarColorCategoryRule(
                    colorKey: option.colorKey,
                    colorHex: option.colorHex,
                    label: option.label,
                    category: category
                )
            )
        }

        apply(category, toTicketsWithColorKey: option.colorKey)
        save()
    }

    private func apply(_ category: EventCategory, toTicketsWithColorKey colorKey: String) {
        do {
            let descriptor = FetchDescriptor<Ticket>(
                predicate: #Predicate { $0.googleColorKey == colorKey && $0.isUsed == false }
            )
            for ticket in try modelContext.fetch(descriptor) {
                ticket.category = category
                ticket.secondaryCategory = nil
                ticket.designType = selector.designType(for: category)
                ticket.classificationConfidence = 1
                ticket.matchedKeywords = ["Google Calendar color"]
                ticket.updatedAt = .now
            }
        } catch {
            syncManager.lastErrorMessage = error.localizedDescription
        }
    }
}

private let automaticCategoryTag = "__automatic__"

private struct CalendarColorOption: Identifiable, Hashable {
    var id: String { colorKey }
    let colorKey: String
    let colorHex: String
    let label: String
}

private struct ColorCategoryRuleRow: View {
    let option: CalendarColorOption
    let selection: Binding<String>

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color(hex: option.colorHex) ?? .accentColor)
                .frame(width: 18, height: 18)
                .overlay {
                    Circle().stroke(.secondary.opacity(0.25), lineWidth: 1)
                }

            Text(option.label)
                .font(.subheadline)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Spacer(minLength: 8)

            Picker("カテゴリ", selection: selection) {
                Text("自動判定").tag(automaticCategoryTag)
                ForEach(EventCategory.allCases) { category in
                    Text(category.displayName).tag(category.rawValue)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .tint(Color(hex: option.colorHex) ?? TicketDaysTheme.blue)
        }
        .ticketChoiceCard(accent: Color(hex: option.colorHex) ?? TicketDaysTheme.blue)
    }
}

private struct CalendarSourceRow: View {
    @Bindable var source: CalendarSource
    let onChange: () -> Void

    var body: some View {
        Toggle(isOn: Binding(
            get: { source.isSelected },
            set: { newValue in
                source.isSelected = newValue
                onChange()
            }
        )) {
            HStack(spacing: 12) {
                Circle()
                    .fill(Color(hex: source.colorHex) ?? Color.accentColor)
                    .frame(width: 12, height: 12)
                VStack(alignment: .leading, spacing: 3) {
                    Text(source.name)
                    HStack(spacing: 6) {
                        if source.isPrimary {
                            Text("Primary")
                        }
                        if let lastSyncedAt = source.lastSyncedAt {
                            Text("Synced \(TicketFormatters.time(lastSyncedAt))")
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
            }
        }
    }
}

private extension Color {
    init?(hex: String?) {
        guard let hex else { return nil }
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else { return nil }
        let red = Double((value >> 16) & 0xFF) / 255
        let green = Double((value >> 8) & 0xFF) / 255
        let blue = Double(value & 0xFF) / 255
        self = Color(red: red, green: green, blue: blue)
    }
}

import Foundation

struct EventClassification {
    let primaryCategory: EventCategory
    let secondaryCategory: EventCategory?
    let confidence: Double
    let matchedKeywords: [String]
}

struct EventCategoryClassifier {
    private struct WeightedText {
        let text: String
        let weight: Int
    }

    private let keywords: [EventCategory: [String]] = [
        .leisure: [
            "ごはん", "ご飯", "ランチ", "ディナー", "飲み", "カフェ", "映画", "展示", "美術館",
            "買い物", "デート", "誕生日", "花火", "祭", "フェス", "遊び", "友達", "shopping",
            "movie", "cafe", "dinner", "museum", "gallery"
        ],
        .travel: [
            "旅行", "旅", "観光", "空港", "ホテル", "新幹線", "飛行機", "搭乗", "出発", "到着",
            "boarding", "trip", "travel", "hotel", "airport", "flight"
        ],
        .live: [
            "ライブ", "コンサート", "出演", "music", "band", "gig", "concert", "showcase"
        ],
        .school: [
            "授業", "講義", "大学", "学校", "ゼミ", "課題", "レポート", "試験", "campus",
            "class", "seminar", "homework"
        ],
        .work: [
            "仕事", "バイト", "勤務", "出勤", "退勤", "シフト", "会議", "面談", "打ち合わせ",
            "定例", "発表", "プレゼン", "登壇", "office", "shift", "work", "mtg", "meeting",
            "presentation", "1on1"
        ]
    ]

    private let priority: [EventCategory] = [.travel, .live, .school, .work, .leisure]

    func classify(
        title: String,
        description: String?,
        location: String?,
        calendarName: String?,
        startDate: Date,
        endDate: Date
    ) -> EventClassification {
        let fields = [
            WeightedText(text: title, weight: 5),
            WeightedText(text: location ?? "", weight: 3),
            WeightedText(text: description ?? "", weight: 2),
            WeightedText(text: calendarName ?? "", weight: 2)
        ]

        var scores = Dictionary(uniqueKeysWithValues: EventCategory.allCases.map { ($0, 0) })
        var matchedKeywordsByCategory: [EventCategory: [String]] = [:]

        for (category, categoryKeywords) in keywords {
            for keyword in categoryKeywords {
                let normalizedKeyword = keyword.lowercased()
                for field in fields where field.text.lowercased().contains(normalizedKeyword) {
                    scores[category, default: 0] += field.weight
                    matchedKeywordsByCategory[category, default: []].append(keyword)
                }
            }
        }

        guard scores.contains(where: { $0.key != .other && $0.value > 0 }) else {
            return EventClassification(primaryCategory: .other, secondaryCategory: nil, confidence: 0, matchedKeywords: [])
        }

        applyLightTimeHints(startDate: startDate, endDate: endDate, scores: &scores)

        let ranked = scores
            .filter { $0.key != .other }
            .sorted { lhs, rhs in
                if lhs.value == rhs.value {
                    return priorityIndex(lhs.key) < priorityIndex(rhs.key)
                }
                return lhs.value > rhs.value
            }

        guard let best = ranked.first, best.value > 0 else {
            return EventClassification(primaryCategory: .other, secondaryCategory: nil, confidence: 0, matchedKeywords: [])
        }

        return EventClassification(
            primaryCategory: best.key,
            secondaryCategory: nil,
            confidence: min(Double(best.value) / 12.0, 1),
            matchedKeywords: Array(Set(matchedKeywordsByCategory[best.key, default: []])).sorted()
        )
    }

    private func applyLightTimeHints(startDate: Date, endDate: Date, scores: inout [EventCategory: Int]) {
        let duration = endDate.timeIntervalSince(startDate)
        if scores[.travel, default: 0] > 0 && duration >= 8 * 60 * 60 {
            scores[.travel, default: 0] += 1
        }
    }

    private func priorityIndex(_ category: EventCategory) -> Int {
        priority.firstIndex(of: category) ?? Int.max
    }
}

import Foundation
import Observation

@Observable
class StorageManager {
    static let shared = StorageManager()

    // MARK: - Reactive stored properties (views observe these directly)
    var todayStudy: DayStudy = DayStudy(total: 0, correct: 0)
    var streakDays: Int = 0
    var totalStudy: DayStudy = DayStudy(total: 0, correct: 0)
    var categoryStats: [String: DayStudy] = [:]
    var wrongAnswers: [String] = []
    var mockExams: [MockExamRecord] = []
    var showTranslation: Bool = false {
        didSet { UserDefaults.standard.set(showTranslation, forKey: "showTranslation") }
    }

    // MARK: - UserDefaults keys
    private let wrongAnswersKey   = "takken_wrong_answers"
    private let studyHistoryKey   = "takken_study_history"
    private let mockExamsKey      = "takken_mock_exams"
    private let categoryStatsKey  = "takken_category_stats"

    private init() {
        showTranslation = UserDefaults.standard.object(forKey: "showTranslation") as? Bool ?? false
        reloadAll()
    }

    // MARK: - Wrong Answers

    func addWrongAnswer(_ questionId: String) {
        guard !wrongAnswers.contains(questionId) else { return }
        wrongAnswers.append(questionId)
        save(wrongAnswers, forKey: wrongAnswersKey)
    }

    func removeWrongAnswer(_ questionId: String) {
        guard wrongAnswers.contains(questionId) else { return }
        wrongAnswers.removeAll { $0 == questionId }
        save(wrongAnswers, forKey: wrongAnswersKey)
    }

    func isWrongAnswer(_ questionId: String) -> Bool {
        wrongAnswers.contains(questionId)
    }

    // MARK: - Study History

    func recordStudy(isCorrect: Bool) {
        var history = loadStudyHistory()
        let today = todayString()
        if history[today] == nil { history[today] = DayStudy(total: 0, correct: 0) }
        history[today]!.total += 1
        if isCorrect { history[today]!.correct += 1 }
        save(history, forKey: studyHistoryKey)

        // Refresh reactive properties
        todayStudy = history[today]!
        totalStudy = computeTotal(from: history)
        streakDays = computeStreak(from: history)
    }

    func recordCategoryStudy(category: String, isCorrect: Bool) {
        if categoryStats[category] == nil { categoryStats[category] = DayStudy(total: 0, correct: 0) }
        categoryStats[category]!.total += 1
        if isCorrect { categoryStats[category]!.correct += 1 }
        save(categoryStats, forKey: categoryStatsKey)
    }

    // MARK: - Mock Exams

    func saveMockExam(score: Int, total: Int) {
        mockExams.insert(MockExamRecord(date: todayString(), score: score, total: total), at: 0)
        if mockExams.count > 20 { mockExams.removeLast() }
        save(mockExams, forKey: mockExamsKey)
    }

    // MARK: - Reset

    func resetAllData() {
        [wrongAnswersKey, studyHistoryKey, mockExamsKey, categoryStatsKey].forEach {
            UserDefaults.standard.removeObject(forKey: $0)
        }
        reloadAll()
    }

    // MARK: - Private helpers

    private func reloadAll() {
        wrongAnswers  = decode([String].self,              forKey: wrongAnswersKey)  ?? []
        mockExams     = decode([MockExamRecord].self,      forKey: mockExamsKey)     ?? []
        categoryStats = decode([String: DayStudy].self,   forKey: categoryStatsKey) ?? [:]

        let history   = loadStudyHistory()
        todayStudy    = history[todayString()] ?? DayStudy(total: 0, correct: 0)
        totalStudy    = computeTotal(from: history)
        streakDays    = computeStreak(from: history)
    }

    private func loadStudyHistory() -> [String: DayStudy] {
        decode([String: DayStudy].self, forKey: studyHistoryKey) ?? [:]
    }

    private func computeTotal(from history: [String: DayStudy]) -> DayStudy {
        let total   = history.values.reduce(0) { $0 + $1.total }
        let correct = history.values.reduce(0) { $0 + $1.correct }
        return DayStudy(total: total, correct: correct)
    }

    private func computeStreak(from history: [String: DayStudy]) -> Int {
        let sortedDates = history.keys.sorted().reversed()
        guard !sortedDates.isEmpty else { return 0 }

        let today     = todayString()
        let yesterday = dateString(Date(timeIntervalSinceNow: -86400))
        guard sortedDates.first == today || sortedDates.first == yesterday else { return 0 }

        var streak  = 0
        var current = Calendar.current.startOfDay(
            for: sortedDates.first == today ? Date() : Date(timeIntervalSinceNow: -86400)
        )
        for dateStr in sortedDates {
            if dateStr == dateString(current) {
                streak += 1
                current = current.addingTimeInterval(-86400)
            } else { break }
        }
        return streak
    }

    private func save<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    func todayString() -> String { dateString(Date()) }

    func dateString(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: date)
    }
}

struct DayStudy: Codable {
    var total: Int
    var correct: Int

    var accuracy: Double { total > 0 ? Double(correct) / Double(total) : 0 }
    var accuracyText: String { total > 0 ? "\(Int(accuracy * 100))%" : "--%" }
}

struct MockExamRecord: Codable, Identifiable {
    var id: String { date + "\(score)\(total)" }
    let date: String
    let score: Int
    let total: Int

    var percent: Int { total > 0 ? Int(Double(score) / Double(total) * 100) : 0 }
    var passed: Bool { score >= 35 }
}

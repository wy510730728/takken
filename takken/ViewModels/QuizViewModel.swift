import Foundation
import Observation

enum QuizMode {
    case random, category(String), year(Int), wrong, mockExam
}

struct QuizResult {
    let questions: [Question]
    let answers: [Int?]
    let isExam: Bool

    var score: Int {
        questions.indices.reduce(0) { count, i in
            guard let ans = answers[i] else { return count }
            return count + (ans + 1 == questions[i].answer ? 1 : 0)
        }
    }

    var total: Int { questions.count }
    var percent: Int { total > 0 ? Int(Double(score) / Double(total) * 100) : 0 }

    var wrongQuestions: [Question] {
        questions.indices.compactMap { i in
            guard let ans = answers[i], ans + 1 != questions[i].answer else { return nil }
            return questions[i]
        }
    }

    var resultMessage: String {
        let pct = Double(score) / Double(total) * 100
        if total == 50 {
            return score >= 35 ? "合格ライン達成！この調子で頑張りましょう！" : "合格ラインまであと少し！復習を続けましょう。"
        }
        if pct >= 90 { return "素晴らしい！完璧に近い成績です！" }
        if pct >= 70 { return "良い調子です！この調子で続けましょう！" }
        if pct >= 50 { return "まずまずの結果です。間違えた問題を復習しましょう。" }
        return "復習が必要です。間違えた問題を確認しましょう。"
    }
}

@Observable
class QuizViewModel {
    var allQuestions: [Question] = []
    var currentQuiz: [Question] = []
    var currentIndex: Int = 0
    var answers: [Int?] = []
    var isExam: Bool = false
    var timeRemaining: Int = 0
    var showingResult: Bool = false
    var result: QuizResult?

    private var timer: Timer?
    private var timeLimit: Int = 0
    let storage = StorageManager.shared

    var currentQuestion: Question? {
        guard currentIndex < currentQuiz.count else { return nil }
        return currentQuiz[currentIndex]
    }

    var currentAnswer: Int? {
        guard currentIndex < answers.count else { return nil }
        return answers[currentIndex]
    }

    var hasAnswered: Bool { currentAnswer != nil }
    var isLastQuestion: Bool { currentIndex == currentQuiz.count - 1 }
    var isFirstQuestion: Bool { currentIndex == 0 }

    var progress: Double {
        currentQuiz.isEmpty ? 0 : Double(currentIndex + 1) / Double(currentQuiz.count)
    }

    // 年度・セッション（2020/2021はコロナで10月・12月の2回試験）
    var availableExams: [ExamEntry] {
        var seen = Set<String>()
        var result: [ExamEntry] = []
        for q in allQuestions {
            // IDフォーマット: "2020-10-1"(複数セッション) or "2015-1"(単一)
            let parts = q.id.split(separator: "-")
            let entry: ExamEntry
            if parts.count >= 3, let month = Int(parts[1]) {
                // 複数セッション年: 例 "2020-10-1" → year=2020, month=10
                entry = ExamEntry(year: q.year, month: month)
            } else {
                entry = ExamEntry(year: q.year, month: nil)
            }
            if seen.insert(entry.id).inserted { result.append(entry) }
        }
        return result.sorted { a, b in
            a.year != b.year ? a.year > b.year : (a.month ?? 0) > (b.month ?? 0)
        }
    }

    var isActive: Bool { !currentQuiz.isEmpty && !showingResult }

    // MARK: - Load

    func loadQuestions() {
        guard let url = Bundle.main.url(forResource: "questions", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(QuestionsData.self, from: data) else {
            return
        }
        allQuestions = decoded.questions
    }

    // MARK: - Filter

    func filteredQuestions(for mode: QuizMode) -> [Question] {
        switch mode {
        case .random:
            return allQuestions
        case .category(let cat):
            return allQuestions.filter { $0.category == cat }
        case .year(let y):
            return allQuestions.filter { $0.year == y }
        case .wrong:
            let ids = storage.wrongAnswers
            return allQuestions.filter { ids.contains($0.id) }
        case .mockExam:
            return allQuestions
        }
    }

    func filteredQuestions(for exam: ExamEntry) -> [Question] {
        allQuestions.filter { q in
            guard q.year == exam.year else { return false }
            if let month = exam.month {
                let parts = q.id.split(separator: "-")
                return parts.count >= 3 && parts[1] == "\(month)"
            } else {
                // 単一セッション: IDが "year-number" 形式
                let parts = q.id.split(separator: "-")
                return parts.count == 2
            }
        }
    }

    func randomSelect(_ pool: [Question], count: Int) -> [Question] {
        Array(pool.shuffled().prefix(count))
    }

    // MARK: - Start Quiz

    func startQuiz(questions: [Question], isExam: Bool = false, timeLimit: Int = 0) {
        currentQuiz = questions
        currentIndex = 0
        answers = Array(repeating: nil, count: questions.count)
        self.isExam = isExam
        self.timeLimit = timeLimit
        showingResult = false
        result = nil
        timer?.invalidate()

        if timeLimit > 0 {
            timeRemaining = timeLimit
            startTimer()
        }
    }

    // MARK: - Answer

    func selectAnswer(_ choiceIndex: Int) {
        guard currentIndex < answers.count, answers[currentIndex] == nil else { return }
        guard let question = currentQuestion else { return }

        answers[currentIndex] = choiceIndex

        let isCorrect = (choiceIndex + 1) == question.answer
        storage.recordStudy(isCorrect: isCorrect)
        storage.recordCategoryStudy(category: question.category, isCorrect: isCorrect)

        if isCorrect {
            storage.removeWrongAnswer(question.id)
        } else {
            storage.addWrongAnswer(question.id)
        }
    }

    func nextQuestion() {
        if currentIndex < currentQuiz.count - 1 {
            currentIndex += 1
        } else {
            finishQuiz()
        }
    }

    func prevQuestion() {
        if currentIndex > 0 {
            currentIndex -= 1
        }
    }

    func finishQuiz() {
        timer?.invalidate()
        timer = nil
        let r = QuizResult(questions: currentQuiz, answers: answers, isExam: isExam)
        if isExam {
            storage.saveMockExam(score: r.score, total: r.total)
        }
        result = r
        showingResult = true
    }

    func quitQuiz() {
        timer?.invalidate()
        timer = nil
        currentQuiz = []
        showingResult = false
        result = nil
    }

    // MARK: - Timer

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            if self.timeRemaining > 0 {
                self.timeRemaining -= 1
            } else {
                self.timer?.invalidate()
                self.finishQuiz()
            }
        }
    }

    var timerText: String {
        let m = timeRemaining / 60
        let s = timeRemaining % 60
        return String(format: "%02d:%02d", m, s)
    }

    deinit {
        timer?.invalidate()
    }
}

import SwiftUI

struct HomeView: View {
    @Environment(QuizViewModel.self) var quiz
    @Environment(StorageManager.self) var storage
    @State private var showCategoryPicker = false
    @State private var showYearPicker = false
    @State private var showWrongAnswers = false
    @State private var showStats = false
    @State private var showQuizSetup: QuizSetupMode? = nil
    @State private var showQuiz = false
    @State private var showMockConfirm = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    statsOverview
                    menuGrid
                    totalProgress
                }
                .padding()
            }
            .navigationTitle("宅建士試験 学習")
            .navigationBarTitleDisplayMode(.large)
            .sheet(item: $showQuizSetup) { mode in
                QuizSetupSheet(mode: mode) { count in
                    startQuiz(mode: mode, count: count)
                }
            }
            .fullScreenCover(isPresented: $showQuiz) {
                QuizContainerView()
                    .environment(quiz)
                    .environment(storage)
            }
            .navigationDestination(isPresented: $showCategoryPicker) {
                CategoryView()
                    .environment(quiz)
                    .environment(storage)
            }
            .navigationDestination(isPresented: $showYearPicker) {
                YearView()
                    .environment(quiz)
                    .environment(storage)
            }
            .navigationDestination(isPresented: $showWrongAnswers) {
                WrongAnswersView()
                    .environment(quiz)
                    .environment(storage)
            }
            .navigationDestination(isPresented: $showStats) {
                StatsView()
                    .environment(storage)
            }
            .alert("模擬試験", isPresented: $showMockConfirm) {
                Button("開始") {
                    let qs = quiz.randomSelect(quiz.allQuestions, count: 50)
                    quiz.startQuiz(questions: qs, isExam: true, timeLimit: 7200)
                    showQuiz = true
                }
                Button("キャンセル", role: .cancel) {}
            } message: {
                Text("・50問\n・制限時間2時間\n・途中で中断すると記録されません")
            }
        }
    }

    private var statsOverview: some View {
        HStack(spacing: 12) {
            StatCard(number: "\(storage.todayStudy.total)", label: "今日の問題数")
            StatCard(number: storage.todayStudy.accuracyText, label: "今日の正解率")
            StatCard(number: "\(storage.streakDays)", label: "連続学習日数")
        }
    }

    private var menuGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            MenuButton(icon: "play.fill", title: "ランダム練習", isPrimary: true) {
                showQuizSetup = .random
            }
            MenuButton(icon: "books.vertical.fill", title: "分野別練習") {
                showCategoryPicker = true
            }
            MenuButton(icon: "calendar", title: "年度別練習") {
                showYearPicker = true
            }
            MenuButton(icon: "xmark.circle.fill", title: "間違えた問題") {
                showWrongAnswers = true
            }
            MenuButton(icon: "doc.text.fill", title: "模擬試験") {
                if quiz.allQuestions.count >= 50 {
                    showMockConfirm = true
                }
            }
            MenuButton(icon: "chart.bar.fill", title: "学習統計") {
                showStats = true
            }
        }
    }

    private var totalProgress: some View {
        Text("総問題数: \(quiz.allQuestions.count) 問")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    private func startQuiz(mode: QuizSetupMode, count: Int) {
        let pool: [Question]
        switch mode {
        case .random:
            pool = quiz.allQuestions
        case .category(let cat):
            pool = quiz.filteredQuestions(for: .category(cat))
        }
        guard !pool.isEmpty else { return }
        let selected = quiz.randomSelect(pool, count: count)

        if count == 50 && pool.count >= 50 {
            quiz.startQuiz(questions: selected, isExam: true, timeLimit: 7200)
        } else {
            quiz.startQuiz(questions: selected)
        }
        showQuiz = true
    }
}

enum QuizSetupMode: Identifiable {
    case random
    case category(String)

    var id: String {
        switch self {
        case .random: return "random"
        case .category(let c): return c
        }
    }

    var title: String {
        switch self {
        case .random: return "ランダム練習"
        case .category(let c): return c
        }
    }
}

struct StatCard: View {
    let number: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(number)
                .font(.title2)
                .fontWeight(.bold)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct MenuButton: View {
    let icon: String
    let title: String
    var isPrimary: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .foregroundStyle(isPrimary ? .white : .primary)
            .background(isPrimary ? Color.accentColor : Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

struct QuizSetupSheet: View {
    let mode: QuizSetupMode
    let onStart: (Int) -> Void
    @Environment(\.dismiss) var dismiss
    @State private var selectedCount = 10

    private let counts = [10, 20, 30, 50]

    var body: some View {
        NavigationStack {
            Form {
                Section("練習設定") {
                    Picker("問題数", selection: $selectedCount) {
                        ForEach(counts, id: \.self) { c in
                            Text(c == 50 ? "50問（模擬試験）" : "\(c)問").tag(c)
                        }
                    }
                    .pickerStyle(.wheel)
                }
            }
            .navigationTitle(mode.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("開始") {
                        dismiss()
                        onStart(selectedCount)
                    }
                }
            }
        }
    }
}

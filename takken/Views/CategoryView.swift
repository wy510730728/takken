import SwiftUI

private struct CategoryQuizSetup: Identifiable {
    let category: String
    var id: String { category }
}

struct CategoryView: View {
    @Environment(QuizViewModel.self) var quiz
    @State private var setupItem: CategoryQuizSetup? = nil
    @State private var showQuiz = false

    private let categories: [(String, String)] = [
        ("権利関係", "民法・借地借家法など"),
        ("法令上の制限", "都市計画法・建築基準法など"),
        ("宅建業法", "宅地建物取引業法"),
        ("税・その他", "税金・統計・土地建物")
    ]

    var body: some View {
        List {
            ForEach(categories, id: \.0) { cat, desc in
                Button {
                    setupItem = CategoryQuizSetup(category: cat)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(cat)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(desc)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("分野別練習")
        .sheet(item: $setupItem) { item in
            QuizSetupSheet(mode: .category(item.category)) { count in
                let pool = quiz.filteredQuestions(for: .category(item.category))
                guard !pool.isEmpty else { return }
                let selected = quiz.randomSelect(pool, count: count)
                quiz.startQuiz(questions: selected)
                showQuiz = true
            }
        }
        .fullScreenCover(isPresented: $showQuiz) {
            QuizContainerView()
                .environment(quiz)
                .environment(StorageManager.shared)
        }
    }
}

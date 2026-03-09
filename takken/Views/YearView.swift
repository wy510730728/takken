import SwiftUI

struct YearView: View {
    @Environment(QuizViewModel.self) var quiz
    @State private var showQuiz = false

    var body: some View {
        List {
            ForEach(quiz.availableExams) { exam in
                Button {
                    let questions = quiz.filteredQuestions(for: exam)
                    quiz.startQuiz(questions: questions)
                    showQuiz = true
                } label: {
                    HStack {
                        Text(exam.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer()
                        let count = quiz.filteredQuestions(for: exam).count
                        Text("\(count)問")
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.secondary)
                            .font(.footnote)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("年度別練習")
        .fullScreenCover(isPresented: $showQuiz) {
            QuizContainerView()
                .environment(quiz)
                .environment(StorageManager.shared)
        }
    }
}

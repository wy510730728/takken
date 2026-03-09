import SwiftUI

struct WrongAnswersView: View {
    @Environment(QuizViewModel.self) var quiz
    @Environment(StorageManager.self) var storage
    @State private var showQuiz = false

    private var wrongQuestions: [Question] {
        quiz.allQuestions.filter { storage.wrongAnswers.contains($0.id) }
    }

    var body: some View {
        Group {
            if wrongQuestions.isEmpty {
                ContentUnavailableView(
                    "間違えた問題はありません",
                    systemImage: "checkmark.circle.fill",
                    description: Text("全問正解できています！")
                )
            } else {
                List {
                    Section {
                        Button {
                            quiz.startQuiz(questions: wrongQuestions)
                            showQuiz = true
                        } label: {
                            HStack {
                                Spacer()
                                Label("復習する（\(wrongQuestions.count)問）", systemImage: "arrow.clockwise")
                                    .fontWeight(.semibold)
                                Spacer()
                            }
                        }
                    }

                    Section("間違えた問題一覧") {
                        ForEach(wrongQuestions) { question in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(question.year)年 問\(question.number)")
                                        .font(.headline)
                                    Text(question.category)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("掌握済み") {
                                    storage.removeWrongAnswer(question.id)
                                }
                                .font(.caption)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color.green)
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("間違えた問題")
        .fullScreenCover(isPresented: $showQuiz) {
            QuizContainerView()
                .environment(quiz)
                .environment(storage)
        }
    }
}

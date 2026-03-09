import SwiftUI

struct QuizContainerView: View {
    @Environment(QuizViewModel.self) var quiz
    @Environment(StorageManager.self) var storage
    @Environment(\.dismiss) var dismiss

    var body: some View {
        Group {
            if quiz.showingResult, let result = quiz.result {
                ResultView(result: result)
                    .environment(quiz)
            } else {
                QuizView()
            }
        }
        .onChange(of: quiz.currentQuiz.isEmpty) { _, isEmpty in
            if isEmpty {
                dismiss()
            }
        }
    }
}

struct QuizView: View {
    @Environment(QuizViewModel.self) var quiz
    @Environment(StorageManager.self) var storage
    @State private var showQuitAlert = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                progressBar
                ScrollView {
                    VStack(spacing: 16) {
                        questionMeta
                        questionText
                        choicesView
                        if quiz.hasAnswered {
                            feedbackView
                        }
                    }
                    .padding()
                }
                bottomBar
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 8) {
                        Text("\(quiz.currentIndex + 1) / \(quiz.currentQuiz.count)")
                            .fontWeight(.semibold)
                        if quiz.isExam {
                            Text(quiz.timerText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button("終了") { showQuitAlert = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        storage.showTranslation.toggle()
                    } label: {
                        Text("訳")
                            .fontWeight(storage.showTranslation ? .bold : .regular)
                            .foregroundStyle(storage.showTranslation ? Color.accentColor : .secondary)
                    }
                }
            }
            .alert("練習を終了しますか？", isPresented: $showQuitAlert) {
                Button("終了", role: .destructive) { quiz.quitQuiz() }
                Button("続ける", role: .cancel) {}
            }
        }
    }

    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(Color(.systemGray5))
                Rectangle()
                    .fill(Color.accentColor)
                    .frame(width: geo.size.width * quiz.progress)
                    .animation(.easeInOut(duration: 0.3), value: quiz.progress)
            }
        }
        .frame(height: 4)
    }

    @ViewBuilder
    private var questionMeta: some View {
        if let q = quiz.currentQuestion {
            HStack(spacing: 8) {
                Text("\(q.year)年").metaTag(color: .blue)
                Text(q.category).metaTag(color: .orange)
                Text("問\(q.number)").metaTag(color: .purple)
                Spacer()
            }
        }
    }

    @ViewBuilder
    private var questionText: some View {
        if let q = quiz.currentQuestion {
            VStack(alignment: .leading, spacing: 8) {
                Text(q.question)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                if storage.showTranslation, let cn = q.questionCn {
                    Text(cn)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    @ViewBuilder
    private var choicesView: some View {
        if let q = quiz.currentQuestion {
            VStack(spacing: 10) {
                ForEach(q.choices.indices, id: \.self) { i in
                    ChoiceButton(
                        index: i,
                        text: q.choices[i],
                        cnText: storage.showTranslation ? q.choicesCn?[safe: i] : nil,
                        userAnswer: quiz.currentAnswer,
                        correctAnswer: q.answer - 1,
                        hasAnswered: quiz.hasAnswered
                    ) {
                        quiz.selectAnswer(i)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var feedbackView: some View {
        if let q = quiz.currentQuestion, let userAnswer = quiz.currentAnswer {
            let isCorrect = userAnswer + 1 == q.answer
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(isCorrect ? .green : .red)
                    Text(isCorrect ? "正解！" : "不正解")
                        .fontWeight(.bold)
                        .foregroundStyle(isCorrect ? .green : .red)
                }
                .font(.title3)

                if let exp = q.explanation {
                    Text(exp)
                        .font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                    if storage.showTranslation, let cn = q.explanationCn {
                        Text(cn)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(isCorrect ? Color.green.opacity(0.1) : Color.red.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            Button {
                quiz.prevQuestion()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title3)
                    .frame(width: 44, height: 44)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .disabled(quiz.isFirstQuestion)
            .opacity(quiz.isFirstQuestion ? 0.3 : 1)

            if quiz.hasAnswered {
                Button {
                    quiz.nextQuestion()
                } label: {
                    HStack {
                        Text(quiz.isLastQuestion ? "結果を見る" : "次の問題")
                            .fontWeight(.semibold)
                        Image(systemName: quiz.isLastQuestion ? "flag.checkered" : "chevron.right")
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            } else {
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: 44)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(Color(.systemBackground))
    }
}

struct ChoiceButton: View {
    let index: Int
    let text: String
    let cnText: String?
    let userAnswer: Int?
    let correctAnswer: Int
    let hasAnswered: Bool
    let onTap: () -> Void

    private var isSelected: Bool { userAnswer == index }
    private var isCorrect: Bool { index == correctAnswer }

    private var backgroundColor: Color {
        if !hasAnswered { return Color(.secondarySystemBackground) }
        if isCorrect { return .green.opacity(0.15) }
        if isSelected { return .red.opacity(0.15) }
        return Color(.secondarySystemBackground)
    }

    private var borderColor: Color {
        if !hasAnswered { return .clear }
        if isCorrect { return .green }
        if isSelected { return .red }
        return .clear
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(hasAnswered && isCorrect ? Color.green :
                              hasAnswered && isSelected ? Color.red :
                              Color(.systemGray4))
                        .frame(width: 28, height: 28)
                    Text("\(index + 1)")
                        .font(.headline)
                        .foregroundStyle(hasAnswered && (isCorrect || isSelected) ? .white : .primary)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(text)
                        .font(.body)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if let cn = cnText {
                        Text(cn)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer()
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: 2)
            )
        }
        .disabled(hasAnswered)
        .buttonStyle(.plain)
    }
}

extension View {
    func metaTag(color: Color) -> some View {
        self
            .font(.caption)
            .fontWeight(.medium)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

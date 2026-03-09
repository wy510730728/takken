import SwiftUI

struct ResultView: View {
    let result: QuizResult
    @Environment(QuizViewModel.self) var quiz
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    scoreCircle
                    messageText
                    actionButtons
                }
                .padding()
            }
            .navigationTitle("結果")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var scoreCircle: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color(.systemGray5), lineWidth: 12)
                    .frame(width: 160, height: 160)
                Circle()
                    .trim(from: 0, to: CGFloat(result.percent) / 100.0)
                    .stroke(scoreColor, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .frame(width: 160, height: 160)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.8), value: result.percent)
                VStack(spacing: 4) {
                    Text("\(result.score)")
                        .font(.system(size: 48, weight: .bold))
                    Text("/ \(result.total)")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
            Text("\(result.percent)%")
                .font(.title)
                .fontWeight(.semibold)
                .foregroundStyle(scoreColor)
        }
        .padding(.top, 20)
    }

    private var scoreColor: Color {
        if result.percent >= 70 { return .green }
        if result.percent >= 50 { return .orange }
        return .red
    }

    private var messageText: some View {
        Text(result.resultMessage)
            .font(.headline)
            .multilineTextAlignment(.center)
            .padding(.horizontal)
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                quiz.quitQuiz()
            } label: {
                Label("ホームに戻る", systemImage: "house.fill")
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)

            if !result.wrongQuestions.isEmpty {
                Button {
                    quiz.startQuiz(questions: result.wrongQuestions)
                } label: {
                    Label("間違えた問題を復習（\(result.wrongQuestions.count)問）", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(Color(.secondarySystemBackground))
                        .foregroundStyle(.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

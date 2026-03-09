import SwiftUI

struct StatsView: View {
    @Environment(StorageManager.self) var storage
    @State private var showResetAlert = false

    private let categories = ["権利関係", "法令上の制限", "宅建業法", "税・その他"]

    var body: some View {
        List {
            overallSection
            categorySection
            mockExamSection
            resetSection
        }
        .navigationTitle("学習統計")
        .alert("データをリセット", isPresented: $showResetAlert) {
            Button("リセット", role: .destructive) {
                storage.resetAllData()
            }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("すべての学習データをリセットしますか？\n\nこの操作は取り消せません。")
        }
    }

    private var overallSection: some View {
        Section("総合統計") {
            LabeledContent("総回答数", value: "\(storage.totalStudy.total)")
            LabeledContent("正解数", value: "\(storage.totalStudy.correct)")
            LabeledContent("正解率", value: storage.totalStudy.accuracyText)
        }
    }

    private var categorySection: some View {
        Section("分野別正解率") {
            ForEach(categories, id: \.self) { cat in
                let s = storage.categoryStats[cat] ?? DayStudy(total: 0, correct: 0)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(cat)
                            .font(.subheadline)
                        Spacer()
                        Text(s.accuracyText)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(.systemGray5))
                                .frame(height: 8)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.accentColor)
                                .frame(width: geo.size.width * s.accuracy, height: 8)
                        }
                    }
                    .frame(height: 8)
                    Text("\(s.correct)/\(s.total)問")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var mockExamSection: some View {
        Section("模擬試験履歴") {
            if storage.mockExams.isEmpty {
                Text("まだ模擬試験の記録がありません")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            } else {
                ForEach(storage.mockExams) { exam in
                    HStack {
                        Text(exam.date)
                            .font(.subheadline)
                        Spacer()
                        Text("\(exam.score)/\(exam.total) (\(exam.percent)%)")
                            .font(.subheadline)
                        Text(exam.passed ? "合格" : "不合格")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(exam.passed ? .green : .red)
                    }
                }
            }
        }
    }

    private var resetSection: some View {
        Section {
            Button(role: .destructive) {
                showResetAlert = true
            } label: {
                HStack {
                    Spacer()
                    Text("データをリセット")
                    Spacer()
                }
            }
        }
    }
}

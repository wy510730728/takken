import Foundation

/// 試験セッション（2020/2021年はコロナで10月・12月の2回試験）
struct ExamEntry: Identifiable, Hashable {
    let year: Int
    let month: Int? // nil = 単一セッション年

    var id: String {
        month != nil ? "\(year)-\(month!)" : "\(year)"
    }

    var title: String {
        month != nil ? "\(year)年 \(month!)月試験" : "\(year)年"
    }
}

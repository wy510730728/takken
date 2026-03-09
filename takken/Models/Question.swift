import Foundation

struct Question: Codable, Identifiable {
    let id: String
    let year: Int
    let number: Int
    let category: String
    let question: String
    let choices: [String]
    let answer: Int
    let explanation: String?
    let questionCn: String?
    let choicesCn: [String]?
    let explanationCn: String?

    enum CodingKeys: String, CodingKey {
        case id, year, number, category, question, choices, answer, explanation
        case questionCn = "question_cn"
        case choicesCn = "choices_cn"
        case explanationCn = "explanation_cn"
    }
}

struct QuestionsData: Codable {
    let questions: [Question]
}

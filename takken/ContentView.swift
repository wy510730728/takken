//
//  ContentView.swift
//  takken
//
//  Created by 王野 on 2026/03/08.
//

import SwiftUI

struct ContentView: View {
    @State private var quiz = QuizViewModel()
    private var storage = StorageManager.shared

    var body: some View {
        HomeView()
            .environment(quiz)
            .environment(storage)
            .onAppear {
                quiz.loadQuestions()
            }
    }
}

#Preview {
    ContentView()
}

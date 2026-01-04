//
//  ContentView.swift
//  wordle
//
//  Created by Roy Cohen on 28/11/2025.
//

import SwiftUI

struct KeyboardKey: View {
    var key: String
    var action: (String) -> Void
    
    var body: some View {
        Button {
            action(key)
        } label: {
            Text(key)
                .frame(width: keyWidth, height: 50)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(6)
        }
        .buttonStyle(.plain)
    }
    
    private var keyWidth: CGFloat {
        if key == "ENTER" || key == "⌫" {
            return 60
        } else {
            return 35
        }
    }
}

struct ContentView: View {
    @State private var gridX: Int = 5
    @State private var gridY: Int = 6
    
    @State private var screenWidth: CGFloat = 0
    @State private var screenHeight: CGFloat = 0
    
    @State private var gridSize: CGFloat = 50
    @State private var currentText: String = ""
    
    @State private var currentGuesses: Int = 1
    @State private var guesses: [String] = []
    
    @State private var word: String = "SWIFT"
    @State private var guessColors: [[Color]] = []
    @State private var invalidGuess = false
    @State private var wordShakeOffset: CGFloat = 0
    @State private var wordGuessed: Bool = false
    
    @State private var endScreenOffset: CGFloat = -1000
    
    @State private var showWord: Bool = false
    
    @AppStorage("guessDistribution") private var guessDistributionData: Data = Data()
    @State private var guessDistribution: [Int] = Array(repeating: 0, count: 6)


    let keyboardRows: [[String]] = [
        ["Q","W","E","R","T","Y","U","I","O","P"],
        ["A","S","D","F","G","H","J","K","L"],
        ["ENTER","Z","X","C","V","B","N","M","⌫"]
    ]
    let validWords: Set<String> = {
        if let url = Bundle.main.url(forResource: "words", withExtension: "txt"),
           let contents = try? String(contentsOf: url, encoding: .utf8) {
            return Set(contents
                .split(separator: "\n")
                .map { $0.uppercased() })
        }
        return []
    }()
    
    @State private var maxCount = 0


    var body: some View {
        GeometryReader { geometry in
            ZStack {
                //.position(x: screenWidth / 2.2, y: screenHeight / 2.3)

                
                VStack(spacing: 90) {
                    ZStack {
                        VStack {
                            ForEach(0..<gridY, id: \.self) { i in
                                HStack {
                                    ForEach(0..<gridX, id: \.self) { i in
                                        Rectangle()
                                            .stroke(Color.gray, lineWidth: 1)
                                            .frame(width: gridSize, height: gridSize)
                                    }
                                }
                            }
                        }
                    }
                    .overlay(
                        VStack(spacing: 8) {
                            ForEach(0..<gridY, id: \.self) { rowIndex in
                                
                                let rowText = rowIndex < guesses.count ?
                                    guesses[rowIndex] :
                                    (rowIndex == guesses.count ? currentText : "")
                                
                                HStack(spacing: 8) {
                                    ForEach(0..<gridX, id: \.self) { colIndex in
                                        let letters = Array(rowText)
                                        let letter = colIndex < letters.count ? String(letters[colIndex]) : ""
                                        
                                        Text(letter)
                                            .font(.largeTitle)
                                            .frame(width: gridSize, height: gridSize)
                                            .background(tileColor(rowIndex, colIndex))
                                            .cornerRadius(6)

                                    }
                                }
                            }
                        }
                    )
                    
                    VStack(spacing: 8) {
                        ForEach(keyboardRows, id: \.self) { row in
                            HStack(spacing: 6) {
                                ForEach(row, id: \.self) { key in
                                    KeyboardKey(key: key) { pressedKey in
                                        if pressedKey == "⌫" {
                                            if !currentText.isEmpty {
                                                currentText.removeLast()
                                            }
                                        } else if pressedKey == "ENTER" {
                                            if currentText.count == gridX {
                                                if validWords.contains(currentText) {
                                                    let colors = evaluateGuess(currentText)
                                                    guessColors.append(colors)
                                                    
                                                    guesses.append(currentText)
                                                    currentText = ""
                                                    currentGuesses += 1
                                                    if colors.allSatisfy({ $0 == .green }) {
                                                        withAnimation(.spring()) { // or .easeOut(duration: 0.5)
                                                                endScreenOffset = 0
                                                            }
                                                        wordGuessed = true
                                                        let attempts = guesses.count
                                                        if attempts >= 1 && attempts <= 6 {
                                                            guessDistribution[attempts - 1] += 1
                                                            
                                                            if let encoded = try? JSONEncoder().encode(guessDistribution) {
                                                                guessDistributionData = encoded
                                                            }
                                                        }
                                                    }
                                                } else {
                                                    shakeWord()
                                                    invalidGuess = true
                                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                                        invalidGuess = false
                                                    }
                                                    
                                                    return
                                                }
                                            } else {
                                                shakeWord()
                                                invalidGuess = true
                                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                                    invalidGuess = false
                                                }
                                                
                                                return
                                            }
                                        } else {
                                            if currentText.count < gridX {
                                                currentText += pressedKey
                                            }
                                        }

                                    }
                                }
                            }
                        }
                    }
                    .padding(.bottom, 40)
                    .scaleEffect(screenWidth / 466.666666667)
                }
                .position(x: screenWidth / 2.2, y: screenHeight / 1.6)
        
                Image(systemName: "arrow.clockwise.circle")
                    .scaleEffect(2)
                    .position(x: screenWidth / 1.2, y: screenHeight / 10)
                    .onTapGesture {
                        wordGuessed = false
                        wordShakeOffset = 0
                        invalidGuess = false
                        currentText = ""
                        guesses = []
                        guessColors = []
                        word = validWords.randomElement() ?? "SWIFT"
                    }
                
                Rectangle()
                    .fill(Color.blue)
                    .frame(width: 150, height: 50)
                    .opacity(0.8)
                    .cornerRadius(10)
                    .overlay(
                        Text("show word")
                    )
                    .position(x: screenWidth / 2.2, y: screenHeight / 10)
                    .onTapGesture {
                        showWord = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            showWord = false
                        }
                    }
                
                if invalidGuess == false {
                    if showWord {
                        Text(word)
                    }
                }
                
                if invalidGuess {
                    Rectangle()
                        .fill(Color.black)
                        .opacity(0.7)
                        .frame(width: 150, height: 50)
                        .cornerRadius(10)
                        .overlay(
                            Text("Not In Word list")
                                .foregroundStyle(Color.white)
                        )
                        .position(x: screenWidth / 2.2, y: screenHeight / 10)
                        .offset(x: wordShakeOffset, y: 0)
                }
                if wordGuessed {
                    Rectangle()
                        .fill(Color.black)
                        .opacity(0.9)
                        .frame(width: 300, height: 500)
                        .cornerRadius(10)
                    
                    HStack(spacing: 8) {
                        ForEach(0..<6, id: \.self) { i in
                            VStack {
                                Text("\(guessDistribution[i])")
                                    .foregroundStyle(Color.white)
                                Rectangle()
                                    .fill(Color.green)
                                    .frame(width: 20, height: CGFloat(guessDistribution[i] * maxCount / 2))
                                Text("\(i + 1)")
                                    .foregroundStyle(Color.white)
                                    .frame(width: 20)
                            }
                        }
                    }
                    .position(x: screenWidth / 2.2, y: screenHeight / 1.9)
                    
                    ZStack {
                        Button(action: {
                            wordGuessed = false
                            wordShakeOffset = 0
                            invalidGuess = false
                            currentText = ""
                            guesses = []
                            guessColors = []
                            word = validWords.randomElement() ?? "SWIFT"
                        }) {
                            Rectangle()
                                .cornerRadius(10)
                                .frame(width: 200, height: 50)
                                .overlay(
                                    Text("Play Again")
                                        .foregroundStyle(Color.white)
                                )
                        }
                    }
                    .position(x: screenWidth / 2.2, y: screenHeight / 1.4)
                }
            }
            .padding()
            .onAppear {
                screenWidth = geometry.size.width
                screenHeight = geometry.size.height
                if let saved = try? JSONDecoder().decode([Int].self, from: guessDistributionData) {
                    guessDistribution = saved
                }
                maxCount = guessDistribution.max() ?? 0
                word = validWords.randomElement() ?? "SWIFT"
            }
        }
    }
    func evaluateGuess(_ guess: String) -> [Color] {
        var result: [Color] = Array(repeating: .gray.opacity(0.3), count: gridX)

        let answer = Array(word)
        let guessLetters = Array(guess)

        var letterCount: [Character: Int] = [:]
        for char in answer {
            letterCount[char, default: 0] += 1
        }

        for i in 0..<gridX {
            if guessLetters[i] == answer[i] {
                result[i] = .green
                letterCount[guessLetters[i]]! -= 1
            }
        }

        for i in 0..<gridX {
            if result[i] == .green { continue }

            let letter = guessLetters[i]

            if let count = letterCount[letter], count > 0 {
                result[i] = .yellow
                letterCount[letter] = count - 1
            }
        }

        return result
    }

    func tileColor(_ row: Int, _ col: Int) -> Color {
        if row < guessColors.count {
            return guessColors[row][col]
        }
        return Color.clear
    }
    
    func shakeWord() {
        let offsets: [CGFloat] = [50, -50, 25, -25, 10, -10, 5, -5, 0]
        for (index, offset) in offsets.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * 0.05) {
                withAnimation(.default) {
                    wordShakeOffset = offset
                }
            }
        }
    }

}

#Preview {
    ContentView()
}

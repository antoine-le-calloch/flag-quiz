import SwiftUI
import Foundation

// Levenshtein distance function to calculate the number of edits needed to transform one string into another
func levenshteinDistance(_ s1: String, _ s2: String) -> Int {
    let empty = [Int](repeating: 0, count: s2.count + 1)
    var last = [Int](0...s2.count)
    
    for (i, c1) in s1.enumerated() {
        var cur = [i + 1] + empty.dropFirst()
        for (j, c2) in s2.enumerated() {
            cur[j + 1] = c1 == c2 ? last[j] : Swift.min(last[j], last[j + 1], cur[j]) + 1
        }
        last = cur
    }
    return last.last!
}

// Allowed distance based on the length of the correct name (about 15%)
func maxAllowedDistance(for correctName: String) -> Int {
    return max(1, correctName.count / 7)
}
    

struct Country: Identifiable, Codable {
    let id = UUID()
    let en: String
    let fr: String
    let short: String?
    let flag: String
    var userAnswer: String = ""
    
    enum CodingKeys: String, CodingKey {
        case en, fr, short, flag
    }
    
    func name(for language: String) -> String {
        if language == "fr" {return fr}
        return en
    }
}

class CountryData: ObservableObject {
    @Published var countries: [Country] = []
    @Published var currentIndex: Int = 0
    @Published var answeredQuestions: Set<UUID> = []
    var language: String = "fr"
    
    init() {
        loadCountries()
    }
    
    private func loadCountries() {
        if let url = Bundle.main.url(forResource: "countries", withExtension: "json") {
            do {
                let data = try Data(contentsOf: url)
                let decodedCountries = try JSONDecoder().decode([Country].self, from: data)
                countries = decodedCountries
            } catch {
                print("Error loading countries.json: \(error)")
                countries = []
            }
        } else {
            print("countries.json not found")
            countries = []
        }
        countries.shuffle()
    }
    
    var currentCountry: Country? {
        guard currentIndex < countries.count else { return nil }
        return countries[currentIndex]
    }
    
    var isLastQuestion: Bool {
        return currentIndex >= countries.count - 1
    }
    
    func checkAnswer(for country: Country) -> Bool {
        var correctAnswer = country.name(for: language)
        if country.userAnswer.count < correctAnswer.count {
            return false
        }
        
        // Normalize both strings: lowercase, and remove diacritics (accents)
        let answer = country.userAnswer
        .lowercased()
        .folding(options: .diacriticInsensitive, locale: .current)
        .replacingOccurrences(of: "-", with: " ")
        
        correctAnswer = correctAnswer
            .lowercased()
            .folding(options: .diacriticInsensitive, locale: .current)
            .replacingOccurrences(of: "-", with: " ")
        
        // Check for exact match
        if answer == correctAnswer || (country.short != nil && answer == country.short!.lowercased()) {
            return true
        }
        
        // Check for close match using Levenshtein distance (allowing minor typos)
        let maxAllowedDistance = maxAllowedDistance(for: correctAnswer)
        return levenshteinDistance(answer, correctAnswer) <= maxAllowedDistance
    }
    
    func removeCountry(_ country: Country) {
        countries.removeAll { $0.id == country.id }
    }
        
    func resetQuiz() {
        currentIndex = 0
        answeredQuestions.removeAll()
        countries.shuffle()
    }
}

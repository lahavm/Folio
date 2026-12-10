import Foundation
import NaturalLanguage

struct ArticleAISummary: Equatable {
    let leadSentence: String
    let keyPoints: [String]
    let isRTL: Bool
}

enum ArticleSummarizer {
    static func summarize(title: String, text: String, summaryFallback: String, isRTL: Bool) -> ArticleAISummary {
        let source = text.trimmingCharacters(in: .whitespacesAndNewlines).count > 120
            ? text
            : summaryFallback

        let sentences = extractSentences(from: source)
        guard !sentences.isEmpty else {
            return ArticleAISummary(
                leadSentence: summaryFallback.isEmpty ? title : summaryFallback,
                keyPoints: [],
                isRTL: isRTL
            )
        }

        if sentences.count <= 2 {
            return ArticleAISummary(
                leadSentence: sentences[0],
                keyPoints: Array(sentences.dropFirst()),
                isRTL: isRTL
            )
        }

        let titleTokens = Set(tokenizeWords(title.lowercased()))
        var wordFreq: [String: Int] = [:]
        for sentence in sentences {
            for word in tokenizeWords(sentence.lowercased()) where word.count > 2 {
                wordFreq[word, default: 0] += 1
            }
        }

        let scored: [(index: Int, sentence: String, score: Double)] = sentences.enumerated().map { idx, sentence in
            let words = tokenizeWords(sentence.lowercased())
            guard !words.isEmpty else { return (idx, sentence, 0) }

            var score = 0.0
            for word in words where word.count > 2 {
                score += Double(wordFreq[word] ?? 0)
                if titleTokens.contains(word) {
                    score += 4.5
                }
            }
            score /= sqrt(Double(words.count) + 1.0)

            // Favor lead and early context sentences slightly
            if idx == 0 { score += 5.0 }
            else if idx == 1 { score += 2.5 }

            // Favor sentences with numbers/quotes/facts
            if sentence.contains(where: \.isNumber) { score += 1.5 }
            if sentence.contains("\"") || sentence.contains("״") { score += 1.2 }

            // Penalize very short or overly long fragments
            if sentence.count < 35 { score *= 0.4 }
            if sentence.count > 320 { score *= 0.75 }

            return (idx, sentence, score)
        }

        let topCount = min(4, max(2, sentences.count / 3))
        let chosen = scored
            .sorted { $0.score > $1.score }
            .prefix(topCount)
            .sorted { $0.index < $1.index }
            .map(\.sentence)

        let lead = chosen.first ?? sentences[0]
        let points = Array(chosen.dropFirst())
        return ArticleAISummary(leadSentence: lead, keyPoints: points, isRTL: isRTL)
    }

    private static func extractSentences(from text: String) -> [String] {
        let cleaned = text
            .replacingOccurrences(of: "\n+", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return [] }

        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = cleaned
        var result: [String] = []
        tokenizer.enumerateTokens(in: cleaned.startIndex..<cleaned.endIndex) { range, _ in
            let s = String(cleaned[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            if s.count >= 18 {
                result.append(s)
            }
            return true
        }
        return result
    }

    private static func tokenizeWords(_ text: String) -> [String] {
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = text
        var words: [String] = []
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            words.append(String(text[range]))
            return true
        }
        return words
    }
}

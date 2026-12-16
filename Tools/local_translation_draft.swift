import Foundation
import FoundationModels

struct TranslationBatch: Codable {
  let translations: [String]
}

private func placeholders(in value: String) -> [String] {
  let pattern = #"%(?:%|(?:\d+\$)?[-+0#]*(?:\d+|\*)?(?:\.\d+)?(?:hh|h|ll|l|q|L|z|t|j)?[@dDuUxXoOfFeEgGaAcCsSp])"#
  let regex = try! NSRegularExpression(pattern: pattern)
  let range = NSRange(value.startIndex..., in: value)
  return regex.matches(in: value, range: range).compactMap { match in
    Range(match.range, in: value).map { String(value[$0]) }
  }.sorted()
}

private func protected(_ value: String) -> (String, [String]) {
  let found = placeholders(in: value)
  var result = value
  for (index, placeholder) in found.enumerated() {
    if let range = result.range(of: placeholder) {
      result.replaceSubrange(range, with: "98765\(index)123")
    }
  }
  return (result, found)
}

private func restored(_ value: String, source: String, placeholders: [String]) -> String {
  var result = value
  for (index, placeholder) in placeholders.enumerated() {
    let marker = "98765\(index)123"
    if !result.contains(marker) {
      if source.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix(marker) {
        result = marker + " " + result
      } else if source.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix(marker) {
        result += " " + marker
      } else {
        result += " " + marker
      }
    }
    result = result.replacingOccurrences(of: marker, with: placeholder)
  }
  return result
}

@main
struct LocalTranslationDraft {
  static func main() async throws {
    guard CommandLine.arguments.count == 5 else {
      fputs("usage: draft <language-name> <locale> <input.json> <output.json>\n", stderr)
      exit(2)
    }
    let language = CommandLine.arguments[1]
    let locale = CommandLine.arguments[2]
    let inputURL = URL(fileURLWithPath: CommandLine.arguments[3])
    let outputURL = URL(fileURLWithPath: CommandLine.arguments[4])
    let source = try JSONDecoder().decode([String].self, from: Data(contentsOf: inputURL))
    var completed: [String]
    if let existing = try? Data(contentsOf: outputURL),
       let decoded = try? JSONDecoder().decode([String].self, from: existing),
       decoded.count <= source.count {
      completed = decoded
      fputs("\(locale): resuming at \(completed.count)/\(source.count)\n", stderr)
    } else {
      completed = []
    }
    // Keep batches below the on-device model's small context window. Eight
    // provides substantially better throughput than one-at-a-time generation
    // while leaving room for longer UI strings and structured output.
    let batchSize = 8
    for start in stride(from: completed.count, to: source.count, by: batchSize) {
      let end = min(start + batchSize, source.count)
      let batch = Array(source[start..<end])
      let protectedBatch = batch.map(protected)
      let payload = String(data: try JSONEncoder().encode(protectedBatch.map(\.0)), encoding: .utf8)!
      if start == 0 { fputs("protected input: \(payload)\n", stderr) }
      let prompt = "Translate this JSON array. Return a JSON object with one field named translations containing an array of exactly \(batch.count) strings:\n\(payload)"
      var accepted: [String]? = nil
      for attempt in 1...4 {
        let session = LanguageModelSession(instructions: """
          You are a professional macOS UI localizer. Translate English UI strings naturally into \(language) (\(locale)).
          Preserve every printf placeholder exactly, including its spelling, order, and repetition: %@, %lld, %.1f, %%.
          Preserve every sample number such as 987650123 and 987651123 exactly and in the grammatically appropriate position. Never remove, translate, reformat, or rename these sample numbers.
          Preserve product names Weight Tracker, Weight Tracker Pro, Meal Lens, Apple Health, Touch ID, Core ML, CSV, BMI, kg, lb, kcal, g, cm, ft/in.
          Return exactly one translation for each input string in the same order. Do not explain.
          Symbols, standalone numbers, and an empty string must remain unchanged.
          """
        )
        let response = try await session.respond(to: prompt)
        let text = response.content
        let jsonText: String
        if let first = text.firstIndex(of: "{"), let last = text.lastIndex(of: "}") {
          jsonText = String(text[first...last])
        } else {
          jsonText = text
        }
        if let data = jsonText.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(TranslationBatch.self, from: data),
           decoded.translations.count == batch.count {
          let restoredTranslations = zip(decoded.translations, protectedBatch).map {
            restored($0.0, source: $0.1.0, placeholders: $0.1.1)
          }
          if zip(batch, restoredTranslations).allSatisfy({ placeholders(in: $0) == placeholders(in: $1) }) {
            accepted = restoredTranslations
            break
          }
        }
        fputs("invalid model output: \(text)\n", stderr)
        if attempt == 4 { throw NSError(domain: "LocalTranslationDraft", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid response for batch beginning at index \(start)"]) }
        fputs("\(locale): retrying batch \(start), attempt \(attempt + 1)\n", stderr)
      }
      completed.append(contentsOf: accepted!)
      try JSONEncoder().encode(completed).write(to: outputURL, options: .atomic)
      fputs("\(locale): \(completed.count)/\(source.count)\n", stderr)
    }
    let data = try JSONEncoder().encode(completed)
    try data.write(to: outputURL, options: .atomic)
  }
}

import Foundation

guard CommandLine.arguments.count == 4 else {
  fputs("usage: corpus <locale> <catalog.json> <output.json>\n", stderr)
  exit(2)
}

let requestedLocale = CommandLine.arguments[1]
let catalogURL = URL(fileURLWithPath: CommandLine.arguments[2])
let outputURL = URL(fileURLWithPath: CommandLine.arguments[3])
let roots = ["/System/Library/CoreServices", "/System/Library/Frameworks", "/System/Library/PrivateFrameworks"]
let aliases: [String: [String]] = [
  "zh-Hans": ["zh_CN", "zh-Hans"], "zh-Hant": ["zh_TW", "zh-Hant"],
  "pt-BR": ["pt_BR", "pt-BR"], "nb": ["nb", "no"],
]
let localeNames = aliases[requestedLocale] ?? [requestedLocale]

func dictionary(at url: URL) -> [String: String]? {
  guard let data = try? Data(contentsOf: url),
        let object = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
        let raw = object as? [String: Any] else { return nil }
  return raw.compactMapValues { $0 as? String }
}

let catalogData = try Data(contentsOf: catalogURL)
let catalog = try JSONSerialization.jsonObject(with: catalogData) as! [String: Any]
let strings = catalog["strings"] as! [String: Any]
let wanted = Set(strings.keys)
var votes: [String: [String: Int]] = [:]
let manager = FileManager.default

for root in roots {
  guard let enumerator = manager.enumerator(at: URL(fileURLWithPath: root), includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) else { continue }
  for case let localizedURL as URL in enumerator {
    guard localizedURL.pathExtension == "strings",
          let lproj = localizedURL.deletingLastPathComponent().lastPathComponent.removingPercentEncoding,
          localeNames.contains(String(lproj.dropLast(".lproj".count))) else { continue }
    let resources = localizedURL.deletingLastPathComponent().deletingLastPathComponent()
    let fileName = localizedURL.lastPathComponent
    let englishCandidates = ["en.lproj", "Base.lproj"].map { resources.appendingPathComponent($0).appendingPathComponent(fileName) }
    guard let englishURL = englishCandidates.first(where: { manager.fileExists(atPath: $0.path) }),
          let english = dictionary(at: englishURL), let localized = dictionary(at: localizedURL) else { continue }
    for (key, englishValue) in english where wanted.contains(englishValue) {
      guard let translated = localized[key], translated != englishValue else { continue }
      votes[englishValue, default: [:]][translated, default: 0] += 1
    }
  }
}

var result: [String: String] = [:]
for (source, candidates) in votes {
  result[source] = candidates.max { lhs, rhs in
    lhs.value == rhs.value ? lhs.key > rhs.key : lhs.value < rhs.value
  }?.key
}
let output = try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
try output.write(to: outputURL)
print("\(requestedLocale): \(result.count)/\(wanted.count) exact Apple-system matches")

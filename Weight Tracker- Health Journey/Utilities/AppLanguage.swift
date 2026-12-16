import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
  case english = "en"
  case arabic = "ar"
  case bengali = "bn"
  case urdu = "ur"
  case french = "fr"
  case spanish = "es"
  case german = "de"
  case simplifiedChinese = "zh-Hans"
  case traditionalChinese = "zh-Hant"
  case japanese = "ja"
  case korean = "ko"
  case hindi = "hi"
  case portuguese = "pt-BR"
  case italian = "it"
  case russian = "ru"
  case turkish = "tr"
  case indonesian = "id"
  case malay = "ms"
  case vietnamese = "vi"
  case thai = "th"
  case dutch = "nl"
  case polish = "pl"
  case ukrainian = "uk"
  case persian = "fa"
  case punjabi = "pa"
  case tamil = "ta"
  case telugu = "te"
  case marathi = "mr"
  case gujarati = "gu"
  case greek = "el"
  case swedish = "sv"
  case danish = "da"
  case norwegianBokmal = "nb"
  case finnish = "fi"
  case czech = "cs"

  var id: String { rawValue }
  var locale: Locale { Locale(identifier: rawValue) }
  var layoutDirection: LayoutDirection {
    switch self {
    case .arabic, .urdu, .persian: .rightToLeft
    default: .leftToRight
    }
  }

  var nativeName: String {
    switch self {
    case .english: "English"
    case .arabic: "العربية"
    case .bengali: "বাংলা"
    case .urdu: "اردو"
    case .french: "Français"
    case .spanish: "Español"
    case .german: "Deutsch"
    case .simplifiedChinese: "简体中文"
    case .traditionalChinese: "繁體中文"
    case .japanese: "日本語"
    case .korean: "한국어"
    case .hindi: "हिन्दी"
    case .portuguese: "Português"
    case .italian: "Italiano"
    case .russian: "Русский"
    case .turkish: "Türkçe"
    case .indonesian: "Bahasa Indonesia"
    case .malay: "Bahasa Melayu"
    case .vietnamese: "Tiếng Việt"
    case .thai: "ไทย"
    case .dutch: "Nederlands"
    case .polish: "Polski"
    case .ukrainian: "Українська"
    case .persian: "فارسی"
    case .punjabi: "ਪੰਜਾਬੀ"
    case .tamil: "தமிழ்"
    case .telugu: "తెలుగు"
    case .marathi: "मराठी"
    case .gujarati: "ગુજરાતી"
    case .greek: "Ελληνικά"
    case .swedish: "Svenska"
    case .danish: "Dansk"
    case .norwegianBokmal: "Norsk bokmål"
    case .finnish: "Suomi"
    case .czech: "Čeština"
    }
  }
}

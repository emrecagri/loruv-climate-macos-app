import Foundation

// Use the first preferred application/system language, never a secondary
// Turkish preference when the primary language is not Turkish.
enum ClimateLanguage {
    static var code: String {
        let first = Locale.preferredLanguages.first ?? "en"
        return first.lowercased().split(whereSeparator: { $0 == "-" || $0 == "_" }).first == "tr" ? "tr" : "en"
    }
    static var bundle: Bundle {
        guard let path = Bundle.main.path(forResource: code, ofType: "lproj"),
              let localized = Bundle(path: path) else { return .main }
        return localized
    }
}

func L(_ key: String) -> String {
    ClimateLanguage.bundle.localizedString(forKey: key, value: key, table: "Localizable")
}

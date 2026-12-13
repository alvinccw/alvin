import Foundation

public enum Speech {
    static func line(_ key: Key, language: String) -> String {
        switch key {
        case .nothingInStock:
            return phrase("Nothing in your size was in stock.", language)
        case .noStore:
            return phrase("No store confirmed stock for this search.", language)
        }
    }

    static func missing(_ titles: [String], language: String) -> String {
        let names = titles.map { phrase($0, language) }
        let list = names.joined(separator: separator(language))
        let code = language.lowercased()
        if code.hasPrefix("zh") {
            return "沒有你的尺碼有貨的\(list)。".replacing("沒有", with: code.hasPrefix("zh-hans") ? "没有" : "沒有")
                .replacing("你的尺碼有貨的", with: code.hasPrefix("zh-hans") ? "你的尺码有货的" : "你的尺碼有貨的")
        }
        if code.hasPrefix("ja") {
            return "在庫のある\(list)が、あなたのサイズではありません。"
        }
        return "No \(list.lowercased()) in your size was in stock."
    }

    static func soldOut(_ title: String, size: String, language: String) -> String {
        let code = language.lowercased()
        if code.hasPrefix("zh-hans") { return "\(title)（\(size)）没有现货了。" }
        if code.hasPrefix("zh") { return "\(title)（\(size)）沒有現貨了。" }
        if code.hasPrefix("ja") { return "\(title)（\(size)）の在庫はなくなりました。" }
        return "\(title) (\(size)) is no longer in stock."
    }

    static func stocked(at brands: [String], language: String) -> String {
        let list = brands.joined(separator: separator(language))
        let code = language.lowercased()
        if code.hasPrefix("zh-hans") { return "\(list) 有货。" }
        if code.hasPrefix("zh") { return "\(list) 有貨。" }
        if code.hasPrefix("ja") { return "\(list) で在庫を確認しました。" }
        return "In stock at \(list)."
    }

    static func usualBudget(_ money: String, place: String, language: String) -> String {
        let code = language.lowercased()
        if code.hasPrefix("zh-hans") { return "这里用的预算是 \(money)，\(place)一套衣服的平常价钱。" }
        if code.hasPrefix("zh") { return "這裡用的預算是 \(money)，\(place)一套衣服的平常價錢。" }
        if code.hasPrefix("ja") { return "ここでの予算は \(money) です。\(place)のふだんの一着分です。" }
        return "The budget used here is \(money), a usual outfit in \(place)."
    }

    enum Key { case nothingInStock, noStore }

    private static func separator(_ language: String) -> String {
        language.lowercased().hasPrefix("zh") || language.lowercased().hasPrefix("ja") ? "、" : ", "
    }

    public static func phrase(_ english: String, _ language: String) -> String {
        let code = language.lowercased()
        let traditional = code.hasPrefix("zh-hant") || code.hasPrefix("zh-hk") || code.hasPrefix("zh-tw") || code == "zh" || (code.hasPrefix("zh") && !code.hasPrefix("zh-hans"))
        let simplified = code.hasPrefix("zh-hans") || code.hasPrefix("zh-cn")
        let japanese = code.hasPrefix("ja")
        let table: [String: (String, String, String)] = [
            "Nothing in your size was in stock.": (
                "你的尺碼沒有現貨。",
                "你的尺码没有现货。",
                "あなたのサイズの在庫がありません。"
            ),
            "No store confirmed stock for this search.": (
                "這次搜尋沒有商店確認有貨。",
                "这次搜索没有商店确认有货。",
                "この検索で在庫を確認できた店はありません。"
            ),
            "Layer": ("外套", "外套", "アウター"),
            "Top": ("上衣", "上衣", "トップス"),
            "Dress": ("連身裙", "连衣裙", "ワンピース"),
            "Bottom": ("下身", "下装", "ボトムス"),
            "Shoes": ("鞋", "鞋", "靴"),
            "Extra": ("配件", "配件", "小物"),
        ]
        guard let row = table[english] else { return english }
        if traditional { return row.0 }
        if simplified { return row.1 }
        if japanese { return row.2 }
        return english
    }

    /// Maps a phone language tag to one of the four app languages.
    public static func language(matching preferred: String) -> String {
        let pref = preferred.lowercased()
        if pref.hasPrefix("zh-hant") || pref.hasPrefix("zh-hk") || pref.hasPrefix("zh-tw") { return "zh-Hant" }
        if pref.hasPrefix("zh-hans") || pref.hasPrefix("zh-cn") { return "zh-Hans" }
        if pref == "zh" || pref.hasPrefix("zh-") { return "zh-Hant" }
        if pref.hasPrefix("ja") { return "ja" }
        return "en"
    }

    public static func phoneLanguage() -> String {
        language(matching: Locale.preferredLanguages.first ?? "en")
    }
}

extension ShopperProfile {
    var appLanguage: String {
        let code = languageCode?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return code.isEmpty ? Speech.phoneLanguage() : code
    }

    /// Uniqlo Hong Kong publishes Traditional Chinese and English, not the global site's languages.
    var hongKongCatalogLanguage: String {
        appLanguage.lowercased().hasPrefix("zh") ? "zh_HK" : "en_GB"
    }
}

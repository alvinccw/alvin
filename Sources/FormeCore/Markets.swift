import Foundation

public enum Markets {
    public static let all: [Market] = [
        make("sg", "Singapore", "SGD", 180, 10, 40...800, "sg", "en", .us, nil, false, "English catalog, and the closest live one to Hong Kong."),
        make("hk", "Hong Kong", "HKD", 900, 50, 200...4000, "hk", "zh_HK", .cm, "sg", false, "Uniqlo Hong Kong, priced in Hong Kong dollars. Zalora, H&M, and Zara stay one tap away."),
        make("my", "Malaysia", "MYR", 450, 20, 80...2000, "my", "en", .us, nil, false, "Uniqlo Malaysia, in ringgit."),
        make("jp", "Japan", "JPY", 15000, 1000, 3000...80000, "jp", "ja", .cm, nil, false, "Uniqlo and GU, tax included."),
        make("kr", "South Korea", "KRW", 160000, 5000, 20000...800000, "kr", "ko", .cm, nil, false, "Uniqlo Korea."),
        make("au", "Australia", "AUD", 220, 10, 40...900, "au", "en", .us, nil, false, "Uniqlo Australia."),
        make("us", "United States", "USD", 160, 10, 40...800, "us", "en", .us, nil, true, "Uniqlo, GU, Allbirds, Outdoor Voices, Cotopaxi, Pangaia, and other shops that publish stock."),
        make("ca", "Canada", "CAD", 200, 10, 40...900, "ca", "en", .us, nil, false, "Uniqlo Canada."),
        make("uk", "United Kingdom", "GBP", 140, 10, 30...700, "uk", "en", .uk, nil, false, "Uniqlo UK. Shoe labels are UK sizes."),
        make("fr", "France", "EUR", 150, 10, 30...700, "fr", "fr", .eu, nil, false, "Uniqlo France."),
        make("de", "Germany", "EUR", 150, 10, 30...700, "de", "de", .eu, nil, false, "Uniqlo Germany."),
    ]

    public static func market(id: String) -> Market {
        all.first { $0.id == id } ?? all[0]
    }

    /// Hong Kong's catalog does not answer. Shop the fallback only when the asked market
    /// returned nothing and never reached a store.
    public static func alternateWhenSilent(_ market: Market, reached: Bool, foundSomething: Bool) -> Market? {
        guard !reached, !foundSomething, let id = market.fallbackID, id != market.id else { return nil }
        return self.market(id: id)
    }

    public static func fallbackNotice(asked: Market, shopped: Market, language: String = "en") -> String? {
        guard shopped.id != asked.id else { return nil }
        let from = displayName(asked, language: language)
        let to = displayName(shopped, language: language)
        let code = language.lowercased()
        if code.hasPrefix("zh-hant") || code.hasPrefix("zh-hk") || code.hasPrefix("zh-tw") || code == "zh" {
            return "\(from)沒有回應，所以這些價錢是\(to)（\(shopped.currency)）。"
        }
        if code.hasPrefix("zh") {
            return "\(from)没有回应，所以这些价钱是\(to)（\(shopped.currency)）。"
        }
        if code.hasPrefix("ja") {
            return "\(from)が応答しなかったので、この値段は\(to)（\(shopped.currency)）です。"
        }
        return "\(asked.name) didn't answer, so these prices are \(shopped.name) (\(shopped.currency))."
    }

    public static func displayName(_ market: Market, language: String) -> String {
        let code = language.lowercased()
        let traditional = code.hasPrefix("zh-hant") || code.hasPrefix("zh-hk") || code.hasPrefix("zh-tw") || code == "zh"
        let simplified = code.hasPrefix("zh") && !traditional
        let names: [String: (traditional: String, simplified: String, japanese: String)] = [
            "hk": ("香港", "香港", "香港"),
            "sg": ("新加坡", "新加坡", "シンガポール"),
            "my": ("馬來西亞", "马来西亚", "マレーシア"),
            "jp": ("日本", "日本", "日本"),
            "kr": ("韓國", "韩国", "韓国"),
            "au": ("澳洲", "澳大利亚", "オーストラリア"),
            "us": ("美國", "美国", "アメリカ"),
            "ca": ("加拿大", "加拿大", "カナダ"),
            "uk": ("英國", "英国", "イギリス"),
            "fr": ("法國", "法国", "フランス"),
            "de": ("德國", "德国", "ドイツ"),
        ]
        guard let translated = names[market.id] else { return market.name }
        if traditional { return translated.traditional }
        if simplified { return translated.simplified }
        if code.hasPrefix("ja") { return translated.japanese }
        return market.name
    }

    /// Keeps a custom budget in the same place on the new market's scale, then snaps it
    /// onto that market's step and range. The default maps to the new default.
    public static func convertedBudget(_ amount: Double, from previousID: String, to nextID: String) -> Double {
        let previous = market(id: previousID)
        let next = market(id: nextID)
        let ratio = previous.defaultBudget > 0 ? amount / previous.defaultBudget : 1
        let scaled = next.defaultBudget * ratio
        let lower = next.budgetRange.lowerBound
        let upper = next.budgetRange.upperBound
        let clamped = min(max(scaled, lower), upper)
        let step = next.budgetStep
        guard step > 0 else { return clamped }
        let snapped = (clamped / step).rounded() * step
        return min(max(snapped, lower), upper)
    }

    public static func compareLinks(for market: Market, phrase: String) -> [WebCompare] {
        let query = QueryEscape.encode(phrase)
        var links: [WebCompare] = []
        if let url = URL(string: "https://www.google.com/search?tbm=shop&hl=en&gl=\(market.googleRegion)&q=\(query)") {
            links.append(WebCompare(title: "Google Shopping", url: url))
        }
        if let front = market.uniqlo,
           let url = URL(string: "https://www.uniqlo.com/\(front.country)/\(front.language)/search?q=\(query)") {
            links.append(WebCompare(title: "Uniqlo", url: url))
        }
        if let url = URL(string: "https://www.asos.com/search/?q=\(query)") {
            links.append(WebCompare(title: "ASOS", url: url))
        }
        if let host = amazonHosts[market.id], let url = URL(string: "https://\(host)/s?k=\(query)") {
            links.append(WebCompare(title: "Amazon", url: url))
        }
        if let host = zaloraHosts[market.id], let url = URL(string: "https://\(host)/catalog/?q=\(query)") {
            links.append(WebCompare(title: "Zalora", url: url))
        }
        if let path = zaraPaths[market.id], let url = URL(string: "https://www.zara.com/\(path)/search?searchTerm=\(query)") {
            links.append(WebCompare(title: "Zara", url: url))
        }
        if let path = hmPaths[market.id], let url = URL(string: "https://www2.hm.com/\(path)/search-results.html?q=\(query)") {
            links.append(WebCompare(title: "H&M", url: url))
        }
        return links
    }

    private static let amazonHosts = [
        "us": "www.amazon.com", "uk": "www.amazon.co.uk", "de": "www.amazon.de",
        "fr": "www.amazon.fr", "jp": "www.amazon.co.jp", "au": "www.amazon.com.au",
        "ca": "www.amazon.ca", "sg": "www.amazon.sg",
    ]
    private static let zaloraHosts = [
        "sg": "www.zalora.sg", "my": "www.zalora.com.my", "hk": "www.zalora.com.hk",
    ]
    private static let zaraPaths = [
        "us": "us/en", "uk": "uk/en", "hk": "hk/en", "sg": "sg/en", "ca": "ca/en",
        "au": "au/en", "fr": "fr/en", "de": "de/en", "jp": "jp/en", "kr": "kr/en", "my": "my/en",
    ]
    private static let hmPaths = [
        "us": "en_us", "uk": "en_gb", "sg": "en_sg", "hk": "en_hk", "au": "en_au",
        "ca": "en_ca", "fr": "fr_fr", "de": "de_de", "my": "en_asia1",
    ]

    private static func make(
        _ id: String,
        _ name: String,
        _ currency: String,
        _ budget: Double,
        _ step: Double,
        _ range: ClosedRange<Double>,
        _ country: String,
        _ language: String,
        _ shoes: ShoeSystem,
        _ fallback: String?,
        _ shopify: Bool,
        _ detail: String
    ) -> Market {
        let clientCountry = country == "uk" ? "gb" : country
        let uniqlo = Storefront(
            brand: "Uniqlo",
            host: "www.uniqlo.com",
            country: country,
            language: language,
            clientID: "uq.\(clientCountry).web-spa"
        )
        let gu = Storefront(
            brand: "GU",
            host: "www.gu-global.com",
            country: country,
            language: language,
            clientID: "gu.\(clientCountry).web-spa"
        )
        return Market(
            id: id,
            name: name,
            currency: currency,
            defaultBudget: budget,
            budgetStep: step,
            budgetRange: range,
            uniqlo: uniqlo,
            gu: id == "hk" ? nil : gu,
            allowsShopify: shopify,
            googleRegion: id == "uk" ? "uk" : id,
            shoeLabels: shoes,
            fallbackID: fallback,
            detail: detail
        )
    }
}

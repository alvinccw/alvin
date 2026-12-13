import Foundation

public enum Format {
    private static let moneyLock = NSLock()
    private static var moneyFormatters: [String: NumberFormatter] = [:]

    public static func money(_ amount: Double, _ currency: String) -> String {
        guard amount.isFinite else { return symbol(for: currency) + "—" }
        let whole = currency == "JPY" || currency == "KRW" || currency == "VND"
        let digits = whole || amount.rounded() == amount ? 0 : 2
        moneyLock.lock()
        let formatter = moneyFormatters[currency] ?? {
            let created = NumberFormatter()
            created.numberStyle = .decimal
            created.locale = Locale(identifier: "en_US")
            moneyFormatters[currency] = created
            return created
        }()
        formatter.maximumFractionDigits = digits
        formatter.minimumFractionDigits = digits
        let text = formatter.string(from: NSNumber(value: amount)) ?? String(amount)
        moneyLock.unlock()
        return symbol(for: currency) + text
    }

    /// A symbol that stays distinct across countries. A bare $ would hide whether the price is US, HK, or Singapore.
    public static func symbol(for currency: String) -> String {
        switch currency {
        case "HKD": "HK$"
        case "SGD": "S$"
        case "USD": "US$"
        case "AUD": "A$"
        case "CAD": "CA$"
        case "TWD": "NT$"
        case "CNY": "CN¥"
        case "JPY": "¥"
        case "KRW": "₩"
        case "GBP": "£"
        case "EUR": "€"
        case "MYR": "RM "
        default: currency + " "
        }
    }

    public static func sizeNumber(_ value: Double) -> String {
        guard value.isFinite else { return "—" }
        let rounded = value.rounded()
        if abs(value - rounded) < 0.01 {
            guard rounded >= Double(Int.min), rounded <= Double(Int.max) else { return String(format: "%g", value) }
            return String(Int(rounded))
        }
        return String(format: "%g", value)
    }
}

public enum WebLink {
    /// Store pages are opened in the browser. Only https links with a host are allowed through.
    public static func page(_ url: URL) -> URL? {
        guard url.scheme?.lowercased() == "https", let host = url.host, !host.isEmpty else { return nil }
        return url
    }

    public static func image(_ raw: String?, domain: String? = nil) -> URL? {
        guard let raw, !raw.isEmpty else { return nil }
        if raw.hasPrefix("https://"), let url = URL(string: raw) { return page(url) }
        if raw.hasPrefix("//"), let url = URL(string: "https:" + raw) { return page(url) }
        if let domain, raw.hasPrefix("/"), let url = URL(string: "https://\(domain)\(raw)") { return page(url) }
        return nil
    }
}

enum StockGate {
    /// A piece can be shown only when a store page, a price, and a size are all real.
    static func buyable(_ offer: Offer) -> Bool {
        guard offer.price.isFinite, offer.price > 0, offer.price < priceCeiling(offer.currency) else { return false }
        guard !offer.currency.isEmpty, !offer.productID.isEmpty else { return false }
        guard !offer.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        guard WebLink.page(offer.productURL) != nil else { return false }
        let size = offer.sizeLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        if offer.slot != .accessory, size.isEmpty { return false }
        return true
    }

    /// Won amounts sit well above a dollar, pound, or yen clothing price.
    /// Korea's own outfit budget runs up to 800,000.
    static func priceCeiling(_ currency: String) -> Double {
        currency == "KRW" ? 2_000_000 : 100_000
    }
}

enum QueryEscape {
    static func encode(_ text: String) -> String {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=?#")
        return text.addingPercentEncoding(withAllowedCharacters: allowed) ?? text
    }
}

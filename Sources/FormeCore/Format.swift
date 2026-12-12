import Foundation

public enum Format {
    public static func money(_ amount: Double, _ currency: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US")
        let whole = currency == "JPY" || currency == "KRW" || currency == "VND"
        formatter.maximumFractionDigits = whole ? 0 : 2
        formatter.minimumFractionDigits = whole ? 0 : (amount.rounded() == amount ? 0 : 2)
        let digits = formatter.string(from: NSNumber(value: amount)) ?? String(amount)
        return symbol(for: currency) + digits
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
        if abs(value - value.rounded()) < 0.01 {
            return String(Int(value.rounded()))
        }
        return String(format: "%g", value)
    }
}

enum QueryEscape {
    static func encode(_ text: String) -> String {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=?#")
        return text.addingPercentEncoding(withAllowedCharacters: allowed) ?? text
    }
}

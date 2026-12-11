import Foundation

public enum Format {
    public static func money(_ amount: Double, _ currency: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency
        let whole = currency == "JPY" || currency == "KRW" || currency == "VND"
        formatter.maximumFractionDigits = whole ? 0 : 2
        formatter.minimumFractionDigits = whole ? 0 : (amount.rounded() == amount ? 0 : 2)
        return formatter.string(from: NSNumber(value: amount)) ?? "\(currency) \(amount)"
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

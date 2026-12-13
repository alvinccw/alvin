import Foundation

enum SizeMatch {
    static func matches(label: String, slot: GarmentSlot, size: SizeProfile, shoeLabels: ShoeSystem) -> Bool {
        let trimmed = latinized(label).trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return slot == .accessory }
        if slot == .accessory, trimmed.uppercased().replacingOccurrences(of: " ", with: "") == "F" { return true }
        if isOneSize(trimmed) { return slot == .accessory }
        switch slot {
        case .top, .outerwear, .dress:
            return letterMatch(trimmed, size.letters)
        case .bottom:
            if letterMatch(trimmed, size.letters) { return true }
            return waistMatch(trimmed, size)
        case .shoes:
            return shoeMatch(trimmed, size, shoeLabels)
        case .accessory:
            if letterMatch(trimmed, size.letters) || shoeMatch(trimmed, size, shoeLabels) { return true }
            return extractedLetters(trimmed).isEmpty && numbers(in: trimmed).isEmpty
        }
    }

    /// Uniqlo Hong Kong labels sizes as 細碼, 中碼, 大碼, and 加大碼.
    static func latinized(_ label: String) -> String {
        var text = label
        let digits = ["０": "0", "１": "1", "２": "2", "３": "3", "４": "4", "５": "5", "６": "6", "７": "7", "８": "8", "９": "9"]
        for (from, to) in digits {
            text = text.replacingOccurrences(of: from, with: to)
        }
        let wide = [
            ("ＸＸＬ", "XXL"), ("ＸＸＳ", "XXS"), ("ＸＬ", "XL"), ("ＸＳ", "XS"),
            ("Ｓ", "S"), ("Ｍ", "M"), ("Ｌ", "L"),
        ]
        for (from, to) in wide {
            text = text.replacingOccurrences(of: from, with: to)
        }
        let pairs = [
            ("加細碼", "XS"), ("加细码", "XS"),
            ("特大碼", "XL"), ("特大码", "XL"),
            ("加大碼", "XL"), ("加大码", "XL"),
            ("細碼", "S"), ("细码", "S"),
            ("中碼", "M"), ("中码", "M"),
            ("大碼", "L"), ("大码", "L"),
            ("小碼", "S"), ("小码", "S"),
        ]
        for (from, to) in pairs {
            text = text.replacingOccurrences(of: from, with: " \(to) ")
        }
        return text
    }

    static func isOneSize(_ label: String) -> Bool {
        let text = label.uppercased().replacingOccurrences(of: " ", with: "")
        return ["ONESIZE", "ONE-SIZE", "OS", "FREE", "FREESIZE", "UNISEXSIZE", "均碼", "フリー", "均码"].contains(text)
    }

    private static func letterMatch(_ label: String, _ letters: [String]) -> Bool {
        let found = extractedLetters(label)
        return found.contains { letters.contains($0) }
    }

    static func extractedLetters(_ label: String) -> [String] {
        var text = label.uppercased()
        let swaps = [
            ("EXTRA LARGE", "XL"), ("EXTRA SMALL", "XS"),
            ("X LARGE", "XL"), ("X-LARGE", "XL"), ("X-SMALL", "XS"),
        ]
        for (from, to) in swaps { text = text.replacingOccurrences(of: from, with: to) }
        let pattern = #"(?<![A-Z0-9])(4XL|3XL|2XL|XXL|XXS|XL|XS|SMALL|MEDIUM|LARGE|S|M|L)(?![A-Z])"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = text as NSString
        var location = 0
        var found: [String] = []
        while location < ns.length {
            let range = NSRange(location: location, length: ns.length - location)
            guard let match = regex.firstMatch(in: text, range: range) else { break }
            let token = ns.substring(with: match.range)
            if let index = Letters.index(of: token) {
                found.append(Letters.name(index))
            }
            location = match.range.location + max(match.range.length, 1)
        }
        return found
    }

    private static func waistMatch(_ label: String, _ size: SizeProfile) -> Bool {
        let values = numbers(in: label)
        guard let first = values.first else { return false }
        if values.count >= 2, values[1] >= 26, values[1] <= 38 {
            let inseamOK = abs(values[1] - Double(size.inseamInches)) <= 2
            return inseamOK && waistNumber(first, size)
        }
        return waistNumber(first, size)
    }

    private static func waistNumber(_ value: Double, _ size: SizeProfile) -> Bool {
        if value >= 22 && value <= 48 {
            return size.waistInches.contains { abs(Double($0) - value) <= 1 }
        }
        if value >= 55 && value <= 120 {
            return size.waistInches.contains { abs(Double($0) * 2.54 - value) <= 2.2 }
        }
        if value <= 20, let letter = dressLetter(Int(value.rounded())) {
            return size.letters.contains(letter)
        }
        return false
    }

    private static func dressLetter(_ number: Int) -> String? {
        switch number {
        case 0, 1, 2: "XS"
        case 3, 4, 5, 6: "S"
        case 7, 8, 9, 10: "M"
        case 11, 12: "L"
        case 13, 14: "XL"
        case 15, 16, 17, 18: "XXL"
        default: nil
        }
    }

    private static func shoeMatch(_ label: String, _ size: SizeProfile, _ labels: ShoeSystem) -> Bool {
        for number in numbers(in: label) {
            if number >= 200 && number <= 340, close(number / 10, size.shoeCM) { return true }
            switch labels {
            case .cm:
                if number >= 21 && number <= 34, close(number, size.shoeCM) { return true }
                if number >= 34 && number <= 50, close(number, size.shoeEU) { return true }
            case .eu:
                if number >= 34 && number <= 50, close(number, size.shoeEU) { return true }
                if number >= 21 && number <= 33, close(number, size.shoeCM) { return true }
            case .uk:
                if number >= 1.5 && number <= 15, close(number, size.shoeUK) { return true }
                if number >= 34 && number <= 50, close(number, size.shoeEU) { return true }
                if number >= 21 && number <= 34, close(number, size.shoeCM) { return true }
            case .us:
                if number >= 4 && number <= 16, close(number, size.shoeUS) { return true }
                if number >= 34 && number <= 50, close(number, size.shoeEU) { return true }
                if number >= 21 && number <= 33, close(number, size.shoeCM) { return true }
            }
        }
        return false
    }

    private static func close(_ lhs: Double, _ rhs: Double) -> Bool { abs(lhs - rhs) < 0.26 }

    static func numbers(in label: String) -> [Double] {
        guard let regex = try? NSRegularExpression(pattern: #"[0-9]+(?:\.[0-9]+)?"#) else { return [] }
        let ns = label as NSString
        return regex.matches(in: label, range: NSRange(location: 0, length: ns.length)).compactMap {
            Double(ns.substring(with: $0.range))
        }
    }
}

enum TitleGate {
    static func allows(_ title: String, spec: SlotSpec) -> Bool {
        let hay = title.lowercased()
        let kids = ["kids", "baby", "toddler", "infant", "キッズ", "ベビー", "enfants", "男孩", "女孩", "兒童", "儿童", "男童", "女童", "幼児", "幼儿"]
        if kids.contains(where: { hay.contains($0) }) { return false }
        let notForSale = ["pre-order", "preorder", "coming soon", "sold out", "out of stock", "預購", "预购", "即将上市", "予約", "売り切れ", "售罄"]
        if notForSale.contains(where: { hay.contains($0) }) { return false }
        for term in spec.exclude {
            guard containsWord(hay, term) else { continue }
            if rescued(hay, term: term, slot: spec.slot) { continue }
            return false
        }
        return true
    }

    /// A whole word or a closed compound such as sweatpants, sweatshirt, overshirt, or tshirt.
    /// "Belt" does not match "belted", and a trailing plural still counts.
    static func containsWord(_ haystack: String, _ term: String) -> Bool {
        let tokens = haystack.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        return tokens.contains { token in
            if token == term || token == term + "s" || token == term + "es" { return true }
            return compoundPrefixes.contains { prefix in
                let stem = prefix + term
                return token == stem || token == stem + "s" || token == stem + "es"
            }
        }
    }

    private static let compoundPrefixes = [
        "sweat", "over", "under", "t", "tee", "rain", "wind", "track", "yoga", "cargo", "sport", "night", "base", "crew",
    ]

    /// "Dress shoes" and "dress oxfords" are shoes. "Oxford dress" is a dress.
    private static func rescued(_ haystack: String, term: String, slot: GarmentSlot) -> Bool {
        guard slot == .shoes, term == "dress" else { return false }
        let tokens = haystack.split { !$0.isLetter }.map(String.init)
        guard let dressAt = tokens.firstIndex(where: { $0 == "dress" || $0 == "dresses" }) else { return false }
        let footwear: Set<String> = [
            "shoe", "shoes", "loafer", "loafers", "oxford", "oxfords", "boot", "boots",
            "sneaker", "sneakers", "sandal", "sandals", "heel", "heels", "derby", "derbies",
            "brogue", "brogues", "mule", "mules", "slipper", "slippers",
        ]
        return tokens.dropFirst(dressAt + 1).contains { footwear.contains($0) }
    }
}

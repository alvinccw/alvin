import Foundation

enum SizeMatch {
    static func matches(label: String, slot: GarmentSlot, size: SizeProfile, shoeLabels: ShoeSystem) -> Bool {
        distance(label: label, slot: slot, size: size, shoeLabels: shoeLabels) != nil
    }

    /// 0 is the size this person wears. A higher number still fits, but it is a backup.
    static func distance(label: String, slot: GarmentSlot, size: SizeProfile, shoeLabels: ShoeSystem) -> Int? {
        let trimmed = latinized(label).trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return slot == .accessory ? 0 : nil }
        if slot == .accessory, trimmed.uppercased().replacingOccurrences(of: " ", with: "") == "F" { return 0 }
        if isOneSize(trimmed) { return slot == .accessory ? 0 : nil }
        switch slot {
        case .top, .outerwear, .dress:
            return letterDistance(trimmed, size)
        case .bottom:
            if waistNumberPresent(trimmed) { return waistDistance(trimmed, size) }
            return letterDistance(trimmed, size)
        case .shoes:
            return shoeDistance(trimmed, size, shoeLabels)
        case .accessory:
            if let letter = letterDistance(trimmed, size) { return letter }
            if let shoe = shoeDistance(trimmed, size, shoeLabels) { return shoe }
            if extractedLetters(trimmed).isEmpty && numbers(in: trimmed).isEmpty { return 0 }
            return nil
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

    /// A letter either department wears is an equal match. Only a size kept as a backup ranks lower.
    private static func letterDistance(_ label: String, _ size: SizeProfile) -> Int? {
        var best: Int?
        for letter in extractedLetters(label) {
            let rank: Int?
            if size.primaryLetters.contains(letter) {
                rank = 0
            } else if size.letters.contains(letter) {
                rank = 1
            } else {
                rank = nil
            }
            if let rank { best = min(best ?? rank, rank) }
        }
        return best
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

    private static func waistNumberPresent(_ label: String) -> Bool {
        numbers(in: label).contains { value in
            (value >= 22 && value <= 48) || (value >= 55 && value <= 120) || (value <= 20 && dressLetter(Int(value.rounded())) != nil)
        }
    }

    private static func waistDistance(_ label: String, _ size: SizeProfile) -> Int? {
        let values = numbers(in: label)
        guard let first = values.first else { return nil }
        if values.count >= 2, isWaistRange(label) {
            return rangeScore(values[0], values[1], size)
        }
        if let length = inseamInches(label, values) {
            guard abs(length - Double(size.inseamInches)) <= 2 else { return nil }
        }
        return waistScore(first, size)
    }

    /// "30-32" and "Relaxed 30-32" are a waist range. "32-30" and "32x30" are waist then length.
    private static func isWaistRange(_ label: String) -> Bool {
        guard let pair = joinedPair(label, separators: "-–~"), pair.0 <= pair.1 else { return false }
        let text = label.lowercased()
        if text.contains("inseam") || text.contains("length") || text.contains("丈") || text.contains("褲長") || text.contains("裤长") {
            return false
        }
        return true
    }

    /// Two numbers joined by a separator. The letter x inside "Relaxed" does not count.
    private static func joinedPair(_ label: String, separators: String) -> (Double, Double)? {
        let set = separators.map { NSRegularExpression.escapedPattern(for: String($0)) }.joined()
        let pattern = "([0-9]+(?:\\.[0-9]+)?)\\s*[\(set)]\\s*([0-9]+(?:\\.[0-9]+)?)"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: label, range: NSRange(label.startIndex..., in: label)),
              let left = Range(match.range(at: 1), in: label),
              let right = Range(match.range(at: 2), in: label),
              let first = Double(label[left]),
              let second = Double(label[right]) else { return nil }
        return (first, second)
    }

    private static func rangeScore(_ lhs: Double, _ rhs: Double, _ size: SizeProfile) -> Int? {
        let low = min(lhs, rhs)
        let high = max(lhs, rhs)
        for waist in size.waistInches {
            let inches = Double(waist)
            if inches >= low - 0.6 && inches <= high + 0.6 { return 0 }
            let cm = inches * 2.54
            if low >= 50, cm >= low - 1.2 && cm <= high + 1.2 { return 0 }
        }
        return nil
    }

    /// The length in inches when the label prints one. A centimeter length is converted.
    private static func inseamInches(_ label: String, _ values: [Double]) -> Double? {
        guard values.count >= 2, !isWaistRange(label) else { return nil }
        let second = values[1]
        if second >= 26 && second <= 38 { return second }
        let text = label.lowercased()
        let marked = joinedPair(label, separators: "x×/") != nil
            || text.contains("inseam") || text.contains("length") || text.contains("丈")
            || text.contains("褲長") || text.contains("裤长")
        guard marked, values[0] >= 55, second >= 60, second <= 95 else { return nil }
        return second / 2.54
    }

    private static func waistScore(_ value: Double, _ size: SizeProfile) -> Int? {
        if value >= 22 && value <= 48 {
            guard let best = size.waistInches.map({ abs(Double($0) - value) }).min() else { return nil }
            if best <= 0.6 { return 0 }
            if best <= 1 { return 1 }
            return nil
        }
        if value >= 55 && value <= 120 {
            guard let best = size.waistInches.map({ abs(Double($0) * 2.54 - value) }).min() else { return nil }
            if best <= 1.2 { return 0 }
            if best <= 2.2 { return 1 }
            return nil
        }
        if value <= 20, let letter = dressLetter(Int(value.rounded())) {
            if size.primaryLetters.contains(letter) { return 0 }
            if size.letters.contains(letter) { return 1 }
            return nil
        }
        return nil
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

    private struct TaggedShoe {
        var system: ShoeSystem?
        var fit: ShoeFit?
        var value: Double
        var millimeters: Bool
    }

    private static func shoeDistance(_ label: String, _ size: SizeProfile, _ labels: ShoeSystem) -> Int? {
        let tagged = taggedShoes(in: label)
        if !tagged.isEmpty {
            return tagged.compactMap { rank($0, size: size, fallback: labels) }.min()
        }
        var best: Int?
        for number in numbers(in: stripWidths(label)) {
            guard let rank = unlabeledRank(number, size: size, labels: labels) else { continue }
            best = min(best ?? rank, rank)
        }
        return best
    }

    /// A label that names US, UK, EU, cm, or men's and women's keeps each number on that scale.
    private static func taggedShoes(in label: String) -> [TaggedShoe] {
        let text = stripWidths(label)
            .uppercased()
            .replacingOccurrences(of: "WOMEN'S", with: "WOMENS")
            .replacingOccurrences(of: "MEN'S", with: "MENS")
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "’", with: "")
        let pattern = #"(?:(?<![A-Z])(USA|US|UK|EUR|EU|CM|MM|JP)(?![A-Z])\s*)?(?:(WOMENS|WOMEN|WOMAN|LADIES|WMN|MENS|MEN|MAN|女|男)|(?<![A-Z0-9])([MW])(?=\s*[0-9]))?\s*([0-9]+(?:\.[0-9]+)?)(?:\s*(?<![A-Z])(USA|US|UK|EUR|EU|CM|MM|JP)(?![A-Z]))?"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = text as NSString
        return regex.matches(in: text, range: NSRange(location: 0, length: ns.length)).compactMap { match in
            func group(_ index: Int) -> String? {
                let range = match.range(at: index)
                guard range.location != NSNotFound, range.length > 0 else { return nil }
                return ns.substring(with: range)
            }
            guard let numberText = group(4), let value = Double(numberText) else { return nil }
            let leading = group(1)
            let trailing = group(5)
            let system = shoeSystem(leading) ?? shoeSystem(trailing)
            let fit = shoeFit(group(2)) ?? shoeFit(group(3))
            let millimeters = leading == "MM" || trailing == "MM"
            guard system != nil || fit != nil || millimeters else { return nil }
            return TaggedShoe(system: system, fit: fit, value: value, millimeters: millimeters)
        }
    }

    private static func rank(_ token: TaggedShoe, size: SizeProfile, fallback: ShoeSystem) -> Int? {
        let system = token.system ?? fallback
        let value = scaled(token.value, millimeters: token.millimeters)
        let us = footUS(value, system: system, labelFit: token.fit, userFit: size.shoeFit)
        let loose = system == .eu && whole(token.value) && half(size.shoeEU)
        return usRank(us, foot: size.shoeUS, loose: loose)
    }

    private static func unlabeledRank(_ number: Double, size: SizeProfile, labels: ShoeSystem) -> Int? {
        var ranks: [Int] = []
        func keep(_ value: Double, _ system: ShoeSystem, _ loose: Bool) {
            let us = footUS(value, system: system, labelFit: nil, userFit: size.shoeFit)
            if let rank = usRank(us, foot: size.shoeUS, loose: loose) { ranks.append(rank) }
        }
        if number >= 200 && number <= 340 { keep(number / 10, .cm, false) }
        switch labels {
        case .cm:
            if number >= 21 && number <= 34 { keep(number, .cm, false) }
            if number >= 34 && number <= 50 { keep(number, .eu, whole(number) && half(size.shoeEU)) }
        case .eu:
            if number >= 34 && number <= 50 { keep(number, .eu, whole(number) && half(size.shoeEU)) }
            if number >= 21 && number <= 33 { keep(number, .cm, false) }
        case .uk:
            if number >= 1.5 && number <= 15 { keep(number, .uk, false) }
            if number >= 34 && number <= 50 { keep(number, .eu, whole(number) && half(size.shoeEU)) }
            if number >= 21 && number <= 34 { keep(number, .cm, false) }
        case .us:
            if number >= 4 && number <= 16 { keep(number, .us, false) }
            if number >= 34 && number <= 50 { keep(number, .eu, whole(number) && half(size.shoeEU)) }
            if number >= 21 && number <= 33 { keep(number, .cm, false) }
        }
        return ranks.min()
    }

    /// Women's US sizes sit 1.5 above the men's size for the same foot.
    private static func footUS(_ value: Double, system: ShoeSystem, labelFit: ShoeFit?, userFit: ShoeFit) -> Double {
        var us = FitEngine.unitedStates(size: value, system: system, fit: labelFit ?? userFit)
        if let labelFit, labelFit != userFit {
            us += labelFit == .mens ? 1.5 : -1.5
        }
        return us
    }

    private static func usRank(_ us: Double, foot: Double, loose: Bool) -> Int? {
        let gap = abs(us - foot)
        if gap < 0.26 { return 0 }
        if loose && gap < 0.51 { return 1 }
        return nil
    }

    private static func scaled(_ value: Double, millimeters: Bool) -> Double {
        if millimeters { return value >= 100 ? value / 10 : value }
        if value >= 200 { return value / 10 }
        return value
    }

    /// Keep the size in 9EE, 8.5EE, 10EEE, 9D, and 4E. A width beside it, as in 9 4E or 9/4E, is not a size.
    private static func stripWidths(_ label: String) -> String {
        var text = label.replacingOccurrences(
            of: #"(?<=[0-9])(?:\s*/\s*|\s+)\b(?:[2-6][AE]+|E{2,4})\b"#,
            with: "",
            options: .regularExpression
        )
        text = text.replacingOccurrences(
            of: #"([0-9]+(?:\.[0-9]+)?)E{2,4}\b"#,
            with: "$1",
            options: .regularExpression
        )
        text = text.replacingOccurrences(
            of: #"([0-9]+\.[0-9]+|[7-9]|[1-9][0-9])[ABD]\b"#,
            with: "$1",
            options: .regularExpression
        )
        text = text.replacingOccurrences(
            of: #"(?<![0-9])([4-9]|[1-9][0-9])(?:\.[0-9]+)?E\b"#,
            with: "$1",
            options: .regularExpression
        )
        text = text.replacingOccurrences(
            of: #"\b(?:[2-6][AE]+|E{2,4})\b"#,
            with: " ",
            options: .regularExpression
        )
        return text
    }

    private static func shoeSystem(_ token: String?) -> ShoeSystem? {
        switch token {
        case "US", "USA": .us
        case "UK": .uk
        case "EU", "EUR": .eu
        case "CM", "JP", "MM": .cm
        default: nil
        }
    }

    private static func shoeFit(_ token: String?) -> ShoeFit? {
        switch token {
        case "W", "WOMENS", "WOMEN", "WOMAN", "LADIES", "WMN", "女": .womens
        case "M", "MENS", "MEN", "MAN", "男": .mens
        default: nil
        }
    }

    private static func whole(_ value: Double) -> Bool { abs(value - value.rounded()) < 0.01 }

    private static func half(_ value: Double) -> Bool {
        !whole(value) && abs(value * 2 - (value * 2).rounded()) < 0.01
    }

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
        if wrongCategory(title, slot: spec.slot) { return false }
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

    /// A title that names this slot, in English or in the shop's own language.
    static func names(_ title: String, spec: SlotSpec) -> Bool {
        if wrongCategory(title, slot: spec.slot) { return false }
        let hay = title.lowercased()
        return spec.include.contains { term in
            let needle = term.lowercased()
            if needle.unicodeScalars.contains(where: { $0.value > 127 }) {
                return containsScript(hay, needle)
            }
            return containsWord(hay, needle)
        }
    }

    /// How many of the slot's own words appear in the title.
    static func hitCount(_ title: String, spec: SlotSpec) -> Int {
        let hay = title.lowercased()
        return spec.include.filter { term in
            let needle = term.lowercased()
            if needle.unicodeScalars.contains(where: { $0.value > 127 }) || needle.contains("-") {
                return containsScript(hay, needle)
            }
            return containsWord(hay, needle)
        }.count
    }

    /// Words worth requiring from a search such as "oxford shirt".
    static func queryWords(_ query: String) -> [String] {
        let skip: Set<String> = ["the", "and", "for", "with", "a", "an"]
        var seen = Set<String>()
        return query.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init).filter { word in
            word.count >= 3 && !skip.contains(word) && seen.insert(word).inserted
        }
    }

    /// Every search word is in the title. "Oxford shirt" does not cover "Linen shirt".
    static func covers(_ title: String, words: [String]) -> Bool {
        guard !words.isEmpty else { return true }
        let hay = title.lowercased()
        return words.allSatisfy { word in
            if word.unicodeScalars.contains(where: { $0.value > 127 }) { return hay.contains(word) }
            return containsWord(hay, word)
        }
    }

    /// Keep products whose title names the slot when several do. A thin result stays as it is.
    static func preferred<T>(_ items: [T], spec: SlotSpec, minimum: Int, name: (T) -> String) -> [T] {
        let named = items.filter { names(name($0), spec: spec) }
        if named.count >= minimum { return named }
        return items
    }

    /// Chinese and Japanese words for a different garment. "牛仔褲" is not a shirt.
    private static func wrongCategory(_ title: String, slot: GarmentSlot) -> Bool {
        if slot == .top, dressCut(title) { return true }
        if slot == .bottom, wideTop(title) || onePiece(title) { return true }
        if slot == .outerwear, shirtWithoutLayer(title) { return true }
        let blocked: [String]
        switch slot {
        case .top:
            blocked = ["褲", "裤", "裙", "鞋", "靴", "外套", "大衣", "襪", "靴下", "パンツ", "スカート", "シューズ", "スニーカー", "ジャケット", "コート", "ソックス"]
        case .bottom:
            blocked = ["襯衫", "恤", "上衣", "外套", "大衣", "鞋", "靴", "襪", "靴下", "シャツ", "ジャケット", "コート", "シューズ", "スニーカー", "ソックス"]
        case .dress:
            blocked = ["褲", "裤", "鞋", "靴", "外套", "大衣", "襪", "靴下", "パンツ", "シューズ", "ジャケット", "コート", "ソックス"]
        case .shoes:
            blocked = ["褲", "裤", "裙", "襯衫", "上衣", "外套", "大衣", "襪", "靴下", "パンツ", "スカート", "シャツ", "ジャケット", "コート", "ソックス"]
        case .outerwear:
            blocked = ["褲", "裤", "裙", "鞋", "靴", "襪", "靴下", "パンツ", "スカート", "シューズ", "スニーカー", "ソックス"]
        case .accessory:
            blocked = ["褲", "裤", "裙", "鞋", "靴", "襯衫", "外套", "大衣", "パンツ", "スカート", "シャツ", "ジャケット", "シューズ", "スニーカー"]
        }
        return blocked.contains { containsScript(title, $0) }
    }

    /// "Dress Oxford Shirt" is a shirt. "Jumper Dress", "Dress with Shirt Collar", and "Denim Jumper" are dresses.
    private static func dressCut(_ title: String) -> Bool {
        let tokens = title.lowercased().split { !$0.isLetter }.map(String.init)
        if let dressAt = tokens.firstIndex(where: { $0 == "dress" || $0 == "dresses" }) {
            let later = Array(tokens.dropFirst(dressAt + 1))
            let shirtNouns: Set<String> = ["shirt", "shirts", "blouse", "henley", "tee", "polo"]
            if let shirtAt = later.firstIndex(where: { shirtNouns.contains($0) }) {
                let between = later[..<shirtAt]
                if between.contains("with") || between.contains("collar") || between.contains("neckline") {
                    return true
                }
            } else if !plainButtonDown(tokens) {
                return true
            }
        }
        let jumper = tokens.contains { $0 == "jumper" || $0 == "jumpers" }
        let denim = tokens.contains("denim")
        let knit = tokens.contains { ["sweater", "sweaters", "knit", "knits", "shirt", "shirts"].contains($0) }
        return jumper && denim && !knit
    }

    /// "Dress Button-Down" is a shirt. A midi dress with a button placket is not.
    private static func plainButtonDown(_ tokens: [String]) -> Bool {
        let pair = zip(tokens, tokens.dropFirst()).contains { $0 == "button" && $1 == "down" }
        let dressShape = tokens.contains { ["midi", "maxi", "mini", "gown", "with"].contains($0) }
        return pair && !dressShape
    }

    /// "連身裙" contains "裙", but it is a dress. "Dress Pants" and "ドレスパンツ" stay bottoms. "Short Dress" does not.
    private static func onePiece(_ title: String) -> Bool {
        let marks = ["連身裙", "連衣裙", "连衣裙", "洋裝", "洋装", "ワンピース"]
        if marks.contains(where: { title.contains($0) }) { return true }
        if title.contains("ドレス") {
            let stem = productStem(title)
            if let dress = stem.range(of: "ドレス") {
                let after = stem[dress.upperBound...]
                let bottoms = ["パンツ", "スカート", "ジーンズ", "チノ", "褲", "裤"]
                let garment = bottoms.contains { word in
                    guard let found = after.range(of: word) else { return false }
                    let tail = after[found.upperBound...]
                    return !tail.hasPrefix("付き") && !tail.hasPrefix("付")
                }
                if !garment { return true }
            }
        }
        let tokens = title.lowercased().split { !$0.isLetter }.map(String.init)
        guard let dressAt = tokens.firstIndex(where: { $0 == "dress" || $0 == "dresses" }) else { return false }
        let later = tokens.dropFirst(dressAt + 1)
        let bottoms: Set<String> = [
            "pant", "pants", "trouser", "trousers", "jean", "jeans", "short", "shorts",
            "skirt", "skirts", "chino", "chinos", "jogger", "joggers", "slack", "slacks",
        ]
        guard let garment = later.firstIndex(where: { bottoms.contains($0) }) else { return true }
        let between = later[..<garment]
        return between.contains("with") || between.contains("collar") || between.contains("neckline")
    }

    /// Drops a color or lining note so "ドレスパンツ（ブラック）" stays pants and "ロングドレス（インナーパンツ付き）" stays a dress.
    private static func productStem(_ title: String) -> String {
        var text = title
        let pairs = [("（", "）"), ("(", ")")]
        for (open, close) in pairs {
            while let start = text.range(of: open) {
                if let end = text.range(of: close, range: start.upperBound..<text.endIndex) {
                    text.removeSubrange(start.lowerBound..<end.upperBound)
                } else {
                    text.removeSubrange(start.lowerBound..<text.endIndex)
                }
            }
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// "ワイド" on a shirt or sweatshirt is a fit, not a pair of pants.
    private static func wideTop(_ title: String) -> Bool {
        guard title.contains("ワイド") else { return false }
        let pants = ["パンツ", "チノ", "ジーンズ", "スカート", "ショート", "褲", "裤", "裙"]
        if pants.contains(where: { title.contains($0) }) { return false }
        let tops = ["シャツ", "スウェット", "セーター", "ニット", "ポロ", "ブラウス", "上衣"]
        return tops.contains(where: { title.contains($0) })
    }

    /// An open-collar shirt is not a coat. A shirt jacket still is.
    private static func shirtWithoutLayer(_ title: String) -> Bool {
        let hay = title.lowercased()
        let shirt = containsWord(hay, "shirt") || containsWord(hay, "polo")
            || hay.contains("シャツ") || hay.contains("ポロ") || hay.contains("襯衫") || hay.contains("恤衫")
        guard shirt else { return false }
        let layers = ["jacket", "coat", "blazer", "cardigan", "parka", "overshirt", "windbreaker", "ジャケット", "コート", "アウター", "外套", "大衣", "カーディガン", "パーカ", "開襟衫"]
        return !layers.contains { term in
            if term.unicodeScalars.contains(where: { $0.value > 127 }) { return hay.contains(term) }
            return containsWord(hay, term)
        }
    }

    /// "靴" inside "靴下" is socks, not shoes.
    private static func containsScript(_ title: String, _ term: String) -> Bool {
        if term == "靴" {
            return title.replacingOccurrences(of: "靴下", with: "").contains("靴")
        }
        return title.contains(term)
    }
}

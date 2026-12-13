import Foundation

enum Letters {
    static let all = ["XXS", "XS", "S", "M", "L", "XL", "XXL", "3XL", "4XL"]

    static func clamp(_ index: Int) -> Int { min(max(index, 0), all.count - 1) }

    static func name(_ index: Int) -> String { all[clamp(index)] }

    static func index(of raw: String) -> Int? {
        var text = raw.uppercased().replacingOccurrences(of: " ", with: "")
        switch text {
        case "2XL": text = "XXL"
        case "SMALL": text = "S"
        case "MEDIUM", "MED": text = "M"
        case "LARGE": text = "L"
        case "XLARGE", "X-LARGE", "EXTRALARGE": text = "XL"
        case "EXTRASMALL", "XSMALL", "X-SMALL": text = "XS"
        default: break
        }
        return all.firstIndex(of: text)
    }
}

public enum BodyUnits {
    public static func centimeters(feet: Int, inches: Int) -> Double {
        Double(feet * 12 + inches) * 2.54
    }

    public static func kilograms(pounds: Double) -> Double { pounds * 0.45359237 }

    public static func feetAndInches(centimeters: Double) -> (feet: Int, inches: Int) {
        let total = Int((centimeters / 2.54).rounded())
        return (max(total, 0) / 12, max(total, 0) % 12)
    }

    public static func pounds(kilograms: Double) -> Double { kilograms / 0.45359237 }
}

public enum FitEngine {
    /// Letter size from height and weight, using bands lined up with published
    /// ready-to-wear charts (a men's medium sits around a 97–104 cm chest).
    /// This is an estimate. A known size on the profile replaces it.
    public static func make(_ profile: ShopperProfile) -> SizeProfile {
        let departments: [Department] = profile.department == .all ? [.womens, .mens] : [profile.department]
        var primaries: [Int] = []
        var indexes: [Int] = []
        var waistIndexes: [(Department, Int)] = []
        for department in departments {
            let primary: Int
            if let known = profile.knownTopSize, let knownIndex = Letters.index(of: known) {
                primary = knownIndex
                primaries.append(knownIndex)
                indexes.append(knownIndex)
                if profile.fit != .regular {
                    let step = profile.fit.shift > 0 ? 1 : -1
                    indexes.append(knownIndex + step)
                }
            } else {
                let bmi = bmi(heightCM: profile.heightCM, weightKG: profile.weightKG)
                let estimated = baseIndex(bmi: bmi, department: department) + heightAdjust(profile.heightCM, department)
                primary = estimated + profile.fit.shift
                primaries.append(primary)
                indexes.append(primary)
                if profile.fit != .regular {
                    indexes.append(estimated)
                }
            }
            waistIndexes.append((department, primary))
        }

        let letters = unique(indexes.map { Letters.name($0) })
        let primaryLetters = unique(primaries.map { Letters.name($0) })
        let waists = waistInches(pairs: waistIndexes, profile: profile)
        let inseam = inseamInches(heightCM: profile.heightCM)
        let shoes = shoeEquivalents(size: profile.shoeSize, system: profile.shoeSystem, fit: profile.shoeFit)
        let summary = summaryLine(
            profile: profile,
            letters: letters,
            waists: waists,
            inseam: inseam,
            shoes: shoes
        )
        return SizeProfile(
            letters: letters,
            primaryLetters: primaryLetters,
            waistInches: waists,
            inseamInches: inseam,
            shoeUS: shoes.us,
            shoeUK: shoes.uk,
            shoeEU: shoes.eu,
            shoeCM: shoes.cm,
            shoeFit: profile.shoeFit,
            summary: summary,
            notes: notes(profile)
        )
    }

    public static func bmi(heightCM: Double, weightKG: Double) -> Double {
        let meters = heightCM / 100
        guard meters > 0 else { return 0 }
        return weightKG / (meters * meters)
    }

    public static func inseamInches(heightCM: Double) -> Int {
        switch heightCM {
        case ..<165: 28
        case ..<173: 30
        case ..<183: 32
        case ..<191: 34
        default: 36
        }
    }

    /// The same foot, written in another store's size system.
    public static func size(in system: ShoeSystem, size: Double, from: ShoeSystem, fit: ShoeFit, fromFit: ShoeFit? = nil) -> Double {
        let source = fromFit ?? fit
        let shoes = source == fit
            ? shoeEquivalents(size: size, system: from, fit: fit)
            : shoeEquivalents(size: otherFit(usSize(from: size, system: from, fit: source), from: source), system: .us, fit: fit)
        switch system {
        case .us: return shoes.us
        case .uk: return shoes.uk
        case .eu: return shoes.eu
        case .cm: return shoes.cm
        }
    }

    /// Keeps the foot when the scale changes and the old number is not a size on the new scale.
    public static func keptFoot(_ size: Double, system: ShoeSystem, from fit: ShoeFit, to next: ShoeFit) -> Double {
        guard fit != next, !system.range(for: next).contains(size) else { return size }
        let converted = self.size(in: system, size: size, from: system, fit: next, fromFit: fit)
        let bounds = system.range(for: next)
        return min(max(converted, bounds.lowerBound), bounds.upperBound)
    }

    public static func shoeEquivalents(size: Double, system: ShoeSystem, fit: ShoeFit) -> (us: Double, uk: Double, eu: Double, cm: Double) {
        let us = usSize(from: size, system: system, fit: fit)
        switch fit {
        case .mens:
            return (roundHalf(us), roundHalf(us - 1), roundHalf(us + 33), roundHalf(us + 18))
        case .womens:
            return (roundHalf(us), roundHalf(us - 2.5), roundHalf(us + 30.5), roundHalf(us + 17))
        }
    }

    /// The same foot written as a US size on the scale the label uses.
    static func unitedStates(size: Double, system: ShoeSystem, fit: ShoeFit) -> Double {
        usSize(from: size, system: system, fit: fit)
    }

    /// A women's US label is 1.5 larger than the men's label for the same foot.
    private static func otherFit(_ us: Double, from: ShoeFit) -> Double {
        from == .mens ? us + 1.5 : us - 1.5
    }

    private static func usSize(from size: Double, system: ShoeSystem, fit: ShoeFit) -> Double {
        switch (system, fit) {
        case (.us, _): return size
        case (.uk, .mens): return size + 1
        case (.uk, .womens): return size + 2.5
        case (.eu, .mens): return size - 33
        case (.eu, .womens): return size - 30.5
        case (.cm, .mens): return size - 18
        case (.cm, .womens): return size - 17
        }
    }

    private static func roundHalf(_ value: Double) -> Double { (value * 2).rounded() / 2 }

    private static func baseIndex(bmi: Double, department: Department) -> Int {
        let cuts: [Double] = department == .mens
            ? [18.5, 20.5, 22.8, 25.5, 29, 33, 37, 41]
            : [18.0, 20.0, 22.5, 25.5, 29, 33, 37, 41]
        var index = 0
        for cut in cuts {
            if bmi >= cut { index += 1 } else { break }
        }
        return index
    }

    private static func heightAdjust(_ height: Double, _ department: Department) -> Int {
        switch department {
        case .mens:
            if height < 168 { return -1 }
            if height > 188 { return 1 }
            return 0
        case .womens:
            if height < 155 { return -1 }
            if height > 178 { return 1 }
            return 0
        case .all:
            return 0
        }
    }

    private static func waistInches(pairs: [(Department, Int)], profile: ShopperProfile) -> [Int] {
        if let known = profile.knownWaistInch { return [known] }
        let men = [28, 29, 30, 32, 34, 36, 38, 40, 42]
        let women = [23, 24, 26, 28, 30, 33, 36, 39, 42]
        var values: [Int] = []
        for (department, index) in pairs {
            let table = department == .mens ? men : women
            let waist = table[Letters.clamp(index)]
            if !values.contains(waist) { values.append(waist) }
        }
        return values
    }

    private static func unique(_ values: [String]) -> [String] {
        var seen = Set<String>()
        return values.filter { seen.insert($0).inserted }
    }

    private static func summaryLine(
        profile: ShopperProfile,
        letters: [String],
        waists: [Int],
        inseam: Int,
        shoes: (us: Double, uk: Double, eu: Double, cm: Double)
    ) -> String {
        let top = letters.prefix(2).joined(separator: " or ")
        let who: String
        switch profile.department {
        case .mens: who = "men's"
        case .womens: who = "women's"
        case .all: who = "women's and men's"
        }
        let waist: String
        if profile.knownWaistInch != nil, let first = waists.first {
            waist = "waist \(first)"
        } else if waists.count > 1 {
            waist = "waist about \(waists.map(String.init).joined(separator: " or "))"
        } else if let first = waists.first {
            waist = "waist about \(first)"
        } else {
            waist = "waist estimated"
        }
        let known = profile.knownTopSize == nil ? "About a" : "Top"
        return "\(known) \(who) \(top), \(waist), inseam \(inseam). Shoe US \(Format.sizeNumber(shoes.us)), EU \(Format.sizeNumber(shoes.eu)), UK \(Format.sizeNumber(shoes.uk))."
    }

    private static func notes(_ profile: ShopperProfile) -> [String] {
        var lines: [String] = []
        if profile.knownTopSize == nil {
            lines.append("Top size is estimated from height and weight. Set the size you already wear if you know it.")
        }
        if profile.heightCM < 163 {
            lines.append("Shorter lengths: the search skips long coats and long hems.")
        } else if profile.heightCM > 185 {
            lines.append("You're tall, so longer shirts and full-length trousers stay in.")
        }
        switch profile.fit {
        case .slim:
            lines.append("Slim moves the search one size down from the estimate.")
        case .relaxed:
            lines.append("Relaxed moves the search one size up, and still checks your regular size.")
        case .oversized:
            lines.append("Oversized moves the search up, and still checks your regular size.")
        case .regular:
            break
        }
        let index = bmi(heightCM: profile.heightCM, weightKG: profile.weightKG)
        if index >= 30 {
            lines.append("Straighter cuts are preferred over skinny fits.")
        }
        return lines
    }
}

import Foundation

public enum Department: String, Codable, CaseIterable, Sendable, Hashable, Identifiable {
    case womens, mens, all
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .womens: "Women's"
        case .mens: "Men's"
        case .all: "Both"
        }
    }

    /// Men's and women's clothes use that shoe scale. Both keeps the scale already stored.
    public func shoeFit(keeping current: ShoeFit) -> ShoeFit {
        switch self {
        case .womens: .womens
        case .mens: .mens
        case .all: current
        }
    }
}

public enum ShoeFit: String, Codable, CaseIterable, Sendable, Hashable, Identifiable {
    case womens, mens
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .womens: "Women's sizing"
        case .mens: "Men's sizing"
        }
    }
}

public enum ShoeSystem: String, Codable, CaseIterable, Sendable, Hashable, Identifiable {
    case us, uk, eu, cm
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .us: "US"
        case .uk: "UK"
        case .eu: "EU"
        case .cm: "cm"
        }
    }

    public var range: ClosedRange<Double> {
        switch self {
        case .us: 4...16
        case .uk: 1.5...15
        case .eu: 34.5...50
        case .cm: 21...34
        }
    }

    /// Sizes of one scale that still name the same feet as US 4 through 16.
    public func range(for fit: ShoeFit) -> ClosedRange<Double> {
        switch (self, fit) {
        case (.us, _): 4...16
        case (.uk, .mens): 3...15
        case (.uk, .womens): 1.5...13.5
        case (.eu, .mens): 37...49
        case (.eu, .womens): 34.5...46.5
        case (.cm, .mens): 22...34
        case (.cm, .womens): 21...33
        }
    }

    public var step: Double { self == .eu ? 0.5 : 0.5 }
}

public enum FitPreference: String, Codable, CaseIterable, Sendable, Hashable, Identifiable {
    case slim, regular, relaxed, oversized
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .slim: "Slim"
        case .regular: "Regular"
        case .relaxed: "Relaxed"
        case .oversized: "Oversized"
        }
    }

    public var detail: String {
        switch self {
        case .slim: "Closer to the body."
        case .regular: "What a size chart calls normal."
        case .relaxed: "A little air in the cut."
        case .oversized: "Sized up on purpose."
        }
    }

    var shift: Int {
        switch self {
        case .slim: -1
        case .regular: 0
        case .relaxed: 1
        case .oversized: 2
        }
    }
}

public enum Climate: String, Codable, CaseIterable, Sendable, Hashable, Identifiable {
    case hot, mild, cold, mixed
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .hot: "Hot"
        case .mild: "Mild"
        case .cold: "Cold"
        case .mixed: "It changes"
        }
    }
}

public enum Occasion: String, Codable, CaseIterable, Sendable, Hashable, Identifiable {
    case everyday, work, date, weekend, travel, evening, workout
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .everyday: "Every day"
        case .work: "Work"
        case .date: "Date"
        case .weekend: "Weekend"
        case .travel: "Travel"
        case .evening: "Evening"
        case .workout: "Workout"
        }
    }
}

public enum StyleID: String, Codable, CaseIterable, Sendable, Hashable, Identifiable {
    case quiet, classic, street, smart, coastal, athletic, soft, workwear
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .quiet: "Quiet"
        case .classic: "Classic"
        case .street: "Street"
        case .smart: "Smart"
        case .coastal: "Coastal"
        case .athletic: "Athletic"
        case .soft: "Soft"
        case .workwear: "Workwear"
        }
    }

    public var detail: String {
        switch self {
        case .quiet: "Clean lines, almost no logo."
        case .classic: "Oxford, chinos, a proper shoe."
        case .street: "Oversized, wide, sneakers."
        case .smart: "Tailored enough for a meeting."
        case .coastal: "Linen, shorts, sandals."
        case .athletic: "Clothes you can move in."
        case .soft: "Knits, ease, nothing stiff."
        case .workwear: "Denim, chore coats, boots."
        }
    }
}

public enum ColorFamily: String, Codable, CaseIterable, Sendable, Hashable, Identifiable {
    case black, white, gray, navy, beige, brown
    case blue, green, red, pink, yellow, purple, orange
    public var id: String { rawValue }

    public var title: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }

    public static let neutrals: Set<ColorFamily> = [.black, .white, .gray, .navy, .beige, .brown]

    public static func detect(_ name: String) -> ColorFamily? {
        let text = name.lowercased()
        if text.isEmpty { return nil }
        let rules: [(String, ColorFamily)] = [
            ("off white", .white), ("off-white", .white),
            ("藏青", .navy), ("深藍", .navy), ("海军", .navy), ("海軍", .navy),
            ("米白", .white), ("米色", .beige), ("膚色", .beige), ("肤色", .beige),
            ("卡其", .beige), ("棕色", .brown), ("啡色", .brown), ("咖啡色", .brown),
            ("黑色", .black), ("白色", .white), ("灰色", .gray),
            ("藍色", .blue), ("蓝色", .blue), ("綠色", .green), ("绿色", .green),
            ("粉紅", .pink), ("粉红", .pink), ("粉色", .pink), ("玫紅", .pink), ("玫红", .pink),
            ("紅色", .red), ("红色", .red), ("黃色", .yellow), ("黄色", .yellow),
            ("紫色", .purple), ("橙色", .orange), ("橘色", .orange),
            ("navy", .navy), ("black", .black), ("ivory", .white),
            ("cream", .beige), ("beige", .beige), ("khaki", .beige),
            ("camel", .brown), ("brown", .brown),
            ("grey", .gray), ("gray", .gray), ("charcoal", .gray),
            ("olive", .green), ("green", .green),
            ("burgundy", .red), ("wine", .red),
            ("blue", .blue), ("white", .white), ("red", .red),
            ("pink", .pink), ("mustard", .yellow), ("yellow", .yellow),
            ("lilac", .purple), ("purple", .purple), ("orange", .orange),
            ("natural", .beige),
        ]
        for (needle, family) in rules where text.contains(needle) {
            return family
        }
        return nil
    }
}

public enum GarmentSlot: String, Codable, CaseIterable, Sendable, Hashable, Identifiable {
    case outerwear, top, dress, bottom, shoes, accessory
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .outerwear: "Layer"
        case .top: "Top"
        case .dress: "Dress"
        case .bottom: "Bottom"
        case .shoes: "Shoes"
        case .accessory: "Extra"
        }
    }

    public static let displayOrder: [GarmentSlot] = [.outerwear, .top, .dress, .bottom, .shoes, .accessory]
}

public enum HuntObjective: String, Codable, CaseIterable, Sendable, Hashable, Identifiable {
    case bestMatch, lowestPrice, biggestDiscount
    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .bestMatch: "Best match"
        case .lowestPrice: "Lowest price"
        case .biggestDiscount: "On sale"
        }
    }
}

public struct ShopperProfile: Codable, Hashable, Sendable {
    public var name: String
    public var department: Department
    public var heightCM: Double
    public var weightKG: Double
    public var shoeSize: Double
    public var shoeSystem: ShoeSystem
    public var shoeFit: ShoeFit
    public var fit: FitPreference
    public var styles: [StyleID]
    public var lovedColors: [ColorFamily]
    public var avoidedColors: [ColorFamily]
    public var occasions: [Occasion]
    public var budget: Double
    public var climate: Climate
    public var marketID: String
    public var knownTopSize: String?
    public var knownWaistInch: Int?
    /// App language: en, zh-Hant, zh-Hans, or ja. Nil keeps the phone language.
    public var languageCode: String?

    public init(
        name: String = "",
        department: Department,
        heightCM: Double,
        weightKG: Double,
        shoeSize: Double,
        shoeSystem: ShoeSystem,
        shoeFit: ShoeFit,
        fit: FitPreference = .regular,
        styles: [StyleID] = [.classic],
        lovedColors: [ColorFamily] = [],
        avoidedColors: [ColorFamily] = [],
        occasions: [Occasion] = [.everyday],
        budget: Double,
        climate: Climate = .mild,
        marketID: String,
        knownTopSize: String? = nil,
        knownWaistInch: Int? = nil,
        languageCode: String? = nil
    ) {
        self.name = name
        self.department = department
        self.heightCM = heightCM
        self.weightKG = weightKG
        self.shoeSize = shoeSize
        self.shoeSystem = shoeSystem
        self.shoeFit = shoeFit
        self.fit = fit
        self.styles = styles.isEmpty ? [.classic] : styles
        self.lovedColors = lovedColors
        self.avoidedColors = avoidedColors
        self.occasions = occasions.isEmpty ? [.everyday] : occasions
        self.budget = budget
        self.climate = climate
        self.marketID = marketID
        self.knownTopSize = knownTopSize
        self.knownWaistInch = knownWaistInch
        self.languageCode = languageCode
    }

    /// Drops NaN and values outside the ranges the steppers use, so a damaged save cannot crash formatting.
    public func sanitized() -> ShopperProfile {
        var copy = self
        copy.name = String(copy.name.prefix(40))
        copy.heightCM = Self.finite(copy.heightCM, fallback: 170, range: 140...210)
        copy.weightKG = Self.finite(copy.weightKG, fallback: 65, range: 40...180)
        let shoeRange = copy.shoeSystem.range(for: copy.shoeFit)
        copy.shoeSize = Self.finite(copy.shoeSize, fallback: shoeRange.lowerBound, range: shoeRange)
        let market = Markets.market(id: copy.marketID)
        copy.marketID = market.id
        copy.budget = Self.finite(copy.budget, fallback: market.defaultBudget, range: market.budgetRange)
        if copy.styles.isEmpty { copy.styles = [.classic] }
        if copy.occasions.isEmpty { copy.occasions = [.everyday] }
        if let waist = copy.knownWaistInch {
            copy.knownWaistInch = min(max(waist, 22), 48)
        }
        let top = copy.knownTopSize?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        copy.knownTopSize = top.isEmpty ? nil : String(top.prefix(16))
        return copy
    }

    private static func finite(_ value: Double, fallback: Double, range: ClosedRange<Double>) -> Double {
        let base = value.isFinite ? value : fallback
        return min(max(base, range.lowerBound), range.upperBound)
    }

    public static let sample = ShopperProfile(
        name: "Alex",
        department: .mens,
        heightCM: 178,
        weightKG: 75,
        shoeSize: 9,
        shoeSystem: .us,
        shoeFit: .mens,
        fit: .regular,
        styles: [.classic],
        lovedColors: [.navy],
        avoidedColors: [],
        occasions: [.work, .everyday],
        budget: 160,
        climate: .mild,
        marketID: "us"
    )
}

public struct SizeProfile: Hashable, Sendable {
    public var letters: [String]
    /// The size each department actually wears. A later letter in `letters` can be only a backup.
    public var primaryLetters: [String]
    public var waistInches: [Int]
    public var inseamInches: Int
    public var shoeUS: Double
    public var shoeUK: Double
    public var shoeEU: Double
    public var shoeCM: Double
    public var shoeFit: ShoeFit
    public var summary: String
    public var notes: [String]
}

public struct HuntResult: Sendable {
    public var offers: [Offer]
    public var notice: String?

    public init(offers: [Offer], notice: String?) {
        self.offers = offers
        self.notice = notice
    }
}

public struct Offer: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var productID: String
    public var title: String
    public var brand: String
    public var slot: GarmentSlot
    public var colorName: String
    public var colorFamily: ColorFamily?
    public var sizeLabel: String
    public var price: Double
    public var compareAt: Double?
    public var currency: String
    public var imageURL: URL?
    public var productURL: URL
    public var lowStock: Bool
    public var rating: Double?

    public var discountFraction: Double {
        guard let compareAt, compareAt > price + 0.009 else { return 0 }
        return (compareAt - price) / compareAt
    }

    public var discountPercent: Int {
        Int((discountFraction * 100).rounded())
    }
}

public struct SlotPick: Identifiable, Codable, Hashable, Sendable {
    public var slot: GarmentSlot
    public var chosen: Offer
    public var alternates: [Offer]
    public var id: GarmentSlot { slot }
}

public struct WebCompare: Identifiable, Codable, Hashable, Sendable {
    public var title: String
    public var url: URL
    public var id: String { title }
}

public struct OutfitBundle: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var occasion: Occasion
    public var objective: HuntObjective
    public var pieces: [SlotPick]
    public var currency: String
    public var total: Double
    public var compareAtTotal: Double
    public var savings: Double
    public var budget: Double
    public var overBudget: Bool
    public var summary: String
    public var fitNotes: [String]
    public var notice: String?
    public var missing: [String]
    public var sourceLine: String
    public var compareLinks: [WebCompare]
    public var marketName: String
    public var shoppedMarketID: String
    public var createdAt: Date

    public func replacing(offerID: String, in slot: GarmentSlot, language: String = "en") -> OutfitBundle {
        guard let index = pieces.firstIndex(where: { $0.slot == slot }) else { return self }
        var pick = pieces[index]
        let pool = [pick.chosen] + pick.alternates
        let wornElsewhere = Set(pieces.enumerated().filter { $0.offset != index }.map(\.element.chosen.productID))
        guard let next = pool.first(where: { $0.id == offerID }), next.id != pick.chosen.id, !wornElsewhere.contains(next.productID) else { return self }
        pick.alternates = pool.filter { $0.id != offerID }
        pick.chosen = next
        var copy = self
        copy.id = UUID()
        copy.pieces[index] = pick
        copy.recomputeTotals()
        let brands = Array(Set(copy.pieces.map(\.chosen.brand))).sorted()
        copy.sourceLine = brands.isEmpty
            ? Speech.line(.noStore, language: language)
            : Speech.stocked(at: brands, language: language)
        return copy
    }

    mutating func recomputeTotals() {
        total = pieces.reduce(0) { $0 + $1.chosen.price }
        compareAtTotal = pieces.reduce(0) { $0 + ($1.chosen.compareAt ?? $1.chosen.price) }
        savings = max(0, compareAtTotal - total)
        overBudget = total > budget + 0.5
    }
}

public struct SlotSpec: Hashable, Sendable {
    public var slot: GarmentSlot
    public var title: String
    public var queries: [String]
    public var include: [String]
    public var exclude: [String]
    public var required: Bool

    public init(slot: GarmentSlot, title: String, queries: [String], include: [String], exclude: [String], required: Bool) {
        self.slot = slot
        self.title = title
        self.queries = queries
        self.include = include
        self.exclude = exclude
        self.required = required
    }
}

public struct ColorPlan: Hashable, Sendable {
    public var base: ColorFamily
    public var accent: ColorFamily?
    public var allowed: Set<ColorFamily>
    public var note: String
}

public struct LookPlan: Hashable, Sendable {
    public var slots: [SlotSpec]
    public var fallbackSlots: [SlotSpec]
    public var color: ColorPlan
    public var summary: String
    public var searchPhrase: String
}

public struct Storefront: Hashable, Sendable {
    public var brand: String
    public var host: String
    public var country: String
    public var language: String
    public var clientID: String

    public func productURL(productID: String, priceGroup: String, colorCode: String?, sizeCode: String?) -> URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = "/\(country)/\(language)/products/\(productID)/\(priceGroup)"
        var items: [URLQueryItem] = []
        if let colorCode, !colorCode.isEmpty {
            items.append(URLQueryItem(name: "colorDisplayCode", value: colorCode))
        }
        if let sizeCode, !sizeCode.isEmpty {
            items.append(URLQueryItem(name: "sizeDisplayCode", value: sizeCode))
        }
        if !items.isEmpty { components.queryItems = items }
        return components.url
    }

    var searchURL: URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = "/\(country)/api/commerce/v5/\(language)/products"
        return components.url
    }
}

public struct Market: Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var currency: String
    public var defaultBudget: Double
    public var budgetStep: Double
    public var budgetRange: ClosedRange<Double>
    public var uniqlo: Storefront?
    public var gu: Storefront?
    public var allowsShopify: Bool
    public var googleRegion: String
    public var shoeLabels: ShoeSystem
    public var fallbackID: String?
    public var detail: String
}

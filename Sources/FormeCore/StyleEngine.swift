import Foundation

public enum StyleEngine {
    public static func plan(profile: ShopperProfile, occasion: Occasion, seed: Int) -> LookPlan {
        let style = profile.styles.first ?? .classic
        let hot = profile.climate == .hot
        let cold = profile.climate == .cold
        var shape = silhouette(for: style)

        if let second = profile.styles.dropFirst().first {
            let extra = silhouette(for: second).top.first
            if let extra, !shape.top.contains(extra) {
                shape.top = Array((shape.top + [extra]).prefix(2))
            }
        }

        if occasion == .workout {
            shape = silhouette(for: .athletic)
            shape.dress = nil
            if !cold { shape.outer = [] }
        }

        if occasion == .work && (style == .street || style == .athletic || style == .coastal) {
            shape.top = [Queries.oxford, Queries.polo]
            shape.bottom = [Queries.chino, Queries.trousers]
            shape.shoes = [Queries.leather, Queries.sneakers]
            shape.extra = [Queries.belt]
            shape.dress = nil
            shape.outer = cold ? [Queries.coat] : [Queries.blazer]
        }

        if occasion == .evening {
            shape.top = [Queries.dressShirt, Queries.oxford]
            shape.bottom = [Queries.trousers]
            shape.shoes = [Queries.leather]
            shape.outer = [Queries.blazer]
            shape.extra = [Queries.belt]
        }

        let casual = occasion == .everyday || occasion == .weekend || occasion == .travel || occasion == .workout
        if hot && casual && occasion != .work {
            let lead = shape.bottom.first ?? Queries.shorts
            shape.bottom = [Queries.shorts, lead]
            shape.outer = []
        } else if hot {
            shape.outer = []
        } else if cold {
            shape.outer = [Queries.coat, Queries.jacket]
        }

        if occasion == .workout && cold {
            shape.outer = [Queries.windbreaker, Queries.jacket]
        }

        let wantsDress = shape.dress != nil
            && (occasion == .date || occasion == .evening)
            && (profile.department == .womens || profile.department == .all)

        let color = colorPlan(profile, seed: seed)
        var slots: [SlotSpec] = []
        var fallback: [SlotSpec] = []

        if wantsDress, let dress = shape.dress {
            if !shape.outer.isEmpty { slots.append(spec(.outerwear, shape.outer, required: false)) }
            slots.append(spec(.dress, dress, required: true))
            slots.append(spec(.shoes, shape.shoes, required: true))
            slots.append(spec(.accessory, shape.extra, required: false))
            fallback = [
                spec(.top, shape.top, required: true),
                spec(.bottom, shape.bottom, required: true),
                spec(.shoes, shape.shoes, required: true),
            ]
        } else {
            if !shape.outer.isEmpty { slots.append(spec(.outerwear, shape.outer, required: false)) }
            slots.append(spec(.top, shape.top, required: true))
            slots.append(spec(.bottom, shape.bottom, required: true))
            slots.append(spec(.shoes, shape.shoes, required: true))
            slots.append(spec(.accessory, shape.extra, required: false))
        }

        let who = profile.department == .womens ? "women's" : profile.department == .mens ? "men's" : ""
        let lead = (wantsDress ? shape.dress?.first : shape.top.first) ?? Queries.oxford
        let phrase = [who, lead].filter { !$0.isEmpty }.joined(separator: " ")
        let summary = "\((profile.styles.first ?? .classic).title) for \(occasion.title.lowercased()). \(color.note)"
        return LookPlan(slots: slots, fallbackSlots: fallback, color: color, summary: summary, searchPhrase: phrase)
    }

    public static func excludes(for slot: GarmentSlot) -> [String] {
        switch slot {
        case .top:
            ["sock", "sneaker", "sandal", "belt", "jeans", "chino", "trouser", "jogger", "shorts", "skirt", "pants"]
        case .bottom:
            ["sock", "sneaker", "sandal", "belt", "shirt", "blouse", "jacket", "coat", "cardigan"]
        case .dress:
            ["sock", "sneaker", "belt", "jeans", "pants"]
        case .shoes:
            ["shirt", "pants", "jeans", "dress", "jacket", "coat", "sock", "belt", "bag", "skirt"]
        case .outerwear:
            ["sock", "sneaker", "belt", "pants", "jeans", "shorts", "skirt"]
        case .accessory:
            ["sneaker", "jeans", "pants"]
        }
    }

    static func colorPlan(_ profile: ShopperProfile, seed: Int) -> ColorPlan {
        let avoided = Set(profile.avoidedColors)
        var neutrals = ColorFamily.neutrals.subtracting(avoided).sorted { $0.rawValue < $1.rawValue }
        var forced = false
        if neutrals.isEmpty {
            neutrals = [.black, .white]
            forced = true
        }
        let accents = profile.lovedColors.filter { !ColorFamily.neutrals.contains($0) && !avoided.contains($0) }
        let accent = accents.isEmpty ? nil : accents[abs(seed) % accents.count]
        let base = neutrals[abs(seed) % neutrals.count]
        var allowed = Set(neutrals)
        if let accent { allowed.insert(accent) }
        let accentText = accent.map { "with \($0.title.lowercased())" } ?? "with the other neutrals"
        var note = "\(base.title) \(accentText)."
        if forced { note += " Every neutral was blocked, so black and white stay available." }
        return ColorPlan(base: base, accent: accent, allowed: allowed, note: note)
    }

    private struct Silhouette {
        var top: [String]
        var bottom: [String]
        var shoes: [String]
        var outer: [String]
        var extra: [String]
        var dress: [String]?
    }

    private static func silhouette(for style: StyleID) -> Silhouette {
        switch style {
        case .quiet:
            Silhouette(top: [Queries.tee, Queries.oxford], bottom: [Queries.chino, Queries.trousers], shoes: [Queries.sneakers], outer: [Queries.cardigan], extra: [Queries.socks], dress: [Queries.dress])
        case .classic:
            Silhouette(top: [Queries.oxford, Queries.dressShirt], bottom: [Queries.chino, Queries.trousers], shoes: [Queries.leather, Queries.sneakers], outer: [Queries.blazer], extra: [Queries.belt], dress: [Queries.dress])
        case .street:
            Silhouette(top: [Queries.oversizedTee, Queries.tee], bottom: [Queries.wide, Queries.jeans], shoes: [Queries.sneakers], outer: [Queries.jacket], extra: [Queries.cap], dress: nil)
        case .smart:
            Silhouette(top: [Queries.dressShirt, Queries.oxford], bottom: [Queries.trousers, Queries.chino], shoes: [Queries.leather], outer: [Queries.blazer], extra: [Queries.belt], dress: [Queries.dress])
        case .coastal:
            Silhouette(top: [Queries.linen, Queries.polo], bottom: [Queries.shorts, Queries.chino], shoes: [Queries.sandals, Queries.sneakers], outer: [Queries.overshirt], extra: [Queries.bag], dress: [Queries.dress])
        case .athletic:
            Silhouette(top: [Queries.sportTee, Queries.tee], bottom: [Queries.jogger, Queries.shorts], shoes: [Queries.sneakers], outer: [Queries.windbreaker], extra: [Queries.socks], dress: nil)
        case .soft:
            Silhouette(top: [Queries.knit, Queries.blouse], bottom: [Queries.trousers, Queries.skirt], shoes: [Queries.sandals, Queries.leather], outer: [Queries.cardigan], extra: [Queries.scarf], dress: [Queries.dress])
        case .workwear:
            Silhouette(top: [Queries.tee, Queries.oxford], bottom: [Queries.jeans, Queries.chino], shoes: [Queries.boots, Queries.sneakers], outer: [Queries.jacket], extra: [Queries.belt], dress: nil)
        }
    }

    private static func spec(_ slot: GarmentSlot, _ queries: [String], required: Bool) -> SlotSpec {
        SlotSpec(
            slot: slot,
            title: slot.title,
            queries: Array(queries.prefix(2)),
            include: include(slot),
            exclude: excludes(for: slot),
            required: required
        )
    }

    private static func include(_ slot: GarmentSlot) -> [String] {
        switch slot {
        case .top: ["shirt", "tee", "t-shirt", "blouse", "polo", "knit", "sweater", "oxford", "linen", "top"]
        case .bottom: ["pant", "chino", "trouser", "jean", "short", "skirt", "jogger", "slack"]
        case .dress: ["dress", "robe", "one-piece", "ワンピース"]
        case .shoes: ["shoe", "sneaker", "sandal", "boot", "loafer", "スニーカー", "サンダル"]
        case .outerwear: ["jacket", "coat", "blazer", "cardigan", "overshirt", "ジャケット"]
        case .accessory: ["belt", "sock", "cap", "hat", "bag", "scarf", "ベルト", "ソックス"]
        }
    }
}

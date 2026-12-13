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
            shape.top = [Queries.oxford, Queries.polo, Queries.tee]
            shape.bottom = [Queries.chino, Queries.trousers, Queries.jeans]
            shape.shoes = [Queries.leather, Queries.sneakers]
            shape.extra = [Queries.belt]
            shape.dress = nil
            shape.outer = cold ? [Queries.coat] : [Queries.blazer, Queries.jacket]
        }

        if occasion == .evening {
            shape.top = [Queries.dressShirt, Queries.oxford, Queries.polo]
            shape.bottom = [Queries.trousers, Queries.chino]
            shape.shoes = [Queries.leather, Queries.sneakers]
            shape.outer = [Queries.blazer, Queries.jacket]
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
            if !shape.outer.isEmpty { slots.append(spec(.outerwear, shape.outer, required: false, seed: seed)) }
            slots.append(spec(.dress, dress, required: true, seed: seed))
            slots.append(spec(.shoes, shape.shoes, required: true, seed: seed))
            slots.append(spec(.accessory, shape.extra, required: false, seed: seed))
            fallback = [
                spec(.top, shape.top, required: true, seed: seed),
                spec(.bottom, shape.bottom, required: true, seed: seed),
                spec(.shoes, shape.shoes, required: true, seed: seed),
            ]
        } else {
            if !shape.outer.isEmpty { slots.append(spec(.outerwear, shape.outer, required: false, seed: seed)) }
            slots.append(spec(.top, shape.top, required: true, seed: seed))
            slots.append(spec(.bottom, shape.bottom, required: true, seed: seed))
            slots.append(spec(.shoes, shape.shoes, required: true, seed: seed))
            slots.append(spec(.accessory, shape.extra, required: false, seed: seed))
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
            Silhouette(top: [Queries.tee, Queries.oxford, Queries.knit], bottom: [Queries.chino, Queries.trousers, Queries.jeans], shoes: [Queries.sneakers, Queries.leather], outer: [Queries.cardigan, Queries.jacket], extra: [Queries.socks], dress: [Queries.dress])
        case .classic:
            Silhouette(top: [Queries.oxford, Queries.dressShirt, Queries.polo], bottom: [Queries.chino, Queries.trousers, Queries.jeans], shoes: [Queries.leather, Queries.sneakers], outer: [Queries.blazer, Queries.jacket], extra: [Queries.belt], dress: [Queries.dress])
        case .street:
            Silhouette(top: [Queries.oversizedTee, Queries.tee, Queries.polo], bottom: [Queries.wide, Queries.jeans, Queries.chino], shoes: [Queries.sneakers, Queries.boots], outer: [Queries.jacket, Queries.overshirt], extra: [Queries.cap], dress: nil)
        case .smart:
            Silhouette(top: [Queries.dressShirt, Queries.oxford, Queries.polo], bottom: [Queries.trousers, Queries.chino, Queries.jeans], shoes: [Queries.leather, Queries.sneakers], outer: [Queries.blazer, Queries.jacket], extra: [Queries.belt], dress: [Queries.dress])
        case .coastal:
            Silhouette(top: [Queries.linen, Queries.polo, Queries.tee], bottom: [Queries.shorts, Queries.chino, Queries.trousers], shoes: [Queries.sandals, Queries.sneakers], outer: [Queries.overshirt, Queries.jacket], extra: [Queries.bag], dress: [Queries.dress])
        case .athletic:
            Silhouette(top: [Queries.sportTee, Queries.tee, Queries.polo], bottom: [Queries.jogger, Queries.shorts, Queries.trousers], shoes: [Queries.sneakers, Queries.boots], outer: [Queries.windbreaker, Queries.jacket], extra: [Queries.socks], dress: nil)
        case .soft:
            Silhouette(top: [Queries.knit, Queries.blouse, Queries.tee], bottom: [Queries.trousers, Queries.skirt, Queries.chino], shoes: [Queries.sandals, Queries.leather], outer: [Queries.cardigan, Queries.jacket], extra: [Queries.scarf], dress: [Queries.dress])
        case .workwear:
            Silhouette(top: [Queries.tee, Queries.oxford, Queries.overshirt], bottom: [Queries.jeans, Queries.chino, Queries.trousers], shoes: [Queries.boots, Queries.sneakers], outer: [Queries.jacket, Queries.overshirt], extra: [Queries.belt], dress: nil)
        }
    }

    private static func spec(_ slot: GarmentSlot, _ queries: [String], required: Bool, seed: Int) -> SlotSpec {
        var seen = Set<String>()
        let unique = queries.filter { seen.insert($0).inserted }
        let shift = unique.isEmpty ? 0 : abs(seed) % unique.count
        let rotated = unique.isEmpty ? unique : Array(unique[shift...] + unique[..<shift])
        return SlotSpec(
            slot: slot,
            title: slot.title,
            queries: Array(rotated.prefix(2)),
            include: include(slot),
            exclude: excludes(for: slot),
            required: required
        )
    }

    private static func include(_ slot: GarmentSlot) -> [String] {
        switch slot {
        case .top: ["shirt", "tee", "t-shirt", "blouse", "polo", "knit", "sweater", "jumper", "oxford", "linen", "top", "襯衫", "恤衫", "T恤", "上衣", "針織", "毛衣", "シャツ", "ニット", "ブラウス", "ポロ", "セーター", "スウェット"]
        case .bottom: ["pant", "chino", "trouser", "jean", "short", "skirt", "jogger", "slack", "褲", "裤", "裙", "短褲", "牛仔褲", "パンツ", "ジーンズ", "スカート", "ショート", "チノ", "ワイド"]
        case .dress: ["dress", "robe", "one-piece", "連身裙", "ワンピース", "洋裝"]
        case .shoes: ["shoe", "sneaker", "sandal", "boot", "loafer", "heel", "pump", "鞋", "靴", "運動鞋", "涼鞋", "スニーカー", "サンダル", "ブーツ", "ローファー", "パンプス"]
        case .outerwear: ["jacket", "coat", "blazer", "cardigan", "overshirt", "parka", "windbreaker", "外套", "大衣", "夾克", "開襟", "ジャケット", "コート", "カーディガン", "パーカ", "ウィンドブレーカー"]
        case .accessory: ["belt", "sock", "cap", "hat", "bag", "scarf", "皮帶", "襪子", "帽子", "袋子", "圍巾", "ベルト", "ソックス", "靴下"]
        }
    }
}

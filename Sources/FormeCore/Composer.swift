import Foundation

enum Ranker {
    static func prepare(
        _ offers: [Offer],
        spec: SlotSpec,
        plan: LookPlan,
        objective: HuntObjective,
        currency: String,
        excluding: Set<String>,
        seed: Int = 0,
        size: SizeProfile? = nil,
        shoeLabels: ShoeSystem = .us
    ) -> [Offer] {
        let priced = offers.filter { offer in
            offer.currency == currency && StockGate.buyable(offer) && TitleGate.allows(offer.title, spec: spec)
        }
        var pool = priced.filter { offer in
            guard let family = offer.colorFamily else { return true }
            return plan.color.allowed.contains(family)
        }
        if pool.isEmpty { pool = priced }
        var seen = Set<String>()
        pool = pool.filter { seen.insert($0.id).inserted }
        let fresh = pool.filter { !excluding.contains($0.productID) }
        if !fresh.isEmpty { pool = fresh }
        pool = namedProducts(pool, spec: spec)
        let ranked = pool.sorted { lhs, rhs in
            if let size {
                let leftFit = SizeMatch.distance(label: lhs.sizeLabel, slot: lhs.slot, size: size, shoeLabels: shoeLabels) ?? 9
                let rightFit = SizeMatch.distance(label: rhs.sizeLabel, slot: rhs.slot, size: size, shoeLabels: shoeLabels) ?? 9
                if leftFit != rightFit { return leftFit < rightFit }
            }
            switch objective {
            case .lowestPrice:
                if lhs.price != rhs.price { return lhs.price < rhs.price }
                if lhs.lowStock != rhs.lowStock { return rhs.lowStock }
                return score(lhs, spec, plan) > score(rhs, spec, plan)
            case .biggestDiscount:
                if lhs.discountFraction != rhs.discountFraction { return lhs.discountFraction > rhs.discountFraction }
                if lhs.lowStock != rhs.lowStock { return rhs.lowStock }
                return lhs.price < rhs.price
            case .bestMatch:
                let left = score(lhs, spec, plan)
                let right = score(rhs, spec, plan)
                if left != right { return left > right }
                if lhs.lowStock != rhs.lowStock { return rhs.lowStock }
                return lhs.price < rhs.price
            }
        }
        guard fresh.isEmpty, !excluding.isEmpty else { return ranked }
        return rotateProducts(ranked, seed: seed, slot: spec.slot)
    }

    /// Move to the next product, not the next color of the same product.
    /// Top and bottom use different phases so they do not stay locked in the old pairing.
    private static func rotateProducts(_ ranked: [Offer], seed: Int, slot: GarmentSlot) -> [Offer] {
        var order: [String] = []
        var grouped: [String: [Offer]] = [:]
        for offer in ranked {
            if grouped[offer.productID] == nil { order.append(offer.productID) }
            grouped[offer.productID, default: []].append(offer)
        }
        guard order.count > 1 else { return ranked }
        let phase: Int
        switch slot {
        case .top, .dress: phase = 1
        case .bottom: phase = 2
        case .outerwear: phase = 3
        case .shoes: phase = 0
        case .accessory: phase = 4
        }
        var shift = (abs(seed) + phase) % order.count
        if shift == 0, slot == .top || slot == .dress { shift = 1 }
        guard shift != 0 else { return ranked }
        let turned = Array(order[shift...] + order[..<shift])
        return turned.flatMap { grouped[$0] ?? [] }
    }

    /// When several products name the slot, a cheaper title that does not is left out.
    private static func namedProducts(_ pool: [Offer], spec: SlotSpec) -> [Offer] {
        let named = Set(pool.filter { TitleGate.names($0.title, spec: spec) }.map(\.productID))
        guard named.count >= 3 else { return pool }
        return pool.filter { named.contains($0.productID) }
    }

    static func score(_ offer: Offer, _ spec: SlotSpec, _ plan: LookPlan) -> Double {
        let hits = TitleGate.hitCount(offer.title, spec: spec)
        var color = 0.4
        if let family = offer.colorFamily {
            if family == plan.color.base { color = 1.5 }
            else if family == plan.color.accent { color = 1.7 }
            else if ColorFamily.neutrals.contains(family) { color = 1.0 }
            else { color = 0.5 }
            if (spec.slot == .shoes || spec.slot == .accessory) && ColorFamily.neutrals.contains(family) {
                color += 0.5
            }
        }
        let rating = min(max(offer.rating ?? 4, 0), 5) / 5
        let sale = min(offer.discountFraction * 3, 1.5)
        return Double(hits) * 1.2 + color + rating + sale
    }
}

enum Composer {
    /// One offer per product, in ranked order. A swap is another garment, not another color of the same one.
    static func oneEach(_ ranked: [Offer]) -> [Offer] {
        var seen = Set<String>()
        return ranked.filter { seen.insert($0.productID).inserted }
    }

    static func compose(
        slotOffers: [GarmentSlot: [Offer]],
        plan: LookPlan,
        objective: HuntObjective,
        currency: String,
        budget: Double,
        excluding: Set<String>,
        seed: Int = 0,
        size: SizeProfile? = nil,
        shoeLabels: ShoeSystem = .us
    ) -> [SlotPick] {
        var chosenColors: [ColorFamily] = []
        var taken = Set<String>()
        var picks: [SlotPick] = []
        let specs = activeSlots(plan: plan, slotOffers: slotOffers)
        for spec in specs.filter(\.required) + specs.filter({ !$0.required }) {
            let ranked = Ranker.prepare(
                slotOffers[spec.slot] ?? [],
                spec: spec,
                plan: plan,
                objective: objective,
                currency: currency,
                excluding: excluding,
                seed: seed,
                size: size,
                shoeLabels: shoeLabels
            )
            let remaining = ranked.filter { !taken.contains($0.productID) }
            let compatible = remaining.filter { colorOK($0, chosen: chosenColors, plan: plan, slot: spec.slot) }
            let list = oneEach(compatible.isEmpty ? remaining : compatible)
            guard let best = list.first else { continue }
            let heldPool = ranked.filter { taken.contains($0.productID) }
            let heldCompatible = heldPool.filter { colorOK($0, chosen: chosenColors, plan: plan, slot: spec.slot) }
            let held = oneEach(heldCompatible.isEmpty ? heldPool : heldCompatible)
            let alternates = Array(list.dropFirst().prefix(8)) + held
            picks.append(SlotPick(slot: spec.slot, chosen: best, alternates: alternates))
            taken.insert(best.productID)
            if let family = best.colorFamily { chosenColors.append(family) }
        }
        repair(&picks, budget: budget, hold: excluding, size: size, shoeLabels: shoeLabels)
        picks.sort { order($0.slot) < order($1.slot) }
        return picks
    }

    /// Several full outfits from the same stock, each using different products.
    static func composeMany(
        slotOffers: [GarmentSlot: [Offer]],
        plan: LookPlan,
        objective: HuntObjective,
        currency: String,
        budget: Double,
        excluding: Set<String>,
        seed: Int = 0,
        avoiding: [Set<String>] = [],
        openSet: Set<String>? = nil,
        limit: Int = 3,
        size: SizeProfile? = nil,
        shoeLabels: ShoeSystem = .us
    ) -> [[SlotPick]] {
        var sets: [[SlotPick]] = []
        var used = excluding
        var attempt = 0
        var fallback: [SlotPick]?
        let open = openSet ?? avoiding.first
        while sets.count < limit && attempt < limit + 4 {
            let picks = compose(
                slotOffers: slotOffers,
                plan: plan,
                objective: objective,
                currency: currency,
                budget: budget,
                excluding: used,
                seed: seed + attempt,
                size: size,
                shoeLabels: shoeLabels
            )
            attempt += 1
            let ids = Set(picks.map(\.chosen.productID))
            if ids.isEmpty { break }
            if sets.contains(where: { Set($0.map(\.chosen.productID)) == ids }) { break }
            if avoiding.contains(ids) {
                if ids != open { fallback = picks }
                else if fallback == nil { fallback = picks }
                continue
            }
            // Reusing a product already chosen, or already on screen, is a reshuffle.
            // Keep one of those, and do not fill the rest of the row with repeats.
            let reshuffle = !ids.isDisjoint(with: used)
            if reshuffle && !sets.isEmpty { break }
            sets.append(picks)
            if reshuffle { break }
            used.formUnion(ids)
        }
        if sets.isEmpty, let fallback { return [fallback] }
        return sets
    }

    /// A shirt, pants, and shoes that are all in stock should be the outfit on screen.
    /// A set missing one of those stays available behind it.
    static func preferComplete(_ groups: [[SlotPick]], dressRequested: Bool) -> [[SlotPick]] {
        func complete(_ picks: [SlotPick]) -> Bool {
            guard !picks.isEmpty else { return false }
            let gotDress = picks.contains { $0.slot == .dress }
            let required: [GarmentSlot] = dressRequested && gotDress ? [.dress, .shoes] : [.top, .bottom, .shoes]
            return required.allSatisfy { slot in picks.contains { $0.slot == slot } }
        }
        let ready = groups.filter(complete)
        guard !ready.isEmpty else { return groups }
        return ready + groups.filter { !complete($0) }
    }

    /// A date look asks for a dress first. When that search is empty, the top and bottom
    /// that were loaded as a fallback have to become the slots that get composed.
    static func activeSlots(plan: LookPlan, slotOffers: [GarmentSlot: [Offer]]) -> [SlotSpec] {
        let dressMissing = plan.slots.contains { $0.slot == .dress } && (slotOffers[.dress] ?? []).isEmpty
        guard dressMissing, !plan.fallbackSlots.isEmpty else { return plan.slots }
        var specs = plan.slots.filter { $0.slot != .dress }
        for spec in plan.fallbackSlots where !specs.contains(where: { $0.slot == spec.slot }) {
            specs.append(spec)
        }
        return specs.sorted { order($0.slot) < order($1.slot) }
    }

    private static func colorOK(_ offer: Offer, chosen: [ColorFamily], plan: LookPlan, slot: GarmentSlot) -> Bool {
        guard let family = offer.colorFamily else { return true }
        guard plan.color.allowed.contains(family) else { return false }
        if slot == .shoes || slot == .accessory {
            if ColorFamily.neutrals.contains(family) { return true }
            return chosen.contains(family)
        }
        return true
    }

    private static func repair(_ picks: inout [SlotPick], budget: Double, hold: Set<String>, size: SizeProfile?, shoeLabels: ShoeSystem) {
        func total(_ picks: [SlotPick]) -> Double { picks.reduce(0) { $0 + $1.chosen.price } }
        while total(picks) > budget + 0.5 {
            var best: (index: Int, offer: Offer, saved: Double)?
            for (index, pick) in picks.enumerated() {
                let taken = Set(picks.enumerated().filter { $0.offset != index }.map(\.element.chosen.productID))
                for alternate in pick.alternates where alternate.price + 0.5 < pick.chosen.price && !hold.contains(alternate.productID) && !taken.contains(alternate.productID) {
                    if let size {
                        let worn = SizeMatch.distance(label: pick.chosen.sizeLabel, slot: pick.slot, size: size, shoeLabels: shoeLabels) ?? 9
                        let next = SizeMatch.distance(label: alternate.sizeLabel, slot: alternate.slot, size: size, shoeLabels: shoeLabels) ?? 9
                        if next > worn { continue }
                    }
                    let saved = pick.chosen.price - alternate.price
                    if best == nil || saved > best!.saved {
                        best = (index, alternate, saved)
                    }
                }
            }
            if let best {
                var pick = picks[best.index]
                let previous = pick.chosen
                pick.chosen = best.offer
                pick.alternates = [previous] + pick.alternates.filter { $0.id != best.offer.id }
                picks[best.index] = pick
                continue
            }
            let optional: [GarmentSlot] = [.accessory, .outerwear]
            guard let slot = optional.first(where: { slot in picks.contains { $0.slot == slot } }) else { return }
            picks.removeAll { $0.slot == slot }
        }
    }

    private static func order(_ slot: GarmentSlot) -> Int {
        GarmentSlot.displayOrder.firstIndex(of: slot) ?? 0
    }
}

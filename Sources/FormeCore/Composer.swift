import Foundation

enum Ranker {
    static func prepare(
        _ offers: [Offer],
        spec: SlotSpec,
        plan: LookPlan,
        objective: HuntObjective,
        currency: String,
        excluding: Set<String>,
        seed: Int = 0
    ) -> [Offer] {
        var pool = offers.filter { offer in
            offer.currency == currency && offer.price > 0 && TitleGate.allows(offer.title, spec: spec)
        }
        pool = pool.filter { offer in
            guard let family = offer.colorFamily else { return true }
            return plan.color.allowed.contains(family)
        }
        var seen = Set<String>()
        pool = pool.filter { seen.insert($0.id).inserted }
        let fresh = pool.filter { !excluding.contains($0.productID) }
        if !fresh.isEmpty { pool = fresh }
        let ranked = pool.sorted { lhs, rhs in
            switch objective {
            case .lowestPrice:
                if lhs.price != rhs.price { return lhs.price < rhs.price }
                return score(lhs, spec, plan) > score(rhs, spec, plan)
            case .biggestDiscount:
                if lhs.discountFraction != rhs.discountFraction { return lhs.discountFraction > rhs.discountFraction }
                return lhs.price < rhs.price
            case .bestMatch:
                let left = score(lhs, spec, plan)
                let right = score(rhs, spec, plan)
                if left != right { return left > right }
                return lhs.price < rhs.price
            }
        }
        guard fresh.isEmpty, !excluding.isEmpty, ranked.count > 1 else { return ranked }
        // The shortlist is already on screen. Shift the main piece further than the others
        // so the next outfit is a different combination, not the same cheapest set again.
        var shift = abs(seed) % ranked.count
        if spec.slot == .top || spec.slot == .dress || spec.slot == .bottom {
            shift = (shift + 1) % ranked.count
        }
        guard shift != 0 else { return ranked }
        return Array(ranked[shift...] + ranked[..<shift])
    }

    static func score(_ offer: Offer, _ spec: SlotSpec, _ plan: LookPlan) -> Double {
        let title = offer.title.lowercased()
        let hits = spec.include.filter { title.contains($0) }.count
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
        let rating = (offer.rating ?? 4) / 5
        let sale = min(offer.discountFraction * 3, 1.5)
        return Double(hits) * 1.2 + color + rating + sale
    }
}

enum Composer {
    static func compose(
        slotOffers: [GarmentSlot: [Offer]],
        plan: LookPlan,
        objective: HuntObjective,
        currency: String,
        budget: Double,
        excluding: Set<String>,
        seed: Int = 0
    ) -> [SlotPick] {
        var chosenColors: [ColorFamily] = []
        var picks: [SlotPick] = []
        for spec in activeSlots(plan: plan, slotOffers: slotOffers) {
            let ranked = Ranker.prepare(
                slotOffers[spec.slot] ?? [],
                spec: spec,
                plan: plan,
                objective: objective,
                currency: currency,
                excluding: excluding,
                seed: seed
            )
            let compatible = ranked.filter { colorOK($0, chosen: chosenColors, plan: plan, slot: spec.slot) }
            let list = compatible.isEmpty ? ranked : compatible
            guard let best = list.first else { continue }
            picks.append(SlotPick(slot: spec.slot, chosen: best, alternates: Array(list.dropFirst().prefix(6))))
            if let family = best.colorFamily { chosenColors.append(family) }
        }
        repair(&picks, budget: budget)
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
        limit: Int = 3
    ) -> [[SlotPick]] {
        var sets: [[SlotPick]] = []
        var used = excluding
        for _ in 0..<limit {
            let picks = compose(
                slotOffers: slotOffers,
                plan: plan,
                objective: objective,
                currency: currency,
                budget: budget,
                excluding: used,
                seed: seed
            )
            let ids = Set(picks.map(\.chosen.productID))
            if ids.isEmpty { break }
            if sets.contains(where: { Set($0.map(\.chosen.productID)) == ids }) { break }
            // A pick from `used` means the shortlist was already taken, so this is a reshuffle.
            // Keep one reshuffled outfit, and do not fill the rest of the row with repeats.
            let reshuffle = !ids.isDisjoint(with: used)
            if reshuffle && !sets.isEmpty { break }
            sets.append(picks)
            if reshuffle { break }
            used.formUnion(ids)
        }
        return sets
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

    private static func repair(_ picks: inout [SlotPick], budget: Double) {
        func total(_ picks: [SlotPick]) -> Double { picks.reduce(0) { $0 + $1.chosen.price } }
        guard total(picks) > budget + 0.5 else { return }
        var best: (index: Int, offer: Offer, saved: Double)?
        for (index, pick) in picks.enumerated() {
            for alternate in pick.alternates where alternate.price + 0.5 < pick.chosen.price {
                let saved = pick.chosen.price - alternate.price
                if best == nil || saved > best!.saved {
                    best = (index, alternate, saved)
                }
            }
        }
        guard let best else { return }
        var pick = picks[best.index]
        let previous = pick.chosen
        pick.chosen = best.offer
        pick.alternates = [previous] + pick.alternates.filter { $0.id != best.offer.id }
        picks[best.index] = pick
    }

    private static func order(_ slot: GarmentSlot) -> Int {
        GarmentSlot.displayOrder.firstIndex(of: slot) ?? 0
    }
}

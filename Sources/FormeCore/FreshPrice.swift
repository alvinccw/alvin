import Foundation

public enum FreshPrice {
    /// A store answered with the sizes it can sell now, or the check did not complete.
    public enum Reading: Sendable {
        case unchanged
        case current([Offer])
    }

    public static func key(_ offer: Offer) -> String {
        "\(offer.brand)|\(offer.productID)|\(offer.slot.rawValue)"
    }

    /// Rewrites prices and stock from a live reading. A failed check keeps the previous numbers.
    public static func refresh(_ bundle: OutfitBundle, readings: [String: Reading], language: String, now: Date) -> OutfitBundle {
        var copy = bundle
        var gone: [(String, String)] = []
        var touched = false
        var pieces: [SlotPick] = []
        for pick in bundle.pieces {
            let reading = readings[key(pick.chosen)] ?? .unchanged
            if case .current = reading { touched = true }
            let alternates = pick.alternates.compactMap { offer -> Offer? in
                let alternateReading = readings[key(offer)] ?? .unchanged
                if case .current = alternateReading { touched = true }
                return updated(offer, reading: alternateReading, currency: bundle.currency)
            }
            if let chosen = updated(pick.chosen, reading: reading, currency: bundle.currency) {
                pieces.append(SlotPick(slot: pick.slot, chosen: chosen, alternates: alternates.filter { $0.id != chosen.id }))
            } else {
                gone.append((pick.chosen.title, pick.chosen.sizeLabel))
                if !copy.missing.contains(pick.slot.title) {
                    copy.missing.append(pick.slot.title)
                }
            }
        }
        copy.pieces = pieces
        copy.recomputeTotals()
        let brands = Array(Set(pieces.map(\.chosen.brand))).sorted()
        copy.sourceLine = brands.isEmpty
            ? Speech.line(.noStore, language: language)
            : Speech.stocked(at: brands, language: language)
        if !gone.isEmpty {
            let line = gone.map { Speech.soldOut($0.0, size: $0.1, language: language) }.joined(separator: " ")
            copy.notice = [copy.notice, line].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ")
        }
        if touched { copy.createdAt = now }
        return copy
    }

    private static func updated(_ offer: Offer, reading: Reading, currency: String) -> Offer? {
        switch reading {
        case .unchanged:
            return offer
        case .current(let fresh):
            let priced = fresh.filter { $0.currency == currency && StockGate.buyable($0) }
            if fresh.isEmpty { return nil }
            if priced.isEmpty { return offer }
            return match(offer, priced)
        }
    }

    private static func match(_ offer: Offer, _ fresh: [Offer]) -> Offer? {
        let next: Offer?
        if let exact = fresh.first(where: { $0.id == offer.id }) {
            next = exact
        } else {
            let size = offer.sizeLabel.trimmingCharacters(in: .whitespacesAndNewlines)
            let color = offer.colorName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            next = fresh.first { candidate in
                candidate.productID == offer.productID
                    && candidate.sizeLabel.trimmingCharacters(in: .whitespacesAndNewlines) == size
                    && candidate.colorName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == color
            }
        }
        guard var next else { return nil }
        if next.imageURL == nil { next.imageURL = offer.imageURL }
        if next.rating == nil { next.rating = offer.rating }
        return next
    }
}

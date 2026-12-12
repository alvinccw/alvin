import SwiftUI
import FormeCore

struct LookBoard: View {
    var pieces: [SlotPick]
    var language: String

    private var worn: [SlotPick] {
        let order: [GarmentSlot] = [.outerwear, .dress, .top, .bottom, .shoes, .accessory]
        return order.compactMap { slot in pieces.first { $0.slot == slot } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.text("How this set looks", language))
                .font(FormeFont.sans(13, weight: .semibold))
                .foregroundStyle(FormeColor.muted)
                .textCase(.uppercase)
                .tracking(0.5)
            VStack(spacing: -18) {
                ForEach(worn) { pick in
                    piece(pick)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .padding(16)
        .formeCard()
    }

    private func piece(_ pick: SlotPick) -> some View {
        VStack(spacing: 6) {
            let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
            Group {
                if let url = pick.chosen.imageURL {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        default:
                            FormeColor.chip
                        }
                    }
                } else {
                    FormeColor.chip
                }
            }
            .frame(width: width(pick.slot), height: height(pick.slot))
            .clipShape(shape)
            .overlay(shape.stroke(FormeColor.paper, lineWidth: 3))
            Text(L10n.text(pick.slot.title, language))
                .font(FormeFont.sans(12, weight: .semibold))
                .foregroundStyle(FormeColor.muted)
        }
    }

    private func width(_ slot: GarmentSlot) -> CGFloat {
        switch slot {
        case .dress: 168
        case .top, .outerwear, .bottom: 150
        case .shoes: 120
        case .accessory: 88
        }
    }

    private func height(_ slot: GarmentSlot) -> CGFloat {
        switch slot {
        case .dress: 210
        case .outerwear, .top: 140
        case .bottom: 150
        case .shoes: 80
        case .accessory: 80
        }
    }
}

struct LookBody: View {
    var bundle: OutfitBundle
    var allowsSwap: Bool
    var savedCopy: Bool
    var language: String = "en"
    var onSwap: (GarmentSlot) -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                LookBoard(pieces: bundle.pieces, language: language)
                Text(bundle.summary)
                    .font(FormeFont.sans(15))
                    .foregroundStyle(FormeColor.muted)
                Text(Format.money(bundle.total, bundle.currency))
                    .font(FormeFont.display(42))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                if bundle.savings > 0.5 {
                    Text("\(Format.money(bundle.savings, bundle.currency)) \(L10n.text("off the full price.", language))")
                        .font(FormeFont.sans(15, weight: .semibold))
                        .foregroundStyle(FormeColor.sale)
                }
                Text(budgetLine)
                    .font(FormeFont.sans(15))
                    .foregroundStyle(bundle.overBudget ? FormeColor.accent : FormeColor.muted)
                Text(bundle.sourceLine)
                    .font(FormeFont.sans(14))
                    .foregroundStyle(FormeColor.muted)
                if savedCopy {
                    Text("Prices from \(bundle.createdAt.formatted(date: .abbreviated, time: .omitted)).")
                        .font(FormeFont.sans(13))
                        .foregroundStyle(FormeColor.muted)
                }
            }

            if let notice = bundle.notice, !notice.isEmpty {
                Text(notice)
                    .font(FormeFont.sans(15))
                    .foregroundStyle(FormeColor.ink)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .formeCard()
            }

            ForEach(bundle.pieces) { pick in
                PieceCard(offer: pick.chosen, slotTitle: L10n.text(pick.slot.title, language), allowsSwap: allowsSwap && !pick.alternates.isEmpty, language: language) {
                    onSwap(pick.slot)
                } buy: {
                    openURL(pick.chosen.productURL)
                }
            }

            if !bundle.fitNotes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    SectionLabel(text: L10n.text("Why this fit", language))
                    ForEach(bundle.fitNotes, id: \.self) { note in
                        Text(note).font(FormeFont.sans(15))
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .formeCard()
            }

            if !bundle.compareLinks.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    SectionLabel(text: L10n.text("Cheaper somewhere else?", language))
                    Text(L10n.text("These open a search for the same kind of clothes. A price is counted above only when your size is in stock.", language))
                        .font(FormeFont.sans(14))
                        .foregroundStyle(FormeColor.muted)
                    ForEach(bundle.compareLinks) { link in
                        Button {
                            openURL(link.url)
                        } label: {
                            HStack {
                                Text(link.title).font(FormeFont.sans(16, weight: .semibold))
                                Spacer()
                                Image(systemName: "arrow.up.right")
                            }
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .formeCard()
            }
        }
    }

    private var budgetLine: String {
        let money = Format.money(bundle.budget, bundle.currency)
        if language.hasPrefix("zh-Hans") {
            if bundle.overBudget {
                let over = Format.money(bundle.total - bundle.budget, bundle.currency)
                return "超出 \(money) 预算 \(over)。"
            }
            return "在 \(money) 预算以内。"
        }
        if language.hasPrefix("zh") {
            if bundle.overBudget {
                let over = Format.money(bundle.total - bundle.budget, bundle.currency)
                return "超出 \(money) 預算 \(over)。"
            }
            return "在 \(money) 預算以內。"
        }
        if language.hasPrefix("ja") {
            if bundle.overBudget {
                let over = Format.money(bundle.total - bundle.budget, bundle.currency)
                return "\(money) の予算を \(over) 超えています。"
            }
            return "\(money) の予算内です。"
        }
        if bundle.overBudget {
            let over = Format.money(bundle.total - bundle.budget, bundle.currency)
            return "\(over) over the \(money) budget."
        }
        return "Within the \(money) budget."
    }
}

struct PieceCard: View {
    var offer: Offer
    var slotTitle: String
    var allowsSwap: Bool
    var language: String = "en"
    var swap: () -> Void
    var buy: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            productImage
            VStack(alignment: .leading, spacing: 6) {
                Text(slotTitle)
                    .font(FormeFont.sans(12, weight: .semibold))
                    .foregroundStyle(FormeColor.muted)
                    .textCase(.uppercase)
                    .tracking(0.5)
                Text(offer.title)
                    .font(FormeFont.display(22))
                    .fixedSize(horizontal: false, vertical: true)
                Text(meta)
                    .font(FormeFont.sans(14))
                    .foregroundStyle(FormeColor.muted)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(Format.money(offer.price, offer.currency))
                        .font(FormeFont.sans(17, weight: .semibold))
                    if let compare = offer.compareAt, offer.discountPercent > 0 {
                        Text(Format.money(compare, offer.currency))
                            .font(FormeFont.sans(14))
                            .foregroundStyle(FormeColor.muted)
                            .strikethrough()
                        Text("\(offer.discountPercent)%")
                            .font(FormeFont.sans(13, weight: .semibold))
                            .foregroundStyle(FormeColor.sale)
                    }
                }
                Text(offer.brand + (offer.lowStock ? " · \(L10n.text("Only a few left", language))" : " · \(L10n.text("In stock", language))"))
                    .font(FormeFont.sans(13))
                    .foregroundStyle(offer.lowStock ? FormeColor.accent : FormeColor.muted)
                HStack(spacing: 8) {
                    Button(action: buy) {
                        Text(L10n.text("Buy", language))
                            .font(FormeFont.sans(15, weight: .semibold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(FormeColor.ink)
                            .foregroundStyle(FormeColor.paper)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Buy \(offer.title), size \(offer.sizeLabel), \(Format.money(offer.price, offer.currency))")
                    if allowsSwap {
                        Button(L10n.text("Swap", language), action: swap)
                            .font(FormeFont.sans(15, weight: .semibold))
                            .buttonStyle(.plain)
                            .foregroundStyle(FormeColor.accent)
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding(14)
        .formeCard()
    }

    private var meta: String {
        let color = offer.colorName.trimmingCharacters(in: .whitespaces)
        if color.isEmpty { return "Size \(offer.sizeLabel)" }
        return "\(color.capitalized) · \(offer.sizeLabel)"
    }

    @ViewBuilder
    private var productImage: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        Group {
            if let url = offer.imageURL {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    default:
                        FormeColor.chip
                    }
                }
            } else {
                FormeColor.chip
            }
        }
        .frame(width: 92, height: 122)
        .clipShape(shape)
        .accessibilityLabel(offer.title)
    }
}

struct SwapSheet: View {
    var pick: SlotPick
    var currency: String
    var choose: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Other \(pick.slot.title.lowercased()) pieces in your size.")
                        .font(FormeFont.sans(15))
                        .foregroundStyle(FormeColor.muted)
                    ForEach(pick.alternates) { offer in
                        Button {
                            choose(offer.id)
                            dismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(offer.title).font(FormeFont.sans(16, weight: .semibold))
                                    Text("\(offer.colorName.capitalized) · \(offer.sizeLabel) · \(offer.brand)")
                                        .font(FormeFont.sans(13))
                                        .foregroundStyle(FormeColor.muted)
                                }
                                Spacer()
                                Text(Format.money(offer.price, currency))
                                    .font(FormeFont.sans(16, weight: .semibold))
                            }
                            .padding(14)
                            .formeCard()
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .background(FormeColor.paper)
            .navigationTitle("Swap")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }
}

func shareText(for bundle: OutfitBundle) -> String {
    var lines = [bundle.summary, Format.money(bundle.total, bundle.currency), bundle.sourceLine]
    for piece in bundle.pieces {
        let offer = piece.chosen
        lines.append("\(piece.slot.title): \(offer.title), \(offer.sizeLabel), \(Format.money(offer.price, offer.currency))")
        lines.append(offer.productURL.absoluteString)
    }
    return lines.joined(separator: "\n")
}

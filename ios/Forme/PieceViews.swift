import SwiftUI
import FormeCore

struct LookBody: View {
    var bundle: OutfitBundle
    var allowsSwap: Bool
    var savedCopy: Bool
    var onSwap: (GarmentSlot) -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(bundle.summary)
                    .font(FormeFont.sans(15))
                    .foregroundStyle(FormeColor.muted)
                Text(Format.money(bundle.total, bundle.currency))
                    .font(FormeFont.display(42))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                if bundle.savings > 0.5 {
                    Text("\(Format.money(bundle.savings, bundle.currency)) off the full price.")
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
                PieceCard(offer: pick.chosen, slotTitle: pick.slot.title, allowsSwap: allowsSwap && !pick.alternates.isEmpty) {
                    onSwap(pick.slot)
                } buy: {
                    openURL(pick.chosen.productURL)
                }
            }

            if !bundle.fitNotes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    SectionLabel(text: "Why this fit")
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
                    SectionLabel(text: "Cheaper somewhere else?")
                    Text("These open a search for the same kind of clothes. A price is counted above only when your size is in stock.")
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
        if bundle.overBudget {
            let over = Format.money(bundle.total - bundle.budget, bundle.currency)
            return "\(over) over the \(Format.money(bundle.budget, bundle.currency)) budget."
        }
        return "Within the \(Format.money(bundle.budget, bundle.currency)) budget."
    }
}

struct PieceCard: View {
    var offer: Offer
    var slotTitle: String
    var allowsSwap: Bool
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
                Text(offer.brand + (offer.lowStock ? " · Only a few left" : " · In stock"))
                    .font(FormeFont.sans(13))
                    .foregroundStyle(offer.lowStock ? FormeColor.accent : FormeColor.muted)
                HStack(spacing: 8) {
                    Button(action: buy) {
                        Text("Buy")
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
                        Button("Swap", action: swap)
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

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
        VStack(alignment: .leading, spacing: 14) {
            Text(L10n.text("How this set looks", language))
                .font(FormeFont.sans(13, weight: .semibold))
                .foregroundStyle(FormeColor.muted)
                .textCase(.uppercase)
                .tracking(0.6)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .bottom, spacing: 16) {
                    ForEach(worn) { pick in
                        piece(pick)
                    }
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 2)
            }
            PaletteStrip(pieces: worn, language: language)
        }
        .padding(16)
        .formeCard()
    }

    private func piece(_ pick: SlotPick) -> some View {
        VStack(spacing: 8) {
            let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
            productPhoto(url: pick.chosen.imageURL, title: pick.chosen.title)
                .frame(width: width(pick.slot), height: height(pick.slot))
                .clipShape(shape)
                .shadow(color: FormeColor.ink.opacity(0.12), radius: 12, y: 8)
            Text(L10n.text(pick.slot.title, language))
                .font(FormeFont.sans(12, weight: .semibold))
                .foregroundStyle(FormeColor.muted)
        }
    }

    private func width(_ slot: GarmentSlot) -> CGFloat {
        switch slot {
        case .dress: 148
        case .top, .outerwear, .bottom: 128
        case .shoes: 112
        case .accessory: 88
        }
    }

    private func height(_ slot: GarmentSlot) -> CGFloat {
        switch slot {
        case .dress: 196
        case .outerwear, .top, .bottom: 160
        case .shoes, .accessory: 96
        }
    }
}

struct PaletteStrip: View {
    var pieces: [SlotPick]
    var language: String

    private var swatches: [(String, Color)] {
        var seen = Set<String>()
        var result: [(String, Color)] = []
        for pick in pieces {
            guard let family = pick.chosen.colorFamily else { continue }
            if seen.insert(family.rawValue).inserted {
                result.append((family.title, FormeSwatch.color(family)))
            }
        }
        return result
    }

    var body: some View {
        if !swatches.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.text("Colors in this set", language))
                    .font(FormeFont.sans(12, weight: .semibold))
                    .foregroundStyle(FormeColor.muted)
                FlowLayout(spacing: 10) {
                    ForEach(swatches, id: \.0) { name, color in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(color)
                                .frame(width: 14, height: 14)
                                .overlay(Circle().stroke(FormeColor.line, lineWidth: 1))
                            Text(L10n.text(name, language))
                                .font(FormeFont.sans(13))
                                .foregroundStyle(FormeColor.ink)
                        }
                    }
                }
            }
        }
    }
}

enum FormeSwatch {
    static func color(_ family: ColorFamily) -> Color {
        switch family {
        case .black: Color(red: 0.12, green: 0.11, blue: 0.10)
        case .white: Color(red: 0.96, green: 0.95, blue: 0.93)
        case .gray: Color(red: 0.55, green: 0.53, blue: 0.50)
        case .navy: Color(red: 0.12, green: 0.18, blue: 0.32)
        case .beige: Color(red: 0.82, green: 0.74, blue: 0.62)
        case .brown: Color(red: 0.45, green: 0.30, blue: 0.20)
        case .blue: Color(red: 0.25, green: 0.42, blue: 0.68)
        case .green: Color(red: 0.28, green: 0.46, blue: 0.34)
        case .red: Color(red: 0.62, green: 0.18, blue: 0.18)
        case .pink: Color(red: 0.84, green: 0.55, blue: 0.60)
        case .yellow: Color(red: 0.86, green: 0.72, blue: 0.28)
        case .purple: Color(red: 0.42, green: 0.32, blue: 0.55)
        case .orange: Color(red: 0.80, green: 0.45, blue: 0.22)
        }
    }
}

@ViewBuilder
func productPhoto(url: URL?, title: String) -> some View {
    if let url = url.flatMap(WebLink.page) {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            default:
                FormeColor.chip
            }
        }
        .accessibilityLabel(title)
    } else {
        FormeColor.chip
            .accessibilityLabel(title)
    }
}

struct LookBody: View {
    var bundle: OutfitBundle
    var allowsSwap: Bool
    var savedCopy: Bool
    var language: String = "en"
    var onSwap: (GarmentSlot) -> Void

    @Environment(\.openURL) private var openURL

    private var shownPieces: [SlotPick] {
        var seen = Set<GarmentSlot>()
        return bundle.pieces.filter { seen.insert($0.slot).inserted }
    }

    private var shownLinks: [WebCompare] {
        var seen = Set<String>()
        return bundle.compareLinks.filter { seen.insert($0.id).inserted }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                LookBoard(pieces: shownPieces, language: language)
                Text(bundle.summary)
                    .font(FormeFont.sans(15))
                    .foregroundStyle(FormeColor.muted)
                Text(Format.money(bundle.total, bundle.currency))
                    .font(FormeFont.display(42))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .contentTransition(.numericText())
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
                    Text(savedPriceLine)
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

            ForEach(shownPieces) { pick in
                PieceCard(offer: pick.chosen, slotTitle: L10n.text(pick.slot.title, language), allowsSwap: allowsSwap && !pick.alternates.isEmpty, language: language) {
                    onSwap(pick.slot)
                } buy: {
                    if let page = WebLink.page(pick.chosen.productURL) { openURL(page) }
                }
            }

            if !bundle.fitNotes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    SectionLabel(text: L10n.text("Why this fit", language))
                    ForEach(Array(bundle.fitNotes.enumerated()), id: \.offset) { _, note in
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
                    ForEach(shownLinks) { link in
                        Button {
                            if let page = WebLink.page(link.url) { openURL(page) }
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

    private var savedPriceLine: String {
        let date = L10n.shortDate(bundle.createdAt, language)
        if language.hasPrefix("zh-Hans") { return "价格取自 \(date)。" }
        if language.hasPrefix("zh") { return "價錢取自 \(date)。" }
        if language.hasPrefix("ja") { return "\(date) 時点の値段です。" }
        return "Prices from \(date)."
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
                Text(offer.brand)
                    .font(FormeFont.sans(13))
                    .foregroundStyle(FormeColor.muted)
                Text(offer.lowStock ? L10n.text("Only a few left", language) : L10n.text("In stock", language))
                    .font(FormeFont.sans(12, weight: .semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(offer.lowStock ? FormeColor.accent.opacity(0.12) : FormeColor.chip)
                    .foregroundStyle(offer.lowStock ? FormeColor.accent : FormeColor.muted)
                    .clipShape(Capsule())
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
        let size = "\(L10n.text("Size", language)) \(offer.sizeLabel)"
        if color.isEmpty { return size }
        return "\(color.capitalized) · \(size)"
    }

    @ViewBuilder
    private var productImage: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        productPhoto(url: offer.imageURL, title: offer.title)
        .frame(width: 92, height: 122)
        .clipShape(shape)
    }
}

struct SwapSheet: View {
    var pick: SlotPick
    var currency: String
    var language: String
    var choose: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    private var choices: [Offer] {
        var seen = Set<String>()
        return pick.alternates.filter { seen.insert($0.id).inserted }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L10n.text("Other pieces in your size.", language))
                        .font(FormeFont.sans(15))
                        .foregroundStyle(FormeColor.muted)
                    ForEach(choices) { offer in
                        Button {
                            choose(offer.id)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                productPhoto(url: offer.imageURL, title: offer.title)
                                    .frame(width: 64, height: 80)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(offer.title)
                                        .font(FormeFont.sans(16, weight: .semibold))
                                        .multilineTextAlignment(.leading)
                                    Text("\(offer.colorName.capitalized) · \(offer.sizeLabel) · \(offer.brand)")
                                        .font(FormeFont.sans(13))
                                        .foregroundStyle(FormeColor.muted)
                                }
                                Spacer(minLength: 8)
                                Text(Format.money(offer.price, currency))
                                    .font(FormeFont.sans(16, weight: .semibold))
                            }
                            .padding(12)
                            .formeCard()
                        }
                        .buttonStyle(FormePress())
                    }
                }
                .padding(20)
            }
            .background(FormeColor.paper)
            .navigationTitle(L10n.text("Swap", language))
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
        if let page = WebLink.page(offer.productURL) {
            lines.append(page.absoluteString)
        }
    }
    return lines.joined(separator: "\n")
}

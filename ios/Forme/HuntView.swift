import SwiftUI
import FormeCore

struct HuntView: View {
    var model: AppModel
    @State private var query = ""
    @State private var slot: GarmentSlot = .top
    @State private var results: [Offer] = []
    @State private var notice: String?
    @State private var didSearch = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(L10n.text("Hunt", model.languageCode))
                        .font(FormeFont.display(36))
                    Text(L10n.text("One piece, in your size, in stock. Sorted by the same choice as Today.", model.languageCode))
                        .font(FormeFont.sans(15))
                        .foregroundStyle(FormeColor.muted)
                    TextField(L10n.text("Oxford shirt, wide pants, linen", model.languageCode), text: $query)
                        .font(FormeFont.sans(17))
                        .padding(14)
                        .background(FormeColor.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FormeColor.line, lineWidth: 1))
                        .submitLabel(.search)
                        .onSubmit { Task { await search() } }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(GarmentSlot.allCases) { item in
                                FormeChip(title: L10n.text(item.title, model.languageCode), selected: item == slot) { slot = item }
                            }
                        }
                    }
                    PrimaryButton(title: model.isHunting ? L10n.text("Searching", model.languageCode) : L10n.text("Search", model.languageCode), busy: model.isHunting) {
                        Task { await search() }
                    }
                    if let notice, !notice.isEmpty {
                        Text(notice)
                            .font(FormeFont.sans(15))
                            .foregroundStyle(FormeColor.ink)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .formeCard()
                    }
                    if didSearch && results.isEmpty && !model.isHunting {
                        Text(L10n.text("Nothing in your size came back in stock for that search.", model.languageCode))
                            .font(FormeFont.sans(15))
                            .foregroundStyle(FormeColor.muted)
                    }
                    ForEach(results) { offer in
                        PieceCard(offer: offer, slotTitle: L10n.text(offer.slot.title, model.languageCode), allowsSwap: false, language: model.languageCode, swap: {}, buy: {
                            openURL(offer.productURL)
                        })
                    }
                }
                .padding(22)
            }
            .background(FormeColor.paper)
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private func search() async {
        guard let found = await model.hunt(query: query, slot: slot) else { return }
        results = found.offers
        notice = found.notice
        didSearch = true
    }
}

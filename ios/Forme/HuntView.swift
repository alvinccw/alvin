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
                        .font(FormeFont.display(40))
                    Text(L10n.text("One piece, in your size, in stock. Sorted by the same choice as Today.", model.languageCode))
                        .font(FormeFont.sans(16))
                        .foregroundStyle(FormeColor.muted)
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(FormeColor.muted)
                        TextField(L10n.text("Oxford shirt, wide pants, linen", model.languageCode), text: $query)
                            .font(FormeFont.sans(17))
                            .submitLabel(.search)
                            .onSubmit { Task { await search() } }
                        if !query.isEmpty {
                            Button {
                                query = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(FormeColor.muted)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L10n.text("Clear", model.languageCode))
                        }
                    }
                    .padding(14)
                    .background(FormeColor.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FormeColor.line, lineWidth: 1))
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
                            .font(FormeFont.sans(16))
                            .foregroundStyle(FormeColor.muted)
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .formeCard()
                    }
                    ForEach(results) { offer in
                        PieceCard(offer: offer, slotTitle: L10n.text(offer.slot.title, model.languageCode), allowsSwap: false, language: model.languageCode, swap: {}, buy: {
                            if let page = WebLink.page(offer.productURL) { openURL(page) }
                        })
                    }
                }
                .padding(22)
            }
            .background(FormeColor.paper)
            .scrollDismissesKeyboard(.interactively)
            .formeKeyboardDone(model.languageCode)
        }
    }

    private func search() async {
        guard let found = await model.hunt(query: query, slot: slot) else { return }
        var seen = Set<String>()
        results = found.offers.filter { seen.insert($0.id).inserted }
        notice = found.notice
        didSearch = true
    }
}

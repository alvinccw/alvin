import SwiftUI
import FormeCore

struct HuntView: View {
    var model: AppModel
    @State private var query = ""
    @State private var slot: GarmentSlot = .top
    @State private var results: [Offer] = []
    @State private var didSearch = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Hunt")
                        .font(FormeFont.display(36))
                    Text("One piece, in your size, in stock. Sorted by the same choice as Today.")
                        .font(FormeFont.sans(15))
                        .foregroundStyle(FormeColor.muted)
                    TextField("Oxford shirt, wide pants, linen", text: $query)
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
                                FormeChip(title: item.title, selected: item == slot) { slot = item }
                            }
                        }
                    }
                    PrimaryButton(title: model.isWorking ? "Searching" : "Search", busy: model.isWorking) {
                        Task { await search() }
                    }
                    if didSearch && results.isEmpty && !model.isWorking {
                        Text("Nothing in your size came back in stock for that search.")
                            .font(FormeFont.sans(15))
                            .foregroundStyle(FormeColor.muted)
                    }
                    ForEach(results) { offer in
                        PieceCard(offer: offer, slotTitle: offer.slot.title, allowsSwap: false, swap: {}, buy: {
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
        results = found
        didSearch = true
    }
}

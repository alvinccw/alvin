import SwiftUI
import FormeCore

struct SavedView: View {
    var model: AppModel
    @State private var open: OutfitBundle?

    var body: some View {
        NavigationStack {
            Group {
                if model.saved.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(L10n.text("Saved", model.languageCode))
                            .font(FormeFont.display(40))
                        Text(L10n.text("Outfits you keep show up here, with the price they had when you saved them.", model.languageCode))
                            .font(FormeFont.sans(16))
                            .foregroundStyle(FormeColor.muted)
                        Spacer()
                    }
                    .padding(22)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(L10n.text("Saved", model.languageCode))
                                .font(FormeFont.display(40))
                                .padding(.bottom, 6)
                            ForEach(model.saved) { bundle in
                                Button {
                                    open = bundle
                                } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(L10n.text(bundle.occasion.title, model.languageCode))
                                            .font(FormeFont.sans(13, weight: .semibold))
                                            .foregroundStyle(FormeColor.muted)
                                        Text(bundle.summary)
                                            .font(FormeFont.display(22))
                                            .multilineTextAlignment(.leading)
                                        Text("\(Format.money(bundle.total, bundle.currency)) · \(bundle.pieces.count) \(L10n.text("pieces", model.languageCode)) · \(bundle.createdAt.formatted(date: .abbreviated, time: .omitted))")
                                            .font(FormeFont.sans(14))
                                            .foregroundStyle(FormeColor.muted)
                                    }
                                    .padding(16)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .formeCard()
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button(L10n.text("Delete", model.languageCode), role: .destructive) { model.deleteSaved(bundle.id) }
                                }
                            }
                        }
                        .padding(22)
                    }
                }
            }
            .background(FormeColor.paper)
            .navigationDestination(item: $open) { bundle in
                ScrollView {
                    LookBody(bundle: bundle, allowsSwap: false, savedCopy: true, language: model.languageCode, onSwap: { _ in })
                        .padding(22)
                }
                .background(FormeColor.paper)
                .navigationTitle(L10n.text(bundle.occasion.title, model.languageCode))
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }
}

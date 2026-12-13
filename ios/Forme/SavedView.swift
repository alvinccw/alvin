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
                        Text(L10n.text("Save an outfit and it stays here.", model.languageCode))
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
                                        Text(bundle.pieces.map(\.chosen.title).joined(separator: " · "))
                                            .font(FormeFont.sans(17, weight: .semibold))
                                            .multilineTextAlignment(.leading)
                                            .lineLimit(2)
                                        Text(Format.money(bundle.total, bundle.currency))
                                            .font(FormeFont.sans(15))
                                            .foregroundStyle(FormeColor.muted)
                                    }
                                    .padding(16)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .formeCard()
                                }
                                .buttonStyle(.plain)
                                .swipeActions {
                                    Button(L10n.text("Delete", model.languageCode), role: .destructive) {
                                        model.deleteSaved(bundle.id)
                                    }
                                }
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
                    VStack(alignment: .leading, spacing: 18) {
                        LookBody(bundle: bundle, allowsSwap: false, savedCopy: true, language: model.languageCode, onSwap: { _ in })
                        Button(L10n.text("Delete", model.languageCode), role: .destructive) {
                            model.deleteSaved(bundle.id)
                            open = nil
                        }
                        .font(FormeFont.sans(15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                    }
                    .padding(22)
                }
                .background(FormeColor.paper)
                .navigationTitle(L10n.text(bundle.occasion.title, model.languageCode))
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }
}

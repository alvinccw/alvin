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
                    List {
                        Text(L10n.text("Saved", model.languageCode))
                            .font(FormeFont.display(40))
                            .padding(.bottom, 6)
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 22, leading: 22, bottom: 8, trailing: 22))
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
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 6, leading: 22, bottom: 6, trailing: 22))
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(L10n.text("Delete", model.languageCode), role: .destructive) {
                                    if open?.id == bundle.id { open = nil }
                                    model.deleteSaved(bundle.id)
                                }
                            }
                            .contextMenu {
                                Button(L10n.text("Delete", model.languageCode), role: .destructive) { model.deleteSaved(bundle.id) }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(FormeColor.paper)
            .navigationDestination(item: $open) { bundle in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        LookBody(bundle: bundle, allowsSwap: false, language: model.languageCode, onSwap: { _ in })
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
                .task(id: bundle.id) {
                    let id = bundle.id
                    guard let newer = await model.recheck(bundle) else { return }
                    guard !Task.isCancelled, model.saved.contains(where: { $0.id == id }) else { return }
                    open = newer
                }
            }
        }
    }
}

import SwiftUI
import FormeCore

struct TodayView: View {
    var model: AppModel
    @State private var swapping: GarmentSlot?
    @State private var savePulse = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    occasionRow
                    if model.isWorking, model.bundle == nil {
                        searching
                    } else if model.isWorking {
                        working
                    }
                    if model.sets.count > 1 {
                        lookChoices
                    }
                    if let bundle = model.bundle, !bundle.pieces.isEmpty {
                        LookBody(bundle: bundle, allowsSwap: true, savedCopy: false, language: model.languageCode, actions: { outfitActions }) { slot in
                            swapping = slot
                        }
                        .id(bundle.id)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    } else if let bundle = model.bundle, !model.isWorking {
                        Text(bundle.notice.flatMap { $0.isEmpty ? nil : $0 } ?? L10n.text("Nothing in your size was in stock.", model.languageCode))
                            .font(FormeFont.sans(16))
                            .foregroundStyle(FormeColor.muted)
                        Button(action: model.refresh) {
                            Text(L10n.text("Another", model.languageCode))
                                .font(FormeFont.sans(15, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(FormeColor.card)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FormeColor.line, lineWidth: 1))
                        }
                        .buttonStyle(FormePress())
                    } else if !model.isWorking {
                        Text(L10n.text("One outfit. Your size. In stock.", model.languageCode))
                            .font(FormeFont.sans(16))
                            .foregroundStyle(FormeColor.muted)
                        PrimaryButton(title: L10n.text("Find my outfit", model.languageCode)) {
                            Task { await model.dress(excluding: []) }
                        }
                    }
                }
                .padding(22)
            .animation(.spring(duration: 0.45, bounce: 0.12), value: model.bundle?.id)
            }
            .background(FormeColor.paper)
            .sensoryFeedback(.selection, trigger: model.setIndex)
            .refreshable { await model.reloadStock() }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $swapping) { slot in
                if let pick = model.bundle?.pieces.first(where: { $0.slot == slot }) {
                    let worn = Set(model.bundle?.pieces.filter { $0.slot != slot }.map(\.chosen.productID) ?? [])
                    SwapSheet(pick: pick, currency: model.bundle?.currency ?? "USD", language: model.languageCode, blocked: worn) { id in
                        model.swap(slot: slot, offerID: id)
                    }
                }
            }
        }
    }

    private var saved: Bool {
        guard let id = model.bundle?.id else { return false }
        return model.saved.contains { $0.id == id }
    }

    private var outfitActions: some View {
        HStack(spacing: 12) {
            Button(action: model.refresh) {
                Text(L10n.text("Another", model.languageCode))
                    .font(FormeFont.sans(15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(FormeColor.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FormeColor.line, lineWidth: 1))
            }
            .buttonStyle(FormePress())
            .disabled(model.isWorking)
            Button {
                model.saveCurrent()
                savePulse += 1
            } label: {
                Text(saved ? L10n.text("Saved", model.languageCode) : L10n.text("Save", model.languageCode))
                    .font(FormeFont.sans(15, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(FormeColor.ink)
                    .foregroundStyle(FormeColor.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(FormePress())
            .disabled(saved)
            .opacity(saved ? 0.55 : 1)
            .sensoryFeedback(.success, trigger: savePulse)
        }
        .padding(.top, 8)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(greeting)
                .font(FormeFont.display(40))
            Text(model.sizeLine)
                .font(FormeFont.sans(15))
                .foregroundStyle(FormeColor.muted)
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let hello: String
        switch hour {
        case 5..<12: hello = L10n.text("Good morning", model.languageCode)
        case 12..<17: hello = L10n.text("Good afternoon", model.languageCode)
        default: hello = L10n.text("Good evening", model.languageCode)
        }
        let name = model.profile?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? hello : "\(hello), \(name)"
    }

    private var lookChoices: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(model.sets.enumerated()), id: \.offset) { index, outfit in
                    FormeChip(
                        title: "\(L10n.text("Look", model.languageCode)) \(index + 1)",
                        detail: leadName(outfit),
                        selected: index == model.setIndex
                    ) {
                        model.selectSet(index)
                    }
                    .disabled(model.isWorking)
                }
            }
        }
    }

    private func leadName(_ outfit: OutfitBundle) -> String {
        let piece = outfit.pieces.first { $0.slot == .dress || $0.slot == .top } ?? outfit.pieces.first
        let title = piece?.chosen.title.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard title.count > 22 else { return title }
        return String(title.prefix(21)) + "…"
    }

    private var occasionRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach([Occasion.everyday, .work, .weekend, .date]) { item in
                    FormeChip(title: L10n.text(item.title, model.languageCode), selected: item == model.occasion) {
                        model.select(occasion: item)
                    }
                    .disabled(model.isWorking)
                }
            }
        }
    }

    private var searching: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 12) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(FormeColor.chip)
                    .frame(height: 210)
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(FormeColor.chip)
                    .frame(width: 160, height: 36)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(FormeColor.chip)
                    .frame(height: 96)
            }
            .redacted(reason: .placeholder)
            Text(model.statusLine.isEmpty ? L10n.text("Checking stock.", model.languageCode) : model.statusLine)
                .font(FormeFont.sans(15))
                .foregroundStyle(FormeColor.muted)
        }
        .allowsHitTesting(false)
    }

    private var working: some View {
        HStack(spacing: 12) {
            ProgressView()
            Text(model.statusLine.isEmpty ? L10n.text("Checking stock.", model.languageCode) : model.statusLine)
                .font(FormeFont.sans(15))
                .foregroundStyle(FormeColor.muted)
        }
        .padding(.vertical, 8)
    }
}

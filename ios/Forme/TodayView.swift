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
                    if let profile = model.profile {
                        occasionRow(profile)
                    }
                    objectiveRow
                    if model.isWorking, model.bundle == nil {
                        searching
                    } else if model.isWorking {
                        working
                    }
                    if let bundle = model.bundle {
                        if model.sets.count > 1 {
                            setRow
                        }
                        LookBody(bundle: bundle, allowsSwap: true, savedCopy: false, language: model.languageCode) { slot in
                            swapping = slot
                        }
                        .id(bundle.id)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                        HStack(spacing: 12) {
                            Button(action: model.refresh) {
                                Text(L10n.text("Another combination", model.languageCode))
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
                            .sensoryFeedback(.success, trigger: savePulse)
                        }
                    } else if !model.isWorking {
                        Text(L10n.text("Pick what today is for. Forme will find a full outfit in your size, in stock, at the best price it can check.", model.languageCode))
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
            .refreshable { await model.anotherLook() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let bundle = model.bundle {
                    ToolbarItem(placement: .topBarTrailing) {
                        ShareLink(item: shareText(for: bundle)) {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                }
            }
            .sheet(item: $swapping) { slot in
                if let pick = model.bundle?.pieces.first(where: { $0.slot == slot }) {
                    SwapSheet(pick: pick, currency: model.bundle?.currency ?? "USD", language: model.languageCode) { id in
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

    private func occasionRow(_ profile: ShopperProfile) -> some View {
        let preferred = profile.occasions
        let rest = Occasion.allCases.filter { !preferred.contains($0) }
        let ordered = preferred + rest
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ordered) { item in
                    FormeChip(title: L10n.text(item.title, model.languageCode), selected: item == model.occasion) {
                        model.select(occasion: item)
                    }
                    .disabled(model.isWorking)
                }
            }
        }
    }

    private var objectiveRow: some View {
        HStack(spacing: 8) {
            ForEach(HuntObjective.allCases) { item in
                FormeChip(title: L10n.text(item.title, model.languageCode), selected: item == model.objective) {
                    model.select(objective: item)
                }
                .disabled(model.isWorking)
            }
        }
    }

    private var setRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(model.sets.indices, id: \.self) { index in
                    let money = Format.money(model.sets[index].total, model.sets[index].currency)
                    let low = model.sets.map(\.total).min()
                    let pricedApart = model.sets.contains { $0.total > (low ?? 0) + 0.5 }
                    FormeChip(
                        title: "\(L10n.text("Set", model.languageCode)) \(index + 1) · \(money)",
                        detail: pricedApart && model.sets[index].total == low ? L10n.text("Lowest", model.languageCode) : nil,
                        selected: index == model.setIndex
                    ) {
                        model.selectSet(index)
                    }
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

import SwiftUI
import FormeCore

struct TodayView: View {
    var model: AppModel
    @State private var swapping: GarmentSlot?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    if let profile = model.profile {
                        occasionRow(profile)
                    }
                    objectiveRow
                    if model.isWorking {
                        working
                    }
                    if let bundle = model.bundle {
                        LookBody(bundle: bundle, allowsSwap: true, savedCopy: false) { slot in
                            swapping = slot
                        }
                        HStack(spacing: 12) {
                            Button(action: model.refresh) {
                                Text("Another combination")
                                    .font(FormeFont.sans(15, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 48)
                                    .background(FormeColor.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(FormeColor.line, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .disabled(model.isWorking)
                            Button(action: model.saveCurrent) {
                                Text(saved ? "Saved" : "Save")
                                    .font(FormeFont.sans(15, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 48)
                                    .background(FormeColor.ink)
                                    .foregroundStyle(FormeColor.paper)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    } else if !model.isWorking {
                        Text("Pick what today is for. Forme will find a full outfit in your size, in stock, at the best price it can check.")
                            .font(FormeFont.sans(16))
                            .foregroundStyle(FormeColor.muted)
                        PrimaryButton(title: "Find my outfit") {
                            Task { await model.dress(excluding: []) }
                        }
                    }
                }
                .padding(22)
            }
            .background(FormeColor.paper)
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
                    SwapSheet(pick: pick, currency: model.bundle?.currency ?? "USD") { id in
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
                .font(FormeFont.display(36))
            Text(model.sizeLine)
                .font(FormeFont.sans(15))
                .foregroundStyle(FormeColor.muted)
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let hello: String
        switch hour {
        case 5..<12: hello = "Good morning"
        case 12..<17: hello = "Good afternoon"
        default: hello = "Good evening"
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
                    FormeChip(title: item.title, selected: item == model.occasion) {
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
                FormeChip(title: item.title, selected: item == model.objective) {
                    model.select(objective: item)
                }
                .disabled(model.isWorking)
            }
        }
    }

    private var working: some View {
        HStack(spacing: 12) {
            ProgressView()
            Text(model.statusLine.isEmpty ? "Checking stock." : model.statusLine)
                .font(FormeFont.sans(15))
                .foregroundStyle(FormeColor.muted)
        }
        .padding(.vertical, 8)
    }
}

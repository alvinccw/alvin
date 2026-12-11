import Foundation
import Observation
import FormeCore

@MainActor
@Observable
final class AppModel {
    var profile: ShopperProfile?
    var bundle: OutfitBundle?
    var saved: [OutfitBundle]
    var occasion: Occasion
    var objective: HuntObjective
    var isWorking: Bool
    var isHunting: Bool
    var statusLine: String
    private var seed = 0
    private var dressGeneration = 0
    private var huntGeneration = 0
    private let service = HuntService()

    init(previewProfile: ShopperProfile? = nil) {
        if let previewProfile {
            profile = previewProfile
            saved = []
            occasion = previewProfile.occasions.first ?? .everyday
        } else {
            let stored = FormeStore.loadProfile()
            profile = stored
            saved = FormeStore.loadLooks()
            occasion = stored?.occasions.first ?? .everyday
        }
        objective = .bestMatch
        isWorking = false
        isHunting = false
        statusLine = ""
    }

    func finishOnboarding(_ profile: ShopperProfile) {
        self.profile = profile
        FormeStore.save(profile: profile)
        occasion = profile.occasions.first ?? .everyday
        seed = 0
        Task { await dress(excluding: []) }
    }

    func updateProfile(_ profile: ShopperProfile) {
        self.profile = profile
        FormeStore.save(profile: profile)
    }

    func select(occasion: Occasion) {
        self.occasion = occasion
        Task { await dress(excluding: []) }
    }

    func select(objective: HuntObjective) {
        self.objective = objective
        Task { await dress(excluding: []) }
    }

    func refresh() {
        Task { await anotherLook() }
    }

    func anotherLook() async {
        seed += 1
        let excluding = Set(bundle?.pieces.map(\.chosen.productID) ?? [])
        await dress(excluding: excluding)
    }

    func dress(excluding: Set<String>) async {
        guard let profile else { return }
        dressGeneration += 1
        let token = dressGeneration
        isWorking = true
        statusLine = "Checking what's in stock in your size."
        let occasion = self.occasion
        let objective = self.objective
        let seed = self.seed
        let result = await service.dress(
            profile: profile,
            occasion: occasion,
            objective: objective,
            seed: seed,
            excluding: excluding
        )
        guard token == dressGeneration else { return }
        // A cancelled search must not replace the outfit with an empty result.
        guard !Task.isCancelled else {
            isWorking = false
            statusLine = ""
            return
        }
        bundle = result
        isWorking = false
        statusLine = ""
    }

    func swap(slot: GarmentSlot, offerID: String) {
        bundle = bundle?.replacing(offerID: offerID, in: slot)
    }

    func saveCurrent() {
        guard let bundle else { return }
        if let index = saved.firstIndex(where: { $0.id == bundle.id }) {
            saved[index] = bundle
        } else {
            saved.insert(bundle, at: 0)
        }
        if saved.count > 30 { saved = Array(saved.prefix(30)) }
        FormeStore.save(looks: saved)
    }

    func deleteSaved(_ id: UUID) {
        saved.removeAll { $0.id == id }
        FormeStore.save(looks: saved)
    }

    func hunt(query: String, slot: GarmentSlot) async -> HuntResult? {
        guard let profile else { return HuntResult(offers: [], notice: nil) }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return HuntResult(offers: [], notice: nil) }
        huntGeneration += 1
        let token = huntGeneration
        isHunting = true
        let objective = self.objective
        let result = await service.hunt(query: trimmed, slot: slot, profile: profile, objective: objective)
        guard token == huntGeneration else { return nil }
        isHunting = false
        return result
    }

    func reset() {
        profile = nil
        bundle = nil
        saved = []
        FormeStore.clear()
    }

    var sizeLine: String {
        guard let profile else { return "" }
        return FitEngine.make(profile).summary
    }
}

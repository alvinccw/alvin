import Foundation
import Observation
import FormeCore

@MainActor
@Observable
final class AppModel {
    var profile: ShopperProfile?
    var bundle: OutfitBundle?
    var sets: [OutfitBundle]
    var setIndex: Int
    var languageCode: String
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
            languageCode = previewProfile.languageCode ?? LanguageChoice.preferred()
        } else {
            let stored = FormeStore.loadProfile()
            profile = stored
            saved = FormeStore.loadLooks()
            occasion = stored?.occasions.first ?? .everyday
            languageCode = stored?.languageCode ?? LanguageChoice.preferred()
        }
        sets = []
        setIndex = 0
        objective = .bestMatch
        isWorking = false
        isHunting = false
        statusLine = ""
    }

    func finishOnboarding(_ profile: ShopperProfile) {
        var profile = profile
        if profile.languageCode == nil { profile.languageCode = languageCode }
        languageCode = profile.languageCode ?? languageCode
        self.profile = profile
        FormeStore.save(profile: profile)
        occasion = profile.occasions.first ?? .everyday
        seed = 0
        Task { await dress(excluding: []) }
    }

    func setLanguage(_ code: String) {
        languageCode = code
        guard var profile else { return }
        profile.languageCode = code
        self.profile = profile
        FormeStore.save(profile: profile)
        Task { await dress(excluding: []) }
    }

    func selectSet(_ index: Int) {
        guard sets.indices.contains(index) else { return }
        setIndex = index
        bundle = sets[index]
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
        let shown = sets.isEmpty ? (bundle.map { [$0] } ?? []) : sets
        let open = sets.indices.contains(setIndex) ? sets[setIndex] : bundle
        let excluding = Set(shown.flatMap { $0.pieces.map(\.chosen.productID) })
        let avoiding = shown.map { Set($0.pieces.map(\.chosen.productID)) }
        let openSet = open.map { Set($0.pieces.map(\.chosen.productID)) }
        await dress(excluding: excluding, avoiding: avoiding, openSet: openSet)
    }

    func dress(excluding: Set<String>, avoiding: [Set<String>] = [], openSet: Set<String>? = nil) async {
        guard let profile else { return }
        dressGeneration += 1
        let token = dressGeneration
        isWorking = true
        statusLine = L10n.text("Checking what's in stock in your size.", languageCode)
        let occasion = self.occasion
        let objective = self.objective
        let seed = self.seed
        let result = await service.dress(
            profile: profile,
            occasion: occasion,
            objective: objective,
            seed: seed,
            excluding: excluding,
            avoiding: avoiding,
            openSet: openSet
        )
        guard token == dressGeneration else { return }
        // A cancelled search must not replace the outfit with an empty result.
        guard !Task.isCancelled else {
            isWorking = false
            statusLine = ""
            return
        }
        sets = result
        setIndex = 0
        bundle = result.first
        isWorking = false
        statusLine = ""
    }

    func swap(slot: GarmentSlot, offerID: String) {
        bundle = bundle?.replacing(offerID: offerID, in: slot)
        if sets.indices.contains(setIndex), let bundle {
            sets[setIndex] = bundle
        }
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

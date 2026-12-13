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
    var page: Int
    var statusLine: String
    private var seed = 0
    private var dressGeneration = 0
    private var huntGeneration = 0
    private var dressTask: Task<Void, Never>?
    private var huntTask: Task<HuntResult, Never>?
    private let service = HuntService()

    init(previewProfile: ShopperProfile? = nil) {
        if let previewProfile {
            profile = previewProfile
            saved = []
            occasion = previewProfile.occasions.first ?? .everyday
            languageCode = previewProfile.languageCode ?? LanguageChoice.preferred()
        } else {
            let stored = FormeStore.loadProfile().map(Self.opened)
            profile = stored
            saved = FormeStore.loadLooks()
            let kept: [Occasion] = [.everyday, .work, .weekend, .date]
            let first = stored?.occasions.first ?? .everyday
            occasion = kept.contains(first) ? first : .everyday
            languageCode = stored?.languageCode ?? LanguageChoice.preferred()
            if let stored { FormeStore.save(profile: stored) }
        }
        sets = []
        setIndex = 0
        objective = .bestMatch
        page = 0
        isWorking = false
        isHunting = false
        statusLine = ""
        if previewProfile == nil, profile != nil {
            isWorking = true
            Task { await self.dress(excluding: []) }
        }
    }

    func finishOnboarding(_ profile: ShopperProfile) {
        var profile = Self.opened(profile)
        if profile.languageCode == nil { profile.languageCode = languageCode }
        languageCode = profile.languageCode ?? languageCode
        self.profile = profile
        FormeStore.save(profile: profile)
        occasion = profile.occasions.first ?? .everyday
        page = 0
        seed = 0
        Task { await dress(excluding: []) }
    }

    func setLanguage(_ code: String) {
        let changed = code != languageCode
        languageCode = code
        guard var profile else { return }
        profile.languageCode = code
        let clean = profile.sanitized()
        self.profile = clean
        FormeStore.save(profile: clean)
        guard changed else { return }
        Task { await dress(excluding: []) }
    }

    func selectSet(_ index: Int) {
        guard sets.indices.contains(index) else { return }
        setIndex = index
        bundle = sets[index]
    }

    func updateProfile(_ profile: ShopperProfile) {
        let clean = Self.opened(profile)
        self.profile = clean
        FormeStore.save(profile: clean)
        seed = 0
    }

    func select(occasion: Occasion) {
        guard occasion != self.occasion else { return }
        self.occasion = occasion
        seed = 0
        Task { await dress(excluding: []) }
    }

    func select(objective: HuntObjective) {
        self.objective = objective
        Task { await dress(excluding: []) }
    }

    func refresh() {
        Task { await anotherLook() }
    }

    /// Ask the stores again for the prices and stock on screen.
    func reloadStock() async {
        guard let profile else { return }
        let outfits = sets.isEmpty ? (bundle.map { [$0] } ?? []) : sets
        guard !outfits.isEmpty else {
            await dress(excluding: [])
            return
        }
        dressTask?.cancel()
        dressGeneration += 1
        let token = dressGeneration
        isWorking = true
        statusLine = L10n.text("Checking what's in stock in your size.", languageCode)
        let readings = await service.priceReadings(for: outfits, profile: profile)
        guard token == dressGeneration else { return }
        let current = sets.isEmpty ? (bundle.map { [$0] } ?? []) : sets
        let now = Date()
        let updated = current.map { FreshPrice.refresh($0, readings: readings, language: languageCode, now: now) }
        sets = updated
        let index = updated.indices.contains(setIndex) ? setIndex : 0
        setIndex = index
        bundle = updated.indices.contains(index) ? updated[index] : nil
        var savedChanged = false
        for outfit in updated {
            if let savedIndex = saved.firstIndex(where: { $0.id == outfit.id }) {
                saved[savedIndex] = outfit
                savedChanged = true
            }
        }
        if savedChanged { FormeStore.save(looks: saved) }
        isWorking = false
        statusLine = ""
    }

    /// Refresh one saved outfit from the stores and keep the new price.
    func recheck(_ bundle: OutfitBundle) async -> OutfitBundle? {
        guard let profile else { return nil }
        let updated = await service.recheck([bundle], profile: profile).first
        guard let updated, let index = saved.firstIndex(where: { $0.id == updated.id }) else { return nil }
        saved[index] = updated
        FormeStore.save(looks: saved)
        if self.bundle?.id == updated.id, !isWorking {
            self.bundle = updated
            if sets.indices.contains(setIndex), sets[setIndex].id == updated.id {
                sets[setIndex] = updated
            }
        }
        return updated
    }

    func anotherLook() async {
        if setIndex + 1 < sets.count {
            selectSet(setIndex + 1)
            return
        }
        seed += 1
        let shown = sets.isEmpty ? (bundle.map { [$0] } ?? []) : Array(sets.prefix(setIndex + 1))
        let excluding = Set(shown.flatMap { $0.pieces.map(\.chosen.productID) })
        let avoiding = shown.map { Set($0.pieces.map(\.chosen.productID)) }
        let openSet = shown.last.map { Set($0.pieces.map(\.chosen.productID)) }
        await dress(excluding: excluding, avoiding: avoiding, openSet: openSet)
    }

    func dress(excluding: Set<String>, avoiding: [Set<String>] = [], openSet: Set<String>? = nil) async {
        dressTask?.cancel()
        let task = Task { @MainActor in
            await self.performDress(excluding: excluding, avoiding: avoiding, openSet: openSet)
        }
        dressTask = task
        await task.value
    }

    private func performDress(excluding: Set<String>, avoiding: [Set<String>], openSet: Set<String>?) async {
        guard let profile else {
            isWorking = false
            statusLine = ""
            return
        }
        if Task.isCancelled { return }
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
        guard !Task.isCancelled, self.profile != nil else {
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
        bundle = bundle?.replacing(offerID: offerID, in: slot, language: languageCode)
        if sets.indices.contains(setIndex), let bundle {
            sets[setIndex] = bundle
        }
    }

    func saveCurrent() {
        guard let bundle, !bundle.pieces.isEmpty else { return }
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
        guard !trimmed.isEmpty else {
            huntTask?.cancel()
            huntGeneration += 1
            isHunting = false
            return HuntResult(offers: [], notice: nil)
        }
        huntTask?.cancel()
        huntGeneration += 1
        let token = huntGeneration
        isHunting = true
        let objective = self.objective
        let task = Task {
            await self.service.hunt(query: trimmed, slot: slot, profile: profile, objective: objective)
        }
        huntTask = task
        let result = await task.value
        guard token == huntGeneration else { return nil }
        isHunting = false
        guard !Task.isCancelled else { return nil }
        return result
    }

    func reset() {
        dressTask?.cancel()
        huntTask?.cancel()
        dressGeneration += 1
        huntGeneration += 1
        profile = nil
        bundle = nil
        sets = []
        setIndex = 0
        page = 0
        saved = []
        isWorking = false
        isHunting = false
        statusLine = ""
        seed = 0
        FormeStore.clear()
    }

    private static func opened(_ profile: ShopperProfile) -> ShopperProfile {
        var copy = profile.sanitized()
        copy.styles = [copy.styles.first ?? .classic]
        copy.lovedColors = []
        copy.avoidedColors = []
        return copy
    }

    var sizeLine: String {
        guard let profile else { return "" }
        return FormeSize.line(profile, language: languageCode)
    }
}

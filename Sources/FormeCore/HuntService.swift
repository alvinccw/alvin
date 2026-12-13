import Foundation

public actor HuntService {
    private let http: HTTPClient
    private let fast: FastRetailingClient
    private let shopify: ShopifyClient
    private let hongKong: HongKongClient

    public init() {
        let http = HTTPClient()
        self.http = http
        self.fast = FastRetailingClient(http: http)
        self.shopify = ShopifyClient(http: http)
        self.hongKong = HongKongClient(http: http)
    }

    public func dress(
        profile: ShopperProfile,
        occasion: Occasion,
        objective: HuntObjective,
        seed: Int = 0,
        excluding: Set<String> = [],
        avoiding: [Set<String>] = [],
        openSet: Set<String>? = nil
    ) async -> [OutfitBundle] {
        let asked = Markets.market(id: profile.marketID)
        let size = FitEngine.make(profile)
        let plan = StyleEngine.plan(profile: profile, occasion: occasion, seed: seed)

        var shopped = asked
        var collected = await collect(plan.slots, profile: profile, market: asked, size: size, seed: seed, excluding: excluding, take: 8)
        var notice: String?

        let nothingInStock = collected.offers.values.allSatisfy(\.isEmpty)
        if let fallback = Markets.alternateWhenSilent(asked, reached: collected.reached, foundSomething: !nothingInStock) {
            let second = await collect(plan.slots, profile: profile, market: fallback, size: size, seed: seed, excluding: excluding, take: 8)
            if second.offers.values.contains(where: { !$0.isEmpty }) || second.reached {
                collected = second
                shopped = fallback
                notice = Markets.fallbackNotice(asked: asked, shopped: fallback, language: profile.appLanguage)
            }
        }

        let dressSpec = plan.slots.contains { $0.slot == .dress }
        let dressEmpty = (collected.offers[.dress] ?? []).isEmpty
        if dressSpec && dressEmpty && !plan.fallbackSlots.isEmpty {
            let separates = await collect(plan.fallbackSlots, profile: profile, market: shopped, size: size, seed: seed, excluding: excluding, take: 8)
            for (slot, offers) in separates.offers {
                collected.offers[slot, default: []].append(contentsOf: offers)
            }
            if separates.reached { collected.reached = true }
        }

        let budget = shopped.id == asked.id ? profile.budget : shopped.defaultBudget
        if shopped.id != asked.id {
            let money = Format.money(budget, shopped.currency)
            notice = [notice, Speech.usualBudget(money, place: Markets.displayName(shopped, language: profile.appLanguage), language: profile.appLanguage)]
                .compactMap { $0 }
                .joined(separator: " ")
        }

        let sets = Composer.composeMany(
            slotOffers: collected.offers,
            plan: plan,
            objective: objective,
            currency: shopped.currency,
            budget: budget,
            excluding: excluding,
            seed: seed,
            avoiding: avoiding,
            openSet: openSet,
            limit: 6,
            size: size,
            shoeLabels: shopped.shoeLabels
        )
        let groups = sets.isEmpty ? [[SlotPick]()] : Composer.preferComplete(sets, dressRequested: dressSpec)
        return groups.map { picks in
            self.bundle(
                picks: picks,
                dressSpec: dressSpec,
                notice: notice,
                plan: plan,
                size: size,
                asked: asked,
                shopped: shopped,
                occasion: occasion,
                objective: objective,
                budget: budget,
                language: profile.appLanguage
            )
        }
    }

    private func bundle(
        picks: [SlotPick],
        dressSpec: Bool,
        notice: String?,
        plan: LookPlan,
        size: SizeProfile,
        asked: Market,
        shopped: Market,
        occasion: Occasion,
        objective: HuntObjective,
        budget: Double,
        language: String
    ) -> OutfitBundle {
        var notice = notice
        let gotDress = picks.contains { $0.slot == .dress }
        let required: [GarmentSlot] = dressSpec && gotDress ? [.dress, .shoes] : [.top, .bottom, .shoes]
        let missing = required.filter { slot in !picks.contains { $0.slot == slot } }.map(\.title)

        if picks.isEmpty {
            let line = Speech.line(.nothingInStock, language: language)
            notice = [notice, line].compactMap { $0 }.joined(separator: " ")
        } else if !missing.isEmpty {
            let line = Speech.missing(missing, language: language)
            notice = [notice, line].compactMap { $0 }.joined(separator: " ")
        }

        let brands = Array(Set(picks.map(\.chosen.brand))).sorted()
        let sourceLine = brands.isEmpty
            ? Speech.line(.noStore, language: language)
            : Speech.stocked(at: brands, language: language)
        let total = picks.reduce(0) { $0 + $1.chosen.price }
        let compare = picks.reduce(0) { $0 + ($1.chosen.compareAt ?? $1.chosen.price) }

        return OutfitBundle(
            id: UUID(),
            occasion: occasion,
            objective: objective,
            pieces: picks,
            currency: shopped.currency,
            total: total,
            compareAtTotal: compare,
            savings: max(0, compare - total),
            budget: budget,
            overBudget: total > budget + 0.5,
            summary: plan.summary,
            fitNotes: size.notes,
            notice: notice,
            missing: missing,
            sourceLine: sourceLine,
            compareLinks: [],
            marketName: Markets.displayName(shopped, language: language),
            shoppedMarketID: shopped.id,
            createdAt: Date()
        )
    }

    public func hunt(
        query: String,
        slot: GarmentSlot,
        profile: ShopperProfile,
        objective: HuntObjective
    ) async -> HuntResult {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return HuntResult(offers: [], notice: nil) }
        let asked = Markets.market(id: profile.marketID)
        var market = asked
        let size = FitEngine.make(profile)
        let plan = StyleEngine.plan(profile: profile, occasion: profile.occasions.first ?? .everyday, seed: 0)
        let spec = SlotSpec(
            slot: slot,
            title: slot.title,
            queries: [trimmed],
            include: [],
            exclude: StyleEngine.excludes(for: slot),
            required: true
        )
        var collected = await collect([spec], profile: profile, market: market, size: size, localize: false, take: 8)
        let found = !(collected.offers[slot] ?? []).isEmpty
        if let fallback = Markets.alternateWhenSilent(market, reached: collected.reached, foundSomething: found) {
            let second = await collect([spec], profile: profile, market: fallback, size: size, localize: false, take: 8)
            if second.reached || !(second.offers[slot] ?? []).isEmpty {
                collected = second
                market = fallback
            }
        }
        let ranked = Ranker.prepare(
            collected.offers[slot] ?? [],
            spec: spec,
            plan: plan,
            objective: objective,
            currency: market.currency,
            excluding: [],
            size: size,
            shoeLabels: market.shoeLabels
        )
        let words = TitleGate.queryWords(trimmed)
        let matched = ranked.filter { TitleGate.covers($0.title, words: words) }
        let focused = Set(matched.map(\.productID)).count >= 3 ? matched : ranked
        let offers = Array(Composer.oneEach(focused).prefix(24))
        return HuntResult(offers: offers, notice: Markets.fallbackNotice(asked: asked, shopped: market, language: profile.appLanguage))
    }

    /// Asks each store for the current price and stock of the pieces already on screen.
    public func recheck(_ bundles: [OutfitBundle], profile: ShopperProfile) async -> [OutfitBundle] {
        let readings = await priceReadings(for: bundles, profile: profile)
        if Task.isCancelled { return bundles }
        let now = Date()
        return bundles.map { FreshPrice.refresh($0, readings: readings, language: profile.appLanguage, now: now) }
    }

    /// Live prices for the pieces in these outfits. Apply them to the outfits on screen after the check, so a swap made while it ran stays.
    public func priceReadings(for bundles: [OutfitBundle], profile: ShopperProfile) async -> [String: FreshPrice.Reading] {
        if Task.isCancelled { return [:] }
        var unique: [Offer] = []
        var seen = Set<String>()
        for bundle in bundles {
            for pick in bundle.pieces {
                for offer in [pick.chosen] + pick.alternates where seen.insert(FreshPrice.key(offer)).inserted {
                    unique.append(offer)
                }
            }
        }
        var readings: [String: FreshPrice.Reading] = [:]
        await withTaskGroup(of: (String, FreshPrice.Reading).self) { group in
            for offer in unique {
                group.addTask {
                    let reading = await self.reading(for: offer, profile: profile)
                    return (FreshPrice.key(offer), reading)
                }
            }
            for await (key, reading) in group {
                if Task.isCancelled {
                    group.cancelAll()
                    break
                }
                readings[key] = reading
            }
        }
        return readings
    }

    private func reading(for offer: Offer, profile: ShopperProfile) async -> FreshPrice.Reading {
        guard let page = WebLink.page(offer.productURL), let host = page.host?.lowercased() else { return .unchanged }
        let size = FitEngine.make(profile)
        let shoes = Markets.all.first { $0.currency == offer.currency }?.shoeLabels ?? Markets.market(id: profile.marketID).shoeLabels
        if host.contains("uniqlo.com.hk") {
            let product = HKProduct(
                productCode: offer.productID,
                name: offer.title,
                sex: "",
                sexEnglish: "",
                gender: "",
                price: offer.price,
                originPrice: offer.compareAt,
                imagePath: offer.imageURL?.absoluteString,
                rating: offer.rating,
                inStock: true
            )
            let found = await hongKong.live(
                product: product,
                language: profile.hongKongCatalogLanguage,
                slot: offer.slot,
                size: size,
                shoeLabels: shoes,
                department: .all
            )
            return found.map(FreshPrice.Reading.current) ?? .unchanged
        }
        if host.contains("uniqlo.com") || host.contains("gu-global.com"), let parsed = fastStore(page, brand: offer.brand) {
            let product = ListedProduct(
                productID: parsed.productID,
                priceGroup: parsed.priceGroup,
                name: offer.title,
                gender: nil,
                sizeNames: [],
                price: offer.price,
                compareAt: offer.compareAt,
                currency: offer.currency,
                rating: offer.rating
            )
            let found = await fast.live(
                store: parsed.store,
                product: product,
                slot: offer.slot,
                size: size,
                shoeLabels: shoes,
                department: profile.department
            )
            return found.map(FreshPrice.Reading.current) ?? .unchanged
        }
        guard let handle = shopifyHandle(page) else { return .unchanged }
        let found = await shopify.live(domain: host, handle: handle, brand: offer.brand, slot: offer.slot, size: size)
        return found.map(FreshPrice.Reading.current) ?? .unchanged
    }

    private func fastStore(_ url: URL, brand: String) -> (store: Storefront, productID: String, priceGroup: String)? {
        let parts = url.path.split(separator: "/").map(String.init)
        guard let marker = parts.firstIndex(of: "products"), marker >= 2, parts.count > marker + 1 else { return nil }
        let country = parts[marker - 2]
        let language = parts[marker - 1]
        let host = url.host ?? "www.uniqlo.com"
        let clientCountry = country == "uk" ? "gb" : country
        let prefix = host.contains("gu-global") ? "gu" : "uq"
        let store = Storefront(
            brand: brand,
            host: host,
            country: country,
            language: language,
            clientID: "\(prefix).\(clientCountry).web-spa"
        )
        let priceGroup = parts.count > marker + 2 ? parts[marker + 2] : "00"
        return (store, parts[marker + 1], priceGroup)
    }

    private func shopifyHandle(_ url: URL) -> String? {
        let parts = url.path.split(separator: "/").map(String.init)
        guard let marker = parts.firstIndex(of: "products"), parts.count > marker + 1 else { return nil }
        return parts[marker + 1]
    }

    private func collect(
        _ specs: [SlotSpec],
        profile: ShopperProfile,
        market: Market,
        size: SizeProfile,
        localize: Bool = true,
        seed: Int = 0,
        excluding: Set<String> = [],
        take: Int = 6
    ) async -> (offers: [GarmentSlot: [Offer]], reached: Bool) {
        var grouped: [GarmentSlot: [Offer]] = [:]
        var reached = false
        await withTaskGroup(of: (GarmentSlot, [Offer], Bool).self) { group in
            for spec in specs {
                group.addTask {
                    await self.slotOffers(spec, profile: profile, market: market, size: size, localize: localize, seed: seed, excluding: excluding, take: take)
                }
            }
            for await (slot, offers, ok) in group {
                if Task.isCancelled {
                    group.cancelAll()
                    break
                }
                grouped[slot, default: []].append(contentsOf: offers)
                if ok { reached = true }
            }
        }
        return (grouped, reached)
    }

    private func slotOffers(
        _ spec: SlotSpec,
        profile: ShopperProfile,
        market: Market,
        size: SizeProfile,
        localize: Bool,
        seed: Int,
        excluding: Set<String>,
        take: Int
    ) async -> (GarmentSlot, [Offer], Bool) {
        if market.id == "hk" {
            return await hongKongOffers(spec, profile: profile, size: size, shoeLabels: market.shoeLabels, localize: localize, seed: seed, excluding: excluding, take: take)
        }
        var queries = spec.queries
        if localize, let language = market.uniqlo?.language {
            queries = spec.queries.map { Queries.localized($0, language: language) }
        }
        var reached = false
        var tagged: [(Storefront, ListedProduct)] = []
        let stores = [market.uniqlo, market.gu].compactMap { $0 }
        let client = fast
        let offset = (abs(seed) % 4) * 12

        for (index, english) in spec.queries.enumerated() {
            if tagged.count >= 24 { break }
            let query = index < queries.count ? queries[index] : english
            await withTaskGroup(of: (Bool, Storefront, [ListedProduct]).self) { group in
                for store in stores {
                    group.addTask {
                        await self.fastListing(client: client, store: store, query: query, offset: offset)
                    }
                }
                for await (ok, store, items) in group {
                    if ok { reached = true }
                    for item in items where FastRetailingParser.accepts(gender: item.gender, department: profile.department) {
                        tagged.append((store, item))
                    }
                }
            }
        }

        var seen = Set<String>()
        tagged = tagged.filter { seen.insert("\($0.0.brand)|\($0.1.productID)").inserted }
        tagged = tagged.filter { TitleGate.allows($0.1.name, spec: spec) }
        tagged = tagged.filter { pair in
            pair.1.sizeNames.isEmpty || pair.1.sizeNames.contains {
                SizeMatch.matches(label: $0, slot: spec.slot, size: size, shoeLabels: market.shoeLabels)
            }
        }
        tagged = TitleGate.preferred(tagged, spec: spec, minimum: min(3, take)) { $0.1.name }
        tagged.sort { lhs, rhs in
            let leftFit = listedDistance(lhs.1.sizeNames, slot: spec.slot, size: size, shoeLabels: market.shoeLabels)
            let rightFit = listedDistance(rhs.1.sizeNames, slot: spec.slot, size: size, shoeLabels: market.shoeLabels)
            if leftFit != rightFit { return leftFit < rightFit }
            let left = includeHits(lhs.1.name, spec)
            let right = includeHits(rhs.1.name, spec)
            if left != right { return left > right }
            return lhs.1.price < rhs.1.price
        }
        let shortlist = CatalogWindow.select(tagged, seed: seed, count: take) { !excluding.contains($0.1.productID) }

        var offers: [Offer] = []
        await withTaskGroup(of: [Offer].self) { group in
            for (store, product) in shortlist {
                group.addTask {
                    await client.offers(
                        store: store,
                        product: product,
                        slot: spec.slot,
                        size: size,
                        shoeLabels: market.shoeLabels,
                        department: profile.department
                    )
                }
            }
            for await list in group {
                offers.append(contentsOf: list)
            }
        }

        if market.allowsShopify, let query = spec.queries.first {
            let shop = await shopify.offers(query: query, slot: spec.slot, size: size, market: market)
            if shop.reached { reached = true }
            offers.append(contentsOf: shop.offers.filter { $0.currency == market.currency })
        }
        return (spec.slot, offers, reached)
    }

    private func fastListing(client: FastRetailingClient, store: Storefront, query: String, offset: Int) async -> (Bool, Storefront, [ListedProduct]) {
        let first = await client.listing(store: store, query: query, offset: offset)
        if offset == 0 || !first.items.isEmpty || !first.reached {
            return (first.reached, store, first.items)
        }
        let again = await client.listing(store: store, query: query, offset: 0)
        return (again.reached || first.reached, store, again.items)
    }

    private func hongKongListing(query: String, language: String, page: Int) async -> (items: [HKProduct], reached: Bool) {
        let first = await hongKong.listing(query: query, language: language, page: page)
        if page <= 1 || !first.items.isEmpty || !first.reached { return first }
        let again = await hongKong.listing(query: query, language: language, page: 1)
        return (again.items, again.reached || first.reached)
    }

    private func hongKongOffers(
        _ spec: SlotSpec,
        profile: ShopperProfile,
        size: SizeProfile,
        shoeLabels: ShoeSystem,
        localize: Bool,
        seed: Int,
        excluding: Set<String>,
        take: Int
    ) async -> (GarmentSlot, [Offer], Bool) {
        let language = profile.hongKongCatalogLanguage
        let queries: [String]
        if localize {
            queries = spec.queries.map { Queries.localized($0, language: language == "zh_HK" ? "zh" : "en") }
        } else {
            queries = spec.queries
        }
        var reached = false
        var products: [HKProduct] = []
        let client = hongKong
        let page = (abs(seed) % 4) + 1
        for query in queries {
            if products.count >= 24 { break }
            let result = await hongKongListing(query: query, language: language, page: page)
            if result.reached { reached = true }
            for item in result.items where item.inStock && HongKongParser.accepts(sex: item.sex, english: item.sexEnglish, gender: item.gender, department: profile.department) {
                products.append(item)
            }
        }
        var seen = Set<String>()
        products = products.filter { seen.insert($0.productCode).inserted }
        products = products.filter { TitleGate.allows($0.name, spec: spec) }
        products = TitleGate.preferred(products, spec: spec, minimum: min(3, take)) { $0.name }
        let shortlist = CatalogWindow.select(products, seed: seed, count: take) { !excluding.contains($0.productCode) }
        var offers: [Offer] = []
        await withTaskGroup(of: [Offer].self) { group in
            for product in shortlist {
                group.addTask {
                    await client.offers(
                        product: product,
                        language: language,
                        slot: spec.slot,
                        size: size,
                        shoeLabels: shoeLabels,
                        department: profile.department
                    )
                }
            }
            for await list in group {
                offers.append(contentsOf: list)
            }
        }
        return (spec.slot, offers, reached)
    }

    private func listedDistance(_ names: [String], slot: GarmentSlot, size: SizeProfile, shoeLabels: ShoeSystem) -> Int {
        guard !names.isEmpty else { return 1 }
        return names.compactMap { SizeMatch.distance(label: $0, slot: slot, size: size, shoeLabels: shoeLabels) }.min() ?? 9
    }

    private func includeHits(_ name: String, _ spec: SlotSpec) -> Int {
        let hay = name.lowercased()
        return spec.include.filter { hay.contains($0) }.count
    }
}

enum CatalogWindow {
    /// Prefer products that are not already on screen, then rotate so the next look does not start at the same item.
    static func select<T>(_ items: [T], seed: Int, count: Int, isFresh: (T) -> Bool = { _ in true }) -> [T] {
        guard count > 0, !items.isEmpty else { return [] }
        let fresh = items.filter(isFresh)
        let stale = items.filter { !isFresh($0) }
        let source: [T]
        let start: Int
        if fresh.count >= min(3, count) {
            source = fresh
            start = (abs(seed) * 2) % fresh.count
        } else if !fresh.isEmpty {
            source = fresh + stale
            start = 0
        } else {
            source = items
            start = (abs(seed) * 2) % items.count
        }
        let turned = Array(source[start...] + source[..<start])
        return Array(turned.prefix(count))
    }
}

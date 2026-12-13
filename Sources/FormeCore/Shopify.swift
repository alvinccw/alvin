import Foundation

struct ShopifyClient: Sendable {
    var http: HTTPClient

    private static let stores: [(domain: String, brand: String)] = [
        ("www.allbirds.com", "Allbirds"),
        ("www.kotn.com", "Kotn"),
        ("www.girlfriend.com", "Girlfriend"),
        ("www.taylorstitch.com", "Taylor Stitch"),
        ("www.outdoorvoices.com", "Outdoor Voices"),
        ("www.cotopaxi.com", "Cotopaxi"),
        ("www.ableclothing.com", "Able"),
        ("www.pangaia.com", "Pangaia"),
    ]

    func offers(
        query: String,
        slot: GarmentSlot,
        size: SizeProfile,
        market: Market
    ) async -> (offers: [Offer], reached: Bool) {
        guard market.allowsShopify else { return ([], false) }
        var reached = false
        var found: [Offer] = []
        await withTaskGroup(of: (Bool, [Offer]).self) { group in
            for store in Self.stores {
                group.addTask {
                    await self.one(domain: store.domain, brand: store.brand, query: query, slot: slot, size: size)
                }
            }
            for await result in group {
                if result.0 { reached = true }
                found.append(contentsOf: result.1)
            }
        }
        return (found, reached)
    }

    private func one(domain: String, brand: String, query: String, slot: GarmentSlot, size: SizeProfile) async -> (Bool, [Offer]) {
        var components = URLComponents()
        components.scheme = "https"
        components.host = domain
        components.path = "/search/suggest.json"
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "resources[type]", value: "product"),
            URLQueryItem(name: "resources[limit]", value: "8"),
        ]
        guard let url = components.url else { return (false, []) }
        let handles: [String]
        do {
            let data = try await http.data(FormeHTTP.request(url: url, clientID: nil, timeout: 4))
            handles = ShopifyParser.handles(from: data, slot: slot)
        } catch {
            return (false, [])
        }
        var offers: [Offer] = []
        for handle in handles.prefix(3) {
            guard let page = URL(string: "https://\(domain)/products/\(handle).js") else { continue }
            do {
                let data = try await http.data(FormeHTTP.request(url: page, clientID: nil, timeout: 8))
                offers.append(contentsOf: ShopifyParser.confirmed(from: data, domain: domain, fallbackBrand: brand, slot: slot, size: size))
            } catch {
                continue
            }
        }
        return (true, offers)
    }

    /// Nil when the product page did not parse. An empty list means no size is for sale.
    func live(domain: String, handle: String, brand: String, slot: GarmentSlot, size: SizeProfile) async -> [Offer]? {
        let safe = handle.filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        guard !safe.isEmpty, let page = URL(string: "https://\(domain)/products/\(safe).js") else { return nil }
        do {
            let data = try await http.data(FormeHTTP.request(url: page, clientID: nil, timeout: 8))
            return ShopifyParser.stocked(from: data, domain: domain, fallbackBrand: brand, slot: slot, size: size, savedPiece: true)
        } catch {
            return nil
        }
    }
}

enum ShopifyParser {
    static func handles(from data: Data, slot: GarmentSlot) -> [String] {
        guard let decoded = try? JSONDecoder().decode(SHSuggest.self, from: data) else { return [] }
        var seen = Set<String>()
        return (decoded.resources?.results?.products ?? []).compactMap { product in
            if product.available == false { return nil }
            let title = product.title ?? ""
            guard TitleGate.allows(title, spec: SlotSpec(slot: slot, title: slot.title, queries: [], include: [], exclude: StyleEngine.excludes(for: slot), required: true)) else {
                return nil
            }
            let safe = (product.handle ?? "").filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
            guard !safe.isEmpty, seen.insert(safe).inserted else { return nil }
            return safe
        }
    }

    /// Nil when the page is not a product. An empty list means the page parsed and no size is for sale.
    static func stocked(from data: Data, domain: String, fallbackBrand: String, slot: GarmentSlot, size: SizeProfile, savedPiece: Bool = false) -> [Offer]? {
        guard (try? JSONDecoder().decode(SHProductPage.self, from: data)) != nil else { return nil }
        return confirmed(from: data, domain: domain, fallbackBrand: fallbackBrand, slot: slot, size: size, savedPiece: savedPiece)
    }

    /// `product.js` is the store's own variant list. A size is kept only when that variant is available.
    static func confirmed(from data: Data, domain: String, fallbackBrand: String, slot: GarmentSlot, size: SizeProfile, savedPiece: Bool = false) -> [Offer] {
        guard let product = try? JSONDecoder().decode(SHProductPage.self, from: data) else { return [] }
        let title = product.title ?? ""
        guard TitleGate.allows(title, spec: SlotSpec(slot: slot, title: slot.title, queries: [], include: [], exclude: StyleEngine.excludes(for: slot), required: true)) else {
            return []
        }
        let handle = (product.handle ?? "").filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        guard !handle.isEmpty else { return [] }
        let brand = (product.vendor?.isEmpty == false ? product.vendor! : fallbackBrand)
        var offers: [Offer] = []
        for variant in product.variants ?? [] {
            guard sellable(variant) else { continue }
            let parts = sizeAndColor(variant, options: product.options ?? [])
            if !savedPiece {
                guard SizeMatch.matches(label: parts.size, slot: slot, size: size, shoeLabels: .us) else { continue }
            }
            guard let price = variant.price?.dollars, price > 0, price < 2000 else { continue }
            let compareRaw = variant.compareAt?.dollars ?? 0
            let compare = compareRaw > price + 0.009 ? compareRaw : nil
            let color = parts.color.isEmpty ? ColorFamily.detect(variant.title ?? "") : ColorFamily.detect(parts.color)
            let image = WebLink.image(variant.featuredImage?.src)
            guard let page = productPage(domain: domain, handle: handle, variant: variant.id) else { continue }
            offers.append(Offer(
                id: "\(domain)|\(handle)|\(variant.id ?? 0)|\(parts.size)|\(parts.color)",
                productID: handle,
                title: title,
                brand: brand,
                slot: slot,
                colorName: parts.color,
                colorFamily: color,
                sizeLabel: parts.size,
                price: price,
                compareAt: compare,
                currency: "USD",
                imageURL: image,
                productURL: page,
                lowStock: fewLeft(variant),
                rating: nil
            ))
        }
        return offers.filter(StockGate.buyable)
    }

    /// Tracked inventory at zero is a backorder, not a size on the shelf.
    private static func sellable(_ variant: SHPageVariant) -> Bool {
        guard variant.available == true else { return false }
        if variant.inventoryManagement?.isEmpty == false, let qty = variant.inventoryQuantity, qty <= 0 {
            return false
        }
        return true
    }

    private static func fewLeft(_ variant: SHPageVariant) -> Bool {
        guard variant.inventoryManagement?.isEmpty == false, let qty = variant.inventoryQuantity else { return false }
        return qty > 0 && qty <= 3
    }

    /// The product page opened on the size the store said was available.
    static func productPage(domain: String, handle: String, variant: Int?) -> URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = domain
        components.path = "/products/\(handle)"
        if let variant {
            components.queryItems = [URLQueryItem(name: "variant", value: String(variant))]
        }
        return components.url.flatMap(WebLink.page)
    }

    static func offers(from data: Data, domain: String, fallbackBrand: String, slot: GarmentSlot, size: SizeProfile) throws -> [Offer] {
        let decoded = try JSONDecoder().decode(SHSuggest.self, from: data)
        let products = decoded.resources?.results?.products ?? []
        var offers: [Offer] = []
        for product in products {
            if product.available == false { continue }
            let title = product.title ?? ""
            guard TitleGate.allows(title, spec: SlotSpec(slot: slot, title: slot.title, queries: [], include: [], exclude: StyleEngine.excludes(for: slot), required: true)) else {
                continue
            }
            let brand = (product.vendor?.isEmpty == false ? product.vendor! : fallbackBrand)
            let page = productURL(domain: domain, path: product.url, handle: product.handle)
            guard let page else { continue }
            let image = absolute(product.image, domain: domain)
            for variant in product.variants ?? [] {
                guard variant.available == true else { continue }
                let parts = sizeAndColor(variant, options: product.options ?? [])
                guard SizeMatch.matches(label: parts.size, slot: slot, size: size, shoeLabels: .us) else { continue }
                guard let price = variant.price?.value ?? product.price?.value, price > 0, price < 2000 else { continue }
                let compareRaw = variant.compareAt?.value ?? 0
                let compare = compareRaw > price + 0.009 ? compareRaw : nil
                let color = parts.color.isEmpty ? ColorFamily.detect(variant.title ?? "") : ColorFamily.detect(parts.color)
                offers.append(Offer(
                    id: "\(domain)|\(product.handle ?? title)|\(parts.size)|\(parts.color)",
                    productID: product.handle ?? title,
                    title: title,
                    brand: brand,
                    slot: slot,
                    colorName: parts.color,
                    colorFamily: color,
                    sizeLabel: parts.size,
                    price: price,
                    compareAt: compare,
                    currency: "USD",
                    imageURL: image,
                    productURL: page,
                    lowStock: false,
                    rating: nil
                ))
            }
        }
        return offers
    }

    private static func sizeAndColor(_ variant: SHPageVariant, options: [SHOption]) -> (size: String, color: String) {
        sizeAndColor(option1: variant.option1, option2: variant.option2, option3: variant.option3, title: variant.title, options: options)
    }

    private static func sizeAndColor(_ variant: SHVariant, options: [SHOption]) -> (size: String, color: String) {
        sizeAndColor(option1: variant.option1, option2: variant.option2, option3: variant.option3, title: variant.title, options: options)
    }

    private static func sizeAndColor(option1: String?, option2: String?, option3: String?, title: String?, options: [SHOption]) -> (size: String, color: String) {
        func value(_ index: Int) -> String {
            switch index {
            case 0: option1 ?? ""
            case 1: option2 ?? ""
            case 2: option3 ?? ""
            default: ""
            }
        }
        var size = title ?? ""
        var color = ""
        if options.isEmpty { return (size, color) }
        for (index, option) in options.enumerated() {
            let name = option.name?.lowercased() ?? ""
            let piece = value(index)
            if name.contains("size") { size = piece }
            if name.contains("color") || name.contains("colour") { color = piece }
        }
        return (size, color)
    }

    private static func productURL(domain: String, path: String?, handle: String?) -> URL? {
        if let path, let url = URL(string: path), WebLink.page(url) != nil, hostMatches(url, domain: domain) {
            return url
        }
        if let path, path.hasPrefix("/"), let url = URL(string: "https://\(domain)\(path)") { return WebLink.page(url) }
        let safe = (handle ?? "").filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        guard !safe.isEmpty, let url = URL(string: "https://\(domain)/products/\(safe)") else { return nil }
        return WebLink.page(url)
    }

    private static func hostMatches(_ url: URL, domain: String) -> Bool {
        guard let host = url.host?.lowercased() else { return false }
        return host == domain || host.hasSuffix("." + domain)
    }

    private static func absolute(_ raw: String?, domain: String) -> URL? {
        WebLink.image(raw, domain: domain)
    }
}

private struct SHSuggest: Decodable {
    var resources: SHResources?
}

private struct SHResources: Decodable {
    var results: SHResults?
}

private struct SHResults: Decodable {
    var products: [SHProduct]?
}

private struct SHProduct: Decodable {
    var title: String?
    var handle: String?
    var vendor: String?
    var available: Bool?
    var price: FlexDouble?
    var image: String?
    var url: String?
    var variants: [SHVariant]?
    var options: [SHOption]?
}

private struct SHVariant: Decodable {
    var title: String?
    var price: FlexDouble?
    var compareAt: FlexDouble?
    var available: Bool?
    var option1: String?
    var option2: String?
    var option3: String?

    private enum CodingKeys: String, CodingKey {
        case title, price, available, option1, option2, option3
        case compareAt = "compare_at_price"
    }
}

private struct SHOption: Decodable {
    var name: String?
}

private struct SHProductPage: Decodable {
    var title: String?
    var handle: String?
    var vendor: String?
    var options: [SHOption]?
    var variants: [SHPageVariant]?
}

private struct SHPageVariant: Decodable {
    var id: Int?
    var title: String?
    var available: Bool?
    var price: ShopifyCents?
    var compareAt: ShopifyCents?
    var option1: String?
    var option2: String?
    var option3: String?
    var featuredImage: SHPageImage?
    var inventoryQuantity: Int?
    var inventoryManagement: String?

    private enum CodingKeys: String, CodingKey {
        case id, title, available, price, option1, option2, option3
        case compareAt = "compare_at_price"
        case featuredImage = "featured_image"
        case inventoryQuantity = "inventory_quantity"
        case inventoryManagement = "inventory_management"
    }
}

private struct SHPageImage: Decodable {
    var src: String?
}

/// Shopify's product.js prices are integer cents.
private struct ShopifyCents: Decodable {
    var dollars: Double

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw: Double
        if let number = try? container.decode(Double.self) {
            raw = number
        } else if let text = try? container.decode(String.self) {
            raw = Double(text.filter { $0.isNumber || $0 == "." || $0 == "-" }) ?? 0
        } else if container.decodeNil() {
            raw = 0
        } else {
            raw = 0
        }
        dollars = raw / 100
    }
}

struct FlexDouble: Decodable {
    var value: Double

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let number = try? container.decode(Double.self) {
            value = number
            return
        }
        if let text = try? container.decode(String.self) {
            value = Double(text.filter { $0.isNumber || $0 == "." || $0 == "-" }) ?? 0
            return
        }
        value = 0
    }
}

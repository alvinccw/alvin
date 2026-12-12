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
        do {
            let data = try await http.data(FormeHTTP.request(url: url, clientID: nil, timeout: 4))
            let offers = try ShopifyParser.offers(from: data, domain: domain, fallbackBrand: brand, slot: slot, size: size)
            return (true, offers)
        } catch {
            return (false, [])
        }
    }
}

enum ShopifyParser {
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

    private static func sizeAndColor(_ variant: SHVariant, options: [SHOption]) -> (size: String, color: String) {
        func value(_ index: Int) -> String {
            switch index {
            case 0: variant.option1 ?? ""
            case 1: variant.option2 ?? ""
            case 2: variant.option3 ?? ""
            default: ""
            }
        }
        var size = variant.title ?? ""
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

import Foundation

struct ListedProduct {
    var productID: String
    var priceGroup: String
    var name: String
    var gender: String?
    var sizeNames: [String]
    var price: Double
    var compareAt: Double?
    var currency: String
    var rating: Double?
}

struct FastRetailingClient: Sendable {
    var http: HTTPClient

    func listing(store: Storefront, query: String, offset: Int = 0) async -> (items: [ListedProduct], reached: Bool) {
        guard var components = URLComponents(string: store.searchURL?.absoluteString ?? "") else {
            return ([], false)
        }
        components.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "limit", value: "24"),
            URLQueryItem(name: "offset", value: String(max(0, offset))),
            URLQueryItem(name: "httpFailure", value: "true"),
        ]
        guard let url = components.url else { return ([], false) }
        let request = FormeHTTP.request(url: url, clientID: store.clientID, timeout: 12)
        do {
            let data = try await http.data(request)
            let items = try FastRetailingParser.listings(from: data)
            return (items, true)
        } catch {
            return ([], false)
        }
    }

    func offers(
        store: Storefront,
        product: ListedProduct,
        slot: GarmentSlot,
        size: SizeProfile,
        shoeLabels: ShoeSystem,
        department: Department
    ) async -> [Offer] {
        guard let root = store.searchURL else { return [] }
        let detailURL = root.appendingPathComponent(product.productID).appendingPathComponent("price-groups").appendingPathComponent(product.priceGroup)
        var stockComponents = URLComponents(url: detailURL.appendingPathComponent("stock"), resolvingAgainstBaseURL: false)
        stockComponents?.queryItems = [URLQueryItem(name: "httpFailure", value: "true")]
        guard let stockURL = stockComponents?.url else { return [] }
        async let detailData = http.data(FormeHTTP.request(url: detailURL, clientID: store.clientID, timeout: 12))
        async let stockData = http.data(FormeHTTP.request(url: stockURL, clientID: store.clientID, timeout: 12))
        do {
            return try FastRetailingParser.offers(
                detail: await detailData,
                stock: await stockData,
                store: store,
                slot: slot,
                size: size,
                shoeLabels: shoeLabels,
                department: department,
                rating: product.rating,
                productID: product.productID,
                fallbackName: product.name
            )
        } catch {
            return []
        }
    }

    /// Nil when the store did not answer. An empty list means the product parsed and nothing is for sale.
    func live(
        store: Storefront,
        product: ListedProduct,
        slot: GarmentSlot,
        size: SizeProfile,
        shoeLabels: ShoeSystem,
        department: Department
    ) async -> [Offer]? {
        guard let root = store.searchURL else { return nil }
        let detailURL = root.appendingPathComponent(product.productID).appendingPathComponent("price-groups").appendingPathComponent(product.priceGroup)
        var stockComponents = URLComponents(url: detailURL.appendingPathComponent("stock"), resolvingAgainstBaseURL: false)
        stockComponents?.queryItems = [URLQueryItem(name: "httpFailure", value: "true")]
        guard let stockURL = stockComponents?.url else { return nil }
        do {
            async let detailData = http.data(FormeHTTP.request(url: detailURL, clientID: store.clientID, timeout: 12))
            async let stockData = http.data(FormeHTTP.request(url: stockURL, clientID: store.clientID, timeout: 12))
            return try FastRetailingParser.offers(
                detail: await detailData,
                stock: await stockData,
                store: store,
                slot: slot,
                size: size,
                shoeLabels: shoeLabels,
                department: department,
                rating: product.rating,
                productID: product.productID,
                fallbackName: product.name,
                savedPiece: true
            )
        } catch {
            return nil
        }
    }
}

enum FastRetailingParser {
    static func listings(from data: Data) throws -> [ListedProduct] {
        let decoded = try JSONDecoder().decode(FRSearch.self, from: data)
        guard decoded.status == "ok" else { throw HTTPFailure(status: 0) }
        return (decoded.result?.items ?? []).compactMap { item in
            guard let money = item.prices?.current else { return nil }
            let compare = item.prices?.compareAt
            return ListedProduct(
                productID: item.productId,
                priceGroup: item.priceGroup ?? "00",
                name: item.name,
                gender: item.genderName ?? item.genderCategory,
                sizeNames: (item.sizes ?? []).compactMap(\.name),
                price: money.value,
                compareAt: compare,
                currency: money.currency.code,
                rating: item.rating?.average
            )
        }
    }

    static func offers(
        detail data: Data,
        stock stockData: Data,
        store: Storefront,
        slot: GarmentSlot,
        size: SizeProfile,
        shoeLabels: ShoeSystem,
        department: Department,
        rating: Double?,
        productID: String,
        fallbackName: String,
        savedPiece: Bool = false
    ) throws -> [Offer] {
        let detail = try JSONDecoder().decode(FRDetail.self, from: data)
        guard detail.status == "ok", let result = detail.result else { throw HTTPFailure(status: 0) }
        let gender = result.genderName ?? result.genderCategory
        if !savedPiece {
            guard accepts(gender: gender, department: department) else { return [] }
        }
        let name = result.name ?? fallbackName
        let resolvedID = result.productId ?? productID
        guard TitleGate.allows(name, spec: SlotSpec(slot: slot, title: slot.title, queries: [], include: [], exclude: StyleEngine.excludes(for: slot), required: true)) else {
            return []
        }
        let stocks: [String: FRStock]
        if savedPiece {
            guard let decoded = try? JSONDecoder().decode(FRStockResponse.self, from: stockData), let result = decoded.result else {
                throw HTTPFailure(status: 0)
            }
            stocks = result
        } else {
            stocks = (try? JSONDecoder().decode(FRStockResponse.self, from: stockData).result) ?? [:]
        }
        var offers: [Offer] = []
        for variant in result.l2s ?? [] {
            if variant.sales == false { continue }
            let stock = stocks[variant.l2Id.value]
            let state = stockState(code: stock?.code ?? "", quantity: stock?.quantity)
            guard state.inStock else { continue }
            let sizeName = variant.size?.name ?? ""
            if !savedPiece {
                guard SizeMatch.matches(label: sizeName, slot: slot, size: size, shoeLabels: shoeLabels) else { continue }
            }
            guard let current = variant.prices?.current, current.value.isFinite, current.value > 0 else { continue }
            let compare = variant.prices?.compareAt
            let colorName = variant.color?.name ?? ""
            let image = imageURL(result.images, colorCode: variant.color?.displayCode)
            guard let page = store.productURL(
                productID: resolvedID,
                priceGroup: result.priceGroup ?? "00",
                colorCode: variant.color?.displayCode,
                sizeCode: variant.size?.displayCode
            ) else { continue }
            offers.append(Offer(
                id: "\(store.brand)|\(resolvedID)|\(variant.l2Id.value)",
                productID: resolvedID,
                title: name,
                brand: store.brand,
                slot: slot,
                colorName: colorName,
                colorFamily: ColorFamily.detect(colorName),
                sizeLabel: sizeName,
                price: current.value,
                compareAt: compare,
                currency: current.currency.code,
                imageURL: image,
                productURL: page,
                lowStock: state.low,
                rating: rating ?? result.rating?.average
            ))
        }
        return offers
    }

    static func accepts(gender raw: String?, department: Department) -> Bool {
        let gender = (raw ?? "").uppercased()
        if gender.contains("KID") || gender.contains("BABY") || gender.contains("BOY") || gender.contains("GIRL") {
            return false
        }
        switch department {
        case .all:
            return true
        case .mens:
            return gender.isEmpty || isMen(gender) || isUnisex(gender)
        case .womens:
            return gender.isEmpty || isWomen(gender) || isUnisex(gender)
        }
    }

    private static func isWomen(_ gender: String) -> Bool {
        gender.hasPrefix("WOMEN") || ["WOMAN", "WOMENS", "FEMALE", "LADIES"].contains(gender)
    }

    private static func isMen(_ gender: String) -> Bool {
        if isWomen(gender) { return false }
        return gender.hasPrefix("MEN") || ["MAN", "MENS", "MALE"].contains(gender)
    }

    private static func isUnisex(_ gender: String) -> Bool {
        gender.contains("UNISEX")
    }

    /// A counted zero is out, even when a status still says in stock. A positive count with no status is in stock.
    private static func stockState(code: String, quantity: Double?) -> (inStock: Bool, low: Bool) {
        let normalized = code.uppercased().replacingOccurrences(of: " ", with: "_")
        if let quantity, quantity <= 0 { return (false, false) }
        let lowCode = normalized == "LOW_STOCK" || normalized == "FEW"
        let inCode = lowCode || normalized == "IN_STOCK" || normalized == "AVAILABLE"
        if let quantity, quantity > 0, inCode || normalized.isEmpty {
            return (true, lowCode || quantity <= 3)
        }
        if inCode, quantity == nil { return (true, lowCode) }
        return (false, false)
    }

    private static func imageURL(_ images: FRImages?, colorCode: String?) -> URL? {
        guard let main = images?.main else { return nil }
        if let colorCode, let url = WebLink.image(main[colorCode]?.image) { return url }
        return main.values.compactMap { WebLink.image($0.image) }.first
    }
}

private struct FRSearch: Decodable {
    var status: String
    var result: FRSearchResult?
}

private struct FRSearchResult: Decodable {
    var items: [FRItem]?
}

private struct FRItem: Decodable {
    var productId: String
    var priceGroup: String?
    var name: String
    var genderName: String?
    var genderCategory: String?
    var sizes: [FRNamed]?
    var prices: FRPrices?
    var rating: FRRating?
}

private struct FRDetail: Decodable {
    var status: String
    var result: FRDetailResult?
}

private struct FRDetailResult: Decodable {
    var name: String?
    var productId: String?
    var priceGroup: String?
    var genderName: String?
    var genderCategory: String?
    var l2s: [FRL2]?
    var images: FRImages?
    var rating: FRRating?
}

private struct FRL2: Decodable {
    var l2Id: FlexString
    var sales: Bool?
    var size: FRNamed?
    var color: FRNamed?
    var prices: FRPrices?
}

private struct FRNamed: Decodable {
    var name: String?
    var displayCode: String?
}

private struct FRPrices: Decodable {
    var base: FRMoney?
    var promo: FRMoney?
    var isDualPrice: Bool?

    var current: FRMoney? {
        guard let base else { return promo }
        if let promo, promo.value > 0, promo.value + 0.009 < base.value { return promo }
        return base
    }

    var compareAt: Double? {
        guard let base, let promo, promo.value > 0, promo.value + 0.009 < base.value else { return nil }
        return base.value
    }
}

private struct FRMoney: Decodable {
    var value: Double
    var currency: FRCurrency
}

private struct FRCurrency: Decodable {
    var code: String
}

private struct FRRating: Decodable {
    var average: Double?
}

private struct FRImages: Decodable {
    var main: [String: FRImage]?
}

private struct FRImage: Decodable {
    var image: String?

    init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(), let text = try? single.decode(String.self) {
            image = text
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        image = try container.decodeIfPresent(String.self, forKey: .image)
    }

    private enum CodingKeys: String, CodingKey { case image }
}

private struct FRStockResponse: Decodable {
    var status: String?
    var result: [String: FRStock]?
}

private struct FRStock: Decodable {
    var statusCode: String?
    var status: String?
    var quantity: Double?

    var code: String {
        (statusCode ?? status ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private enum CodingKeys: String, CodingKey {
        case statusCode, status, quantity
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        statusCode = try container.decodeIfPresent(String.self, forKey: .statusCode)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        if let number = try? container.decode(Double.self, forKey: .quantity) {
            quantity = number
        } else if let text = try? container.decode(String.self, forKey: .quantity) {
            quantity = Double(text)
        } else {
            quantity = nil
        }
    }
}

struct FlexString: Decodable {
    var value: String

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let text = try? container.decode(String.self) {
            value = text
            return
        }
        if let number = try? container.decode(Int.self) {
            value = String(number)
            return
        }
        if let number = try? container.decode(Double.self) {
            value = String(Int(number))
            return
        }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Expected a string id")
    }
}

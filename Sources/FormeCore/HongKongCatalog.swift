import Foundation

struct HKProduct: Sendable {
    var productCode: String
    var name: String
    var sex: String
    var sexEnglish: String
    var gender: String
    var price: Double
    var originPrice: Double?
    var imagePath: String?
    var rating: Double?
    var inStock: Bool
}

struct HongKongClient: Sendable {
    var http: HTTPClient

    func listing(query: String, language: String, page: Int = 1) async -> (items: [HKProduct], reached: Bool) {
        guard let url = URL(string: "https://d.uniqlo.com.hk/h/search/products/by-description") else {
            return ([], false)
        }
        var request = FormeHTTP.request(url: url, clientID: nil, timeout: 12)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(language, forHTTPHeaderField: "langcode")
        request.setValue("https://m.uniqlo.com.hk", forHTTPHeaderField: "Origin")
        let body: [String: Any] = [
            "description": query,
            "rank": "overall",
            "belongTo": "h5",
            "pageInfo": ["page": max(1, page), "pageSize": 12],
            "specialFlag": "Y",
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        do {
            let data = try await http.data(request)
            return (HongKongParser.listings(from: data), true)
        } catch {
            return ([], false)
        }
    }

    func offers(
        product: HKProduct,
        language: String,
        slot: GarmentSlot,
        size: SizeProfile,
        shoeLabels: ShoeSystem,
        department: Department
    ) async -> [Offer] {
        guard let url = URL(string: "https://d.uniqlo.com.hk/h/product/detail") else { return [] }
        var request = FormeHTTP.request(url: url, clientID: nil, timeout: 12)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(language, forHTTPHeaderField: "langcode")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["productCode": product.productCode])
        do {
            let data = try await http.data(request)
            return HongKongParser.offers(
                detail: data,
                product: product,
                language: language,
                slot: slot,
                size: size,
                shoeLabels: shoeLabels,
                department: department
            )
        } catch {
            return []
        }
    }

    /// Nil when the store did not answer. An empty list means the product parsed and nothing is for sale.
    func live(
        product: HKProduct,
        language: String,
        slot: GarmentSlot,
        size: SizeProfile,
        shoeLabels: ShoeSystem,
        department: Department
    ) async -> [Offer]? {
        guard let url = URL(string: "https://d.uniqlo.com.hk/h/product/detail") else { return nil }
        var request = FormeHTTP.request(url: url, clientID: nil, timeout: 12)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(language, forHTTPHeaderField: "langcode")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["productCode": product.productCode])
        do {
            let data = try await http.data(request)
            guard HongKongParser.answered(data) else { return nil }
            return HongKongParser.offers(
                detail: data,
                product: product,
                language: language,
                slot: slot,
                size: size,
                shoeLabels: shoeLabels,
                department: department,
                savedPiece: true
            )
        } catch {
            return nil
        }
    }
}

enum HongKongParser {
    static func listings(from data: Data) -> [HKProduct] {
        guard let root = jsonObject(data),
              (root["success"] as? Bool) != false,
              let resp = (root["resp"] as? [[String: Any]])?.first,
              let list = resp["productList"] as? [[String: Any]] else { return [] }
        return list.compactMap { item in
            guard let code = string(item["productCode"]), !code.isEmpty else { return nil }
            let name = string(item["name"]) ?? string(item["productName"]) ?? ""
            guard !name.isEmpty else { return nil }
            let price = number(item["minPrice"]) ?? number(item["originPrice"]) ?? 0
            let origin = number(item["originPrice"])
            return HKProduct(
                productCode: code,
                name: name,
                sex: string(item["sex"]) ?? "",
                sexEnglish: string(item["sex4enGB"]) ?? "",
                gender: string(item["gender"]) ?? "",
                price: price,
                originPrice: origin,
                imagePath: string(item["mainPic"]),
                rating: number(item["score"]),
                inStock: (string(item["stock"]) ?? "Y").uppercased() != "N"
            )
        }
    }

    static func answered(_ data: Data) -> Bool {
        guard let root = jsonObject(data), (root["success"] as? Bool) != false else { return false }
        return root["resp"] != nil
    }

    static func offers(
        detail data: Data,
        product: HKProduct,
        language: String,
        slot: GarmentSlot,
        size: SizeProfile,
        shoeLabels: ShoeSystem,
        department: Department,
        savedPiece: Bool = false
    ) -> [Offer] {
        if !savedPiece {
            guard accepts(sex: product.sex, english: product.sexEnglish, gender: product.gender, department: department) else { return [] }
        }
        guard TitleGate.allows(product.name, spec: SlotSpec(slot: slot, title: slot.title, queries: [], include: [], exclude: StyleEngine.excludes(for: slot), required: true)) else {
            return []
        }
        guard let root = jsonObject(data),
              let item = (root["resp"] as? [[String: Any]])?.first else { return [] }
        let rows = (item["spuInfo"] as? [String: Any])?["rows"] as? [[String: Any]] ?? []
        let stocks = ((item["stockInfo"] as? [String: Any])?["skuStocks"] as? [String: Any]) ?? [:]
        let pageLanguage = language == "en_GB" ? "en_GB" : "zh_HK"
        var components = URLComponents()
        components.scheme = "https"
        components.host = "m.uniqlo.com.hk"
        components.path = "/\(pageLanguage)/product"
        components.queryItems = [URLQueryItem(name: "pid", value: product.productCode)]
        guard let page = components.url.flatMap(WebLink.page) else { return [] }
        let image = imageURL(product.imagePath)
        var offers: [Offer] = []
        for row in rows {
            guard (string(row["enabledFlag"]) ?? "Y").uppercased() == "Y" else { continue }
            let keys = ["productId", "skuId", "skuCode", "productCode", "sku"].compactMap { string(row[$0]) }
            guard let fallbackSKU = keys.first else { continue }
            var sku = fallbackSKU
            var reading: CountedStock?
            for key in keys {
                if let found = counted(stocks[key]) {
                    reading = found
                    sku = key
                    break
                }
            }
            if reading == nil {
                reading = counted(present(row["stock"], row["stockNum"], row["quantity"], row["availableStock"]))
            }
            let low: Bool
            switch reading {
            case .count(let amount):
                guard amount > 0 else { continue }
                low = amount <= 3
            case .available:
                low = false
            case .none:
                continue
            }
            let sizeName = string(row["sizeText"]) ?? string(row["size"]) ?? ""
            if !savedPiece {
                guard SizeMatch.matches(label: sizeName, slot: slot, size: size, shoeLabels: shoeLabels) else { continue }
            }
            let price = number(row["varyPrice"]) ?? number(row["price"]) ?? product.price
            guard price > 0 else { continue }
            let listed = number(row["price"]) ?? product.originPrice ?? price
            let compare = listed > price + 0.009 ? listed : nil
            let colorName = string(row["style"]) ?? string(row["styleText"]) ?? ""
            offers.append(Offer(
                id: "Uniqlo|\(product.productCode)|\(sku)",
                productID: product.productCode,
                title: product.name,
                brand: "Uniqlo",
                slot: slot,
                colorName: colorName,
                colorFamily: ColorFamily.detect(colorName),
                sizeLabel: sizeName,
                price: price,
                compareAt: compare,
                currency: "HKD",
                imageURL: image,
                productURL: page,
                lowStock: low,
                rating: product.rating
            ))
        }
        return offers
    }

    static func accepts(sex: String, english: String, gender: String = "", department: Department) -> Bool {
        let blob = (sex + " " + english + " " + gender).uppercased()
        let label = sex + gender
        if blob.contains("KID") || blob.contains("BABY") || blob.contains("BOY") || blob.contains("GIRL")
            || blob.contains("INFANT") || blob.contains("TODDLER")
            || label.contains("童") || label.contains("嬰") || label.contains("婴") || label.contains("幼")
            || label.contains("男孩") || label.contains("女孩") || label.contains("孩") {
            return false
        }
        let chineseWomen = label.contains("女")
        let chineseMen = label.contains("男")
        let womenWord = blob.contains("WOMEN")
        let menWord = blob.replacingOccurrences(of: "WOMEN", with: " ").contains("MEN")
        let unisexWord = blob.contains("UNISEX") || sex.contains("通用") || sex.contains("中性")
        let mentionsWomen = womenWord || chineseWomen
        let mentionsMen = menWord || chineseMen
        // 男女裝 names both departments. A bare UNISEX label does too. UNISEX plus 男裝 stays men's.
        let shared = (chineseMen && chineseWomen) || (unisexWord && mentionsMen == mentionsWomen)
        switch department {
        case .all:
            return true
        case .mens:
            return shared || (mentionsMen && !mentionsWomen)
        case .womens:
            return shared || (mentionsWomen && !mentionsMen)
        }
    }

    private static func imageURL(_ path: String?) -> URL? {
        guard let path, !path.isEmpty else { return nil }
        if path.hasPrefix("https://") || path.hasPrefix("//") { return WebLink.image(path) }
        let suffix = path.hasPrefix("/") ? path : "/" + path
        return WebLink.image(suffix, domain: "www.uniqlo.com.hk")
    }

    private static func jsonObject(_ data: Data) -> [String: Any]? {
        try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    private static func string(_ value: Any?) -> String? {
        guard let value, !(value is NSNull) else { return nil }
        let text = String(describing: value).trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }

    private enum CountedStock {
        case count(Double)
        case available
    }

    /// JSON null is an absent field, so the next stock field can still hold the count.
    private static func present(_ values: Any?...) -> Any? {
        for value in values {
            guard let value, !(value is NSNull) else { continue }
            return value
        }
        return nil
    }

    /// A number is a count. Y means the size is for sale and the store did not publish a count.
    private static func counted(_ value: Any?) -> CountedStock? {
        guard let value, !(value is NSNull) else { return nil }
        if let dict = value as? [String: Any] {
            return counted(present(dict["quantity"], dict["qty"], dict["stock"], dict["available"], dict["amount"]))
        }
        if let amount = number(value) {
            if value is String, string(value)?.uppercased() == "Y" { return .available }
            return .count(amount)
        }
        guard let text = string(value)?.uppercased() else { return nil }
        if ["Y", "YES", "TRUE", "IN_STOCK", "AVAILABLE", "有", "有貨", "有货"].contains(text) { return .available }
        if ["N", "NO", "FALSE", "STOCK_OUT", "SOLD_OUT", "無", "无", "售罄"].contains(text) { return .count(0) }
        return nil
    }

    private static func number(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        if let text = value as? String { return Double(text) }
        return nil
    }
}

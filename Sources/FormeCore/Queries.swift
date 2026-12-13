import Foundation

enum Queries {
    static let oxford = "oxford shirt"
    static let dressShirt = "dress shirt"
    static let tee = "crew neck t-shirt"
    static let linen = "linen shirt"
    static let oversizedTee = "oversized t-shirt"
    static let polo = "polo shirt"
    static let knit = "knit sweater"
    static let blouse = "blouse"
    static let chino = "chino pants"
    static let wide = "wide pants"
    static let trousers = "pleated pants"
    static let jeans = "jeans"
    static let shorts = "shorts"
    static let jogger = "jogger pants"
    static let skirt = "skirt"
    static let dress = "dress"
    static let blazer = "blazer"
    static let jacket = "jacket"
    static let cardigan = "cardigan"
    static let coat = "coat"
    static let overshirt = "overshirt"
    static let sneakers = "sneakers"
    static let leather = "leather shoes"
    static let sandals = "sandals"
    static let boots = "boots"
    static let belt = "belt"
    static let socks = "socks"
    static let cap = "cap"
    static let bag = "bag"
    static let scarf = "scarf"
    static let sportTee = "sports t-shirt"
    static let windbreaker = "windbreaker"

    static func localized(_ english: String, language: String) -> String {
        let code = language.lowercased().split { $0 == "_" || $0 == "-" }.first.map(String.init) ?? language.lowercased()
        return table[code]?[english] ?? english
    }

    private static let table: [String: [String: String]] = [
        "zh": [
            oxford: "牛津襯衫", dressShirt: "恤衫", tee: "圓領T恤",
            linen: "麻質襯衫", oversizedTee: "寬鬆T恤", polo: "polo衫",
            knit: "針織毛衣", blouse: "上衣", chino: "斜紋褲", wide: "寬褲",
            trousers: "西裝褲", jeans: "牛仔褲", shorts: "短褲", jogger: "束腳褲",
            skirt: "半裙", dress: "連身裙", blazer: "西裝外套", jacket: "外套",
            cardigan: "開襟衫", coat: "大衣", overshirt: "襯衫外套", sneakers: "運動鞋",
            leather: "皮鞋", sandals: "涼鞋", boots: "靴子", belt: "皮帶",
            socks: "襪子", cap: "帽子", bag: "袋子", scarf: "圍巾",
            sportTee: "運動T恤", windbreaker: "風衣",
        ],
        "ja": [
            oxford: "オックスフォードシャツ", dressShirt: "ドレスシャツ", tee: "クルーネックTシャツ",
            linen: "リネンシャツ", oversizedTee: "オーバーサイズTシャツ", polo: "ポロシャツ",
            knit: "ニットセーター", blouse: "ブラウス", chino: "チノパン", wide: "ワイドパンツ",
            trousers: "タックパンツ", jeans: "ジーンズ", shorts: "ショートパンツ", jogger: "ジョガーパンツ",
            skirt: "スカート", dress: "ワンピース", blazer: "テーラードジャケット", jacket: "ジャケット",
            cardigan: "カーディガン", coat: "コート", overshirt: "シャツジャケット", sneakers: "スニーカー",
            leather: "レザーシューズ", sandals: "サンダル", boots: "ブーツ", belt: "ベルト",
            socks: "ソックス", cap: "キャップ", bag: "バッグ", scarf: "マフラー",
            sportTee: "スポーツTシャツ", windbreaker: "ウィンドブレーカー",
        ],
        "ko": [
            oxford: "옥스퍼드 셔츠", dressShirt: "드레스 셔츠", tee: "크루넥 티셔츠",
            linen: "린넨 셔츠", oversizedTee: "오버사이즈 티셔츠", polo: "폴로 셔츠",
            knit: "니트 스웨터", blouse: "블라우스", chino: "치노 팬츠", wide: "와이드 팬츠",
            trousers: "플리츠 팬츠", jeans: "청바지", shorts: "반바지", jogger: "조거 팬츠",
            skirt: "스커트", dress: "원피스", blazer: "블레이저", jacket: "재킷",
            cardigan: "가디건", coat: "코트", overshirt: "오버셔츠", sneakers: "스니커즈",
            leather: "가죽 구두", sandals: "샌들", boots: "부츠", belt: "벨트",
            socks: "양말", cap: "캡", bag: "가방", scarf: "스카프",
            sportTee: "스포츠 티셔츠", windbreaker: "윈드브레이커",
        ],
        "fr": [
            oxford: "chemise oxford", dressShirt: "chemise", tee: "t-shirt col rond",
            linen: "chemise en lin", oversizedTee: "t-shirt oversize", polo: "polo",
            knit: "pull", blouse: "blouse", chino: "pantalon chino", wide: "pantalon large",
            trousers: "pantalon plissé", jeans: "jean", shorts: "short", jogger: "pantalon de jogging",
            skirt: "jupe", dress: "robe", blazer: "blazer", jacket: "veste",
            cardigan: "cardigan", coat: "manteau", overshirt: "surchemise", sneakers: "baskets",
            leather: "chaussures en cuir", sandals: "sandales", boots: "bottes", belt: "ceinture",
            socks: "chaussettes", cap: "casquette", bag: "sac", scarf: "écharpe",
            sportTee: "t-shirt de sport", windbreaker: "coupe-vent",
        ],
        "de": [
            oxford: "oxfordhemd", dressShirt: "hemd", tee: "t-shirt",
            linen: "leinenhemd", oversizedTee: "oversized t-shirt", polo: "poloshirt",
            knit: "strickpullover", blouse: "bluse", chino: "chinohose", wide: "weite hose",
            trousers: "bundfaltenhose", jeans: "jeans", shorts: "shorts", jogger: "jogger",
            skirt: "rock", dress: "kleid", blazer: "blazer", jacket: "jacke",
            cardigan: "strickjacke", coat: "mantel", overshirt: "overshirt", sneakers: "sneaker",
            leather: "lederschuhe", sandals: "sandalen", boots: "stiefel", belt: "gürtel",
            socks: "socken", cap: "cap", bag: "tasche", scarf: "schal",
            sportTee: "sportshirt", windbreaker: "windbreaker",
        ],
    ]
}

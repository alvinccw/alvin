import Foundation
import FormeCore

enum LanguageChoice: String, CaseIterable, Identifiable {
    case english = "en"
    case traditional = "zh-Hant"
    case simplified = "zh-Hans"
    case japanese = "ja"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .english: "English"
        case .traditional: "繁體中文"
        case .simplified: "简体中文"
        case .japanese: "日本語"
        }
    }

    static func preferred() -> String {
        Speech.phoneLanguage()
    }

    static func suggestedMarket() -> String {
        let region = Locale.current.region?.identifier.lowercased() ?? ""
        if region == "gb" { return "uk" }
        if Markets.all.contains(where: { $0.id == region }) { return region }
        return "sg"
    }
}

enum L10n {
    static func text(_ english: String, _ language: String) -> String {
        if language.isEmpty || language.hasPrefix("en") { return english }
        let known = Speech.phrase(english, language)
        if known != english { return known }
        let code = language.lowercased()
        let bucket: String
        if code.hasPrefix("zh-hans") || code.hasPrefix("zh-cn") {
            bucket = "zh-Hans"
        } else if code.hasPrefix("zh") {
            bucket = "zh-Hant"
        } else if code.hasPrefix("ja") {
            bucket = "ja"
        } else {
            return english
        }
        return table[bucket]?[english] ?? english
    }
}

private let table: [String: [String: String]] = [
    "zh-Hant": [
        "Today": "今天",
        "Hunt": "搜尋",
        "Saved": "已儲存",
        "You": "你",
        "Good morning": "早安",
        "Good afternoon": "午安",
        "Good evening": "晚安",
        "Another combination": "另一套",
        "Save": "儲存",
        "Saved look": "已儲存",
        "Find my outfit": "找我的一套",
        "Pick what today is for. Forme will find a full outfit in your size, in stock, at the best price it can check.": "選今天要去哪裡。Forme 會找一套你的尺碼、有貨、價錢盡量低的衣服。",
        "Checking what's in stock in your size.": "正在查你的尺碼有沒有貨。",
        "Checking stock.": "正在查庫存。",
        "Buy": "購買",
        "Swap": "換一件",
        "How this set looks": "這套穿起來",
        "Colors in this set": "這套的顏色",
        "Lowest": "最低",
        "Other pieces in your size.": "其他你的尺碼有貨的選擇。",
        "Delete": "刪除",
        "Occasions": "場合",
        "Size": "尺碼",
        "Done": "完成",
        "Clear": "清除",
        "Set": "套裝",
        "Why this fit": "為什麼是這個尺碼",
        "Cheaper somewhere else?": "其他店會不會更平？",
        "These open a search for the same kind of clothes. A price is counted above only when your size is in stock.": "這些會打開同樣衣服的搜尋。上面的價錢只計算你的尺碼有貨的商品。",
        "Within the": "在預算",
        "budget.": "之內。",
        "over the": "超出",
        "off the full price.": "比原價少。",
        "In stock": "有貨",
        "Only a few left": "只剩幾件",
        "One piece, in your size, in stock. Sorted by the same choice as Today.": "單件，你的尺碼，有貨。排序跟「今天」一樣。",
        "Oxford shirt, wide pants, linen": "牛津襯衫、寬褲、麻質",
        "Searching": "搜尋中",
        "Search": "搜尋",
        "Nothing in your size came back in stock for that search.": "這個搜尋沒有你的尺碼的現貨。",
        "Outfits you keep show up here, with the price they had when you saved them.": "你儲存的套裝會在這裡，價錢是儲存當時的價錢。",
        "pieces": "件",
        "A stylist for people who don't want to shop.": "給不想逛店的人用的造型師。",
        "Tell it your size and what you actually wear. It brings back a full outfit that is in stock, in that size, at the lowest price it can verify.": "告訴它你的尺碼和你平時穿什麼。它會找回一套有貨、是那個尺碼、而且它核對過的最低價錢。",
        "Start": "開始",
        "Continue": "繼續",
        "Back": "返回",
        "Who is this for?": "這套衣服是給誰的？",
        "Name, if you want": "名字，可不填",
        "Optional": "可不填",
        "Name": "名字",
        "Clothes": "衣服",
        "The shoe size you type is": "你輸入的鞋碼是",
        "Shoe size is": "鞋碼是",
        "How you're built": "你的身形",
        "Used the way a shop size chart is. You can replace the estimate with a size you already know.": "算法跟商店尺碼表一樣。如果你已經知道自己穿什麼碼，可以用那個取代估算。",
        "Units": "單位",
        "Height": "身高",
        "Weight": "體重",
        "Shoe": "鞋",
        "Top size you already wear": "你已經在穿的上衣尺碼",
        "Leave blank to estimate": "留空就用估算",
        "Blank uses the estimate": "留空就用估算",
        "I know my waist": "我知道腰圍",
        "Waist": "腰圍",
        "Fit and style": "剪裁和風格",
        "The first style you pick leads. Pick up to three.": "第一個風格會帶頭。最多選三個。",
        "Fit": "剪裁",
        "Style": "風格",
        "Color": "顏色",
        "Love is optional. Avoid is honored, except we always keep a neutral so an outfit can still exist.": "喜歡的顏色可以不選。不穿的顏色會避開，但一定留一個中性色，套裝才組得成。",
        "Colors you like": "你喜歡的顏色",
        "Colors you won't wear": "你不會穿的顏色",
        "Where and what for": "在哪裡、做什麼",
        "You get dressed for": "你穿衣服是為了",
        "Weather": "天氣",
        "Shop in": "在哪裡買",
        "Language": "語言",
        "Budget for one outfit": "一套衣服的預算",
        "Outfit budget": "一套的預算",
        "Save and find an outfit": "儲存並找一套",
        "Clear my details": "清除我的資料",
        "Women's": "女裝",
        "Men's": "男裝",
        "Both": "都要",
        "Women's sizing": "女裝鞋碼",
        "Men's sizing": "男裝鞋碼",
        "Slim": "修身",
        "Regular": "合身",
        "Relaxed": "寬鬆",
        "Oversized": "超寬鬆",
        "Closer to the body.": "貼身一點。",
        "What a size chart calls normal.": "尺碼表說的正常版。",
        "A little air in the cut.": "剪裁留一點空間。",
        "Sized up on purpose.": "故意大一碼。",
        "Quiet": "安靜",
        "Classic": "經典",
        "Street": "街頭",
        "Smart": "俐落",
        "Coastal": "海邊",
        "Athletic": "運動",
        "Soft": "柔軟",
        "Workwear": "工作服",
        "Clean lines, almost no logo.": "線條乾淨，幾乎沒有標誌。",
        "Oxford, chinos, a proper shoe.": "牛津襯衫、斜紋褲、一雙正式的鞋。",
        "Oversized, wide, sneakers.": "寬大、闊褲、運動鞋。",
        "Tailored enough for a meeting.": "見客戶也夠整齊。",
        "Linen, shorts, sandals.": "麻質、短褲、涼鞋。",
        "Clothes you can move in.": "可以活動的衣服。",
        "Knits, ease, nothing stiff.": "針織、鬆一點、不要硬。",
        "Denim, chore coats, boots.": "牛仔、工作外套、靴子。",
        "Hot": "熱",
        "Mild": "舒適",
        "Cold": "冷",
        "It changes": "會變",
        "Every day": "每天",
        "Work": "上班",
        "Date": "約會",
        "Weekend": "週末",
        "Travel": "旅行",
        "Evening": "晚上",
        "Workout": "運動",
        "Best match": "最合適",
        "Lowest price": "最低價",
        "On sale": "減價",
        "Black": "黑色",
        "White": "白色",
        "Gray": "灰色",
        "Navy": "藏青",
        "Beige": "米色",
        "Brown": "棕色",
        "Blue": "藍色",
        "Green": "綠色",
        "Red": "紅色",
        "Pink": "粉色",
        "Yellow": "黃色",
        "Purple": "紫色",
        "Orange": "橙色",
        "Uniqlo Hong Kong, priced in Hong Kong dollars. Zalora, H&M, and Zara stay one tap away.": "Uniqlo 香港，以港幣計價。Zalora、H&M、Zara 按一下就到。",
        "Uniqlo, GU, Allbirds, Outdoor Voices, Cotopaxi, Pangaia, and other shops that publish stock.": "Uniqlo、GU、Allbirds、Outdoor Voices、Cotopaxi、Pangaia，以及其他有公布庫存的店。",
        "English catalog, and the closest live one to Hong Kong.": "英文目錄，也是離香港最近、查得到庫存的店。",
        "Prices from": "價錢取自",
    ],
    "zh-Hans": [
        "Today": "今天",
        "Hunt": "搜索",
        "Saved": "已保存",
        "You": "你",
        "Good morning": "早安",
        "Good afternoon": "午安",
        "Good evening": "晚安",
        "Another combination": "另一套",
        "Save": "保存",
        "Find my outfit": "找我的一套",
        "Buy": "购买",
        "Swap": "换一件",
        "How this set looks": "这套穿起来",
        "Colors in this set": "这套的颜色",
        "Lowest": "最低",
        "Other pieces in your size.": "其他你的尺码有货的选择。",
        "Delete": "删除",
        "Occasions": "场合",
        "Size": "尺码",
        "Done": "完成",
        "Clear": "清除",
        "Set": "套装",
        "Language": "语言",
        "Shop in": "在哪里买",
        "Search": "搜索",
        "Start": "开始",
        "Continue": "继续",
        "Women's": "女装",
        "Men's": "男装",
        "Both": "都要",
        "Best match": "最合适",
        "Lowest price": "最低价",
        "On sale": "打折",
        "Black": "黑色", "White": "白色", "Gray": "灰色", "Navy": "藏青", "Beige": "米色", "Brown": "棕色",
        "Blue": "蓝色", "Green": "绿色", "Red": "红色", "Pink": "粉色", "Yellow": "黄色", "Purple": "紫色", "Orange": "橙色",
    ],
    "ja": [
        "Today": "今日",
        "Hunt": "探す",
        "Saved": "保存",
        "You": "あなた",
        "Good morning": "おはよう",
        "Good afternoon": "こんにちは",
        "Good evening": "こんばんは",
        "Another combination": "別の組み合わせ",
        "Save": "保存",
        "Find my outfit": "コーデを探す",
        "Buy": "買う",
        "Swap": "入れ替え",
        "How this set looks": "このセットの見た目",
        "Colors in this set": "このセットの色",
        "Lowest": "最安",
        "Other pieces in your size.": "あなたのサイズで在庫がある別の一着。",
        "Delete": "削除",
        "Occasions": "場面",
        "Size": "サイズ",
        "Done": "完了",
        "Clear": "消す",
        "Set": "セット",
        "Language": "言語",
        "Shop in": "買う国",
        "Search": "検索",
        "Start": "はじめる",
        "Continue": "次へ",
        "Women's": "ウィメンズ",
        "Men's": "メンズ",
        "Both": "両方",
        "Best match": "いちばん合う",
        "Lowest price": "最安",
        "On sale": "セール",
        "Black": "ブラック", "White": "ホワイト", "Gray": "グレー", "Navy": "ネイビー", "Beige": "ベージュ", "Brown": "ブラウン",
        "Blue": "ブルー", "Green": "グリーン", "Red": "レッド", "Pink": "ピンク", "Yellow": "イエロー", "Purple": "パープル", "Orange": "オレンジ",
    ],
]

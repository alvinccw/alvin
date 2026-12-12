import SwiftUI
import FormeCore

struct YouView: View {
    var model: AppModel
    @State private var draft: ShopperProfile
    @State private var metric = true
    @State private var knownTop: String
    @State private var knowsWaist: Bool
    @State private var waist: Int

    init(model: AppModel) {
        self.model = model
        var profile = model.profile ?? .sample
        if profile.languageCode == nil { profile.languageCode = model.languageCode }
        _draft = State(initialValue: profile)
        _knownTop = State(initialValue: profile.knownTopSize ?? "")
        _knowsWaist = State(initialValue: profile.knownWaistInch != nil)
        _waist = State(initialValue: profile.knownWaistInch ?? 32)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(L10n.text("You", model.languageCode))
                        .font(FormeFont.display(36))
                    SectionLabel(text: L10n.text("Language", model.languageCode))
                    ChoiceGrid(items: Array(LanguageChoice.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0.rawValue == model.languageCode }) { item in
                        draft.languageCode = item.rawValue
                        model.setLanguage(item.rawValue)
                    }
                    Text(FitEngine.make(current).summary)
                        .font(FormeFont.sans(16))
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .formeCard()
                    ForEach(FitEngine.make(current).notes, id: \.self) { note in
                        Text(note).font(FormeFont.sans(14)).foregroundStyle(FormeColor.muted)
                    }

                    FieldBlock(title: "Name", text: $draft.name, prompt: "Optional")
                    SectionLabel(text: "Clothes")
                    ChoiceGrid(items: Array(Department.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0 == draft.department }) { draft.department = $0 }
                    SectionLabel(text: "Shoe size is")
                    ChoiceGrid(items: Array(ShoeFit.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0 == draft.shoeFit }) { draft.shoeFit = $0 }

                    Picker("Units", selection: $metric) {
                        Text("cm, kg").tag(true)
                        Text("ft, lb").tag(false)
                    }
                    .pickerStyle(.segmented)
                    StepperRow(title: "Height", value: heightText, minus: { nudgeHeight(-1) }, plus: { nudgeHeight(1) })
                    StepperRow(title: "Weight", value: weightText, minus: { nudgeWeight(-1) }, plus: { nudgeWeight(1) })
                    StepperRow(title: "Shoe", value: "\(Format.sizeNumber(draft.shoeSize)) \(draft.shoeSystem.title)", minus: { nudgeShoe(-1) }, plus: { nudgeShoe(1) })
                    ChoiceGrid(items: Array(ShoeSystem.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0 == draft.shoeSystem }) { item in
                        draft.shoeSystem = item
                        draft.shoeSize = min(max(draft.shoeSize, item.range.lowerBound), item.range.upperBound)
                    }
                    FieldBlock(title: "Top size you already wear", text: $knownTop, prompt: "Blank uses the estimate")
                    Toggle(isOn: $knowsWaist) { Text("I know my waist").font(FormeFont.sans(16)) }
                        .tint(FormeColor.accent)
                    if knowsWaist {
                        StepperRow(title: "Waist", value: "\(waist) in", minus: { waist = max(22, waist - 1) }, plus: { waist = min(48, waist + 1) })
                    }

                    SectionLabel(text: "Fit")
                    ChoiceGrid(items: Array(FitPreference.allCases), title: { $0.title }, detail: { $0.detail }, isSelected: { $0 == draft.fit }) { draft.fit = $0 }
                    SectionLabel(text: "Style")
                    ChoiceGrid(items: Array(StyleID.allCases), title: { $0.title }, detail: { $0.detail }, isSelected: { draft.styles.contains($0) }) { item in
                        if let index = draft.styles.firstIndex(of: item) {
                            if draft.styles.count > 1 { draft.styles.remove(at: index) }
                        } else if draft.styles.count < 3 {
                            draft.styles.append(item)
                        }
                    }
                    SectionLabel(text: "Colors you like")
                    ChoiceGrid(items: Array(ColorFamily.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { draft.lovedColors.contains($0) }) { item in
                        var loved = draft.lovedColors
                        var avoided = draft.avoidedColors
                        toggle(&loved, item, other: &avoided)
                        draft.lovedColors = loved
                        draft.avoidedColors = avoided
                    }
                    SectionLabel(text: "Colors you won't wear")
                    ChoiceGrid(items: Array(ColorFamily.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { draft.avoidedColors.contains($0) }) { item in
                        var loved = draft.lovedColors
                        var avoided = draft.avoidedColors
                        toggle(&avoided, item, other: &loved)
                        draft.lovedColors = loved
                        draft.avoidedColors = avoided
                    }
                    SectionLabel(text: "Occasions")
                    ChoiceGrid(items: Array(Occasion.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { draft.occasions.contains($0) }) { item in
                        if let index = draft.occasions.firstIndex(of: item) {
                            if draft.occasions.count > 1 { draft.occasions.remove(at: index) }
                        } else {
                            draft.occasions.append(item)
                        }
                    }
                    SectionLabel(text: "Weather")
                    ChoiceGrid(items: Array(Climate.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0 == draft.climate }) { draft.climate = $0 }
                    SectionLabel(text: L10n.text("Shop in", model.languageCode))
                    ChoiceGrid(items: Markets.all, title: { "\(Markets.displayName($0, language: model.languageCode)) · \(Format.symbol(for: $0.currency))" }, detail: { $0.id == draft.marketID ? L10n.text($0.detail, model.languageCode) : nil }, isSelected: { $0.id == draft.marketID }) { item in
                        draft.budget = Markets.convertedBudget(draft.budget, from: draft.marketID, to: item.id)
                        draft.marketID = item.id
                    }
                    StepperRow(
                        title: L10n.text("Outfit budget", model.languageCode),
                        value: Format.money(draft.budget, Markets.market(id: draft.marketID).currency),
                        minus: { nudgeBudget(-1) },
                        plus: { nudgeBudget(1) }
                    )
                    Text(L10n.text(Markets.market(id: draft.marketID).detail, model.languageCode))
                        .font(FormeFont.sans(14))
                        .foregroundStyle(FormeColor.muted)

                    PrimaryButton(title: L10n.text("Save and find an outfit", model.languageCode)) {
                        let profile = current
                        model.updateProfile(profile)
                        model.occasion = profile.occasions.first ?? model.occasion
                        Task { await model.dress(excluding: []) }
                    }
                    Button("Clear my details", role: .destructive) { model.reset() }
                        .font(FormeFont.sans(15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
                .padding(22)
            }
            .background(FormeColor.paper)
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var current: ShopperProfile {
        var copy = draft
        let top = knownTop.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.knownTopSize = top.isEmpty ? nil : top
        copy.knownWaistInch = knowsWaist ? waist : nil
        return copy
    }

    private var heightText: String {
        if metric { return "\(Int(draft.heightCM.rounded())) cm" }
        let parts = BodyUnits.feetAndInches(centimeters: draft.heightCM)
        return "\(parts.feet) ft \(parts.inches) in"
    }

    private var weightText: String {
        if metric { return String(format: "%g kg", (draft.weightKG * 2).rounded() / 2) }
        return "\(Int(BodyUnits.pounds(kilograms: draft.weightKG).rounded())) lb"
    }

    private func nudgeHeight(_ direction: Double) {
        let delta = metric ? direction : direction * 2.54
        draft.heightCM = clampStep(draft.heightCM, range: 140...210, delta: delta)
    }

    private func nudgeWeight(_ direction: Double) {
        let delta = metric ? direction * 0.5 : direction * 0.45359237
        draft.weightKG = clampStep(draft.weightKG, range: 40...180, delta: delta)
    }

    private func nudgeShoe(_ direction: Double) {
        draft.shoeSize = clampStep(draft.shoeSize, range: draft.shoeSystem.range, delta: direction * draft.shoeSystem.step)
    }

    private func nudgeBudget(_ direction: Double) {
        let market = Markets.market(id: draft.marketID)
        draft.budget = clampStep(draft.budget, range: market.budgetRange, delta: direction * market.budgetStep)
    }

    private func toggle(_ list: inout [ColorFamily], _ item: ColorFamily, other: inout [ColorFamily]) {
        if let index = list.firstIndex(of: item) {
            list.remove(at: index)
        } else {
            list.append(item)
            other.removeAll { $0 == item }
        }
    }
}

import SwiftUI
import FormeCore

struct YouView: View {
    var model: AppModel
    @State private var draft: ShopperProfile
    @State private var metric: Bool
    @State private var confirmingClear = false

    init(model: AppModel) {
        self.model = model
        var profile = model.profile ?? .sample
        if profile.languageCode == nil { profile.languageCode = model.languageCode }
        _draft = State(initialValue: profile)
        _metric = State(initialValue: profile.marketID != "us" && profile.marketID != "ca")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(t("You"))
                        .font(FormeFont.display(40))
                    SectionLabel(text: t("Language"))
                    ChoiceGrid(items: Array(LanguageChoice.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0.rawValue == model.languageCode }) { item in
                        draft.languageCode = item.rawValue
                        model.setLanguage(item.rawValue)
                    }
                    Text(FormeSize.line(current, language: model.languageCode))
                        .font(FormeFont.sans(16))
                        .foregroundStyle(FormeColor.muted)

                    FieldBlock(title: t("Name"), text: $draft.name, prompt: t("Optional"))
                    SectionLabel(text: t("Clothes"))
                    ChoiceGrid(items: Array(Department.allCases), title: { t($0.title) }, detail: { _ in nil }, isSelected: { $0 == draft.department }) { item in
                        let next = item.shoeFit(keeping: draft.shoeFit)
                        draft.shoeSize = FitEngine.keptFoot(draft.shoeSize, system: draft.shoeSystem, from: draft.shoeFit, to: next)
                        draft.department = item
                        draft.shoeFit = next
                    }
                    if draft.department == .all {
                        SectionLabel(text: t("Shoe size is"))
                        ChoiceGrid(items: Array(ShoeFit.allCases), title: { t($0.title) }, detail: { _ in nil }, isSelected: { $0 == draft.shoeFit }) { next in
                            draft.shoeSize = FitEngine.keptFoot(draft.shoeSize, system: draft.shoeSystem, from: draft.shoeFit, to: next)
                            draft.shoeFit = next
                        }
                    }

                    Picker(t("Units"), selection: $metric) {
                        Text("cm, kg").tag(true)
                        Text("ft, lb").tag(false)
                    }
                    .pickerStyle(.segmented)
                    StepperRow(title: t("Height"), value: heightText, minus: { nudgeHeight(-1) }, plus: { nudgeHeight(1) })
                    StepperRow(title: t("Weight"), value: weightText, minus: { nudgeWeight(-1) }, plus: { nudgeWeight(1) })
                    StepperRow(title: t("Shoe"), value: "\(Format.sizeNumber(draft.shoeSize)) \(draft.shoeSystem.title)", minus: { nudgeShoe(-1) }, plus: { nudgeShoe(1) })
                    ChoiceGrid(items: Array(ShoeSystem.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0 == draft.shoeSystem }) { item in
                        let fitScale = draft.department.shoeFit(keeping: draft.shoeFit)
                        draft.shoeSize = FitEngine.size(in: item, size: draft.shoeSize, from: draft.shoeSystem, fit: fitScale)
                        draft.shoeSystem = item
                    }

                    SectionLabel(text: t("Fit"))
                    ChoiceGrid(items: Array(FitPreference.allCases), title: { t($0.title) }, detail: { _ in nil }, isSelected: { $0 == draft.fit }) { draft.fit = $0 }
                    StyleMenu(language: model.languageCode, style: draft.styles.first ?? .classic) { draft.styles = [$0] }
                    ShopMenu(language: model.languageCode, marketID: draft.marketID) { item in
                        draft.shoeSize = FitEngine.size(in: item.shoeLabels, size: draft.shoeSize, from: draft.shoeSystem, fit: draft.department.shoeFit(keeping: draft.shoeFit))
                        draft.shoeSystem = item.shoeLabels
                        draft.budget = Markets.convertedBudget(draft.budget, from: draft.marketID, to: item.id)
                        draft.marketID = item.id
                    }
                    StepperRow(
                        title: t("Outfit budget"),
                        value: Format.money(draft.budget, Markets.market(id: draft.marketID).currency),
                        minus: { nudgeBudget(-1) },
                        plus: { nudgeBudget(1) }
                    )

                    PrimaryButton(title: t("Save and find an outfit")) {
                        let profile = current
                        model.updateProfile(profile)
                        let kept: [Occasion] = [.everyday, .work, .weekend, .date]
                        if !kept.contains(model.occasion) { model.occasion = .everyday }
                        model.page = 0
                        Task { await model.dress(excluding: []) }
                    }
                    Button(t("Clear my details"), role: .destructive) { confirmingClear = true }
                        .font(FormeFont.sans(15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .alert(t("Clear my details"), isPresented: $confirmingClear) {
                            Button(t("Clear my details"), role: .destructive) { model.reset() }
                            Button(t("Cancel"), role: .cancel) {}
                        } message: {
                            Text(t("This removes your size and saved outfits from this phone."))
                        }
                }
                .padding(22)
            }
            .background(FormeColor.paper)
            .scrollDismissesKeyboard(.interactively)
            .formeKeyboardDone(model.languageCode)
        }
    }

    private func t(_ english: String) -> String {
        L10n.text(english, model.languageCode)
    }

    private var current: ShopperProfile {
        var copy = draft
        copy.styles = [copy.styles.first ?? .classic]
        copy.lovedColors = []
        copy.avoidedColors = []
        copy.occasions = [.everyday, .work, .weekend, .date]
        copy.climate = ["hk", "sg", "my", "au"].contains(copy.marketID) ? .hot : .mild
        copy.shoeFit = copy.department.shoeFit(keeping: copy.shoeFit)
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
        draft.shoeSize = clampStep(draft.shoeSize, range: draft.shoeSystem.range(for: draft.shoeFit), delta: direction * draft.shoeSystem.step)
    }

    private func nudgeBudget(_ direction: Double) {
        let market = Markets.market(id: draft.marketID)
        draft.budget = clampStep(draft.budget, range: market.budgetRange, delta: direction * market.budgetStep)
    }
}

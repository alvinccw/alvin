import SwiftUI
import FormeCore

struct OnboardingView: View {
    var model: AppModel

    @State private var page = 0
    @State private var name = ""
    @State private var department: Department?
    @State private var shoeFit: ShoeFit = .mens
    @State private var metric: Bool
    @State private var heightCM = 170.0
    @State private var weightKG = 65.0
    @State private var shoeSize: Double
    @State private var shoeSystem: ShoeSystem
    @State private var fit: FitPreference = .regular
    @State private var style: StyleID = .classic
    @State private var language = LanguageChoice.preferred()
    @State private var marketID: String
    @State private var budget: Double

    init(model: AppModel) {
        self.model = model
        let market = Markets.market(id: LanguageChoice.suggestedMarket())
        _marketID = State(initialValue: market.id)
        _budget = State(initialValue: market.defaultBudget)
        _shoeSystem = State(initialValue: market.shoeLabels)
        let start: Double
        switch market.shoeLabels {
        case .eu: start = 42
        case .cm: start = 26
        case .uk: start = 8
        case .us: start = 9
        }
        _shoeSize = State(initialValue: start)
        _metric = State(initialValue: market.id != "us" && market.id != "ca")
    }

    private let lastPage = 2

    var body: some View {
        NavigationStack {
            content
                .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            progress
            if page > 0 {
                HStack {
                    Button {
                        page -= 1
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(t("Back"))
                    Spacer()
                    Text("\(page + 1) / \(lastPage + 1)")
                        .font(FormeFont.sans(13, weight: .semibold))
                        .foregroundStyle(FormeColor.muted)
                }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    pageContent
                        .id(page)
                        .transition(.opacity.combined(with: .offset(y: 8)))
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            .formeKeyboardDone(language)
            .animation(.spring(duration: 0.38, bounce: 0.05), value: page)
            PrimaryButton(title: page == lastPage ? t("Find my outfit") : (page == 0 ? t("Start") : t("Continue")), action: advance)
                .disabled(!canContinue)
                .opacity(canContinue ? 1 : 0.45)
                .padding(.horizontal, 22)
                .padding(.bottom, 16)
        }
        .background(FormeColor.paper.ignoresSafeArea())
        .animation(.spring(duration: 0.38, bounce: 0.05), value: page)
    }

    private var progress: some View {
        HStack(spacing: 6) {
            ForEach(0...lastPage, id: \.self) { index in
                Capsule()
                    .fill(index <= page ? FormeColor.ink : FormeColor.line)
                    .frame(height: 3)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .accessibilityLabel("Step \(page + 1) of \(lastPage + 1)")
    }

    @ViewBuilder
    private var pageContent: some View {
        switch page {
        case 0:
            welcome
        case 1:
            who
        default:
            shop
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Forme")
                .font(FormeFont.display(64))
                .padding(.top, 48)
            Text(t("A stylist for people who don't want to shop."))
                .font(FormeFont.display(28))
            Text(t("One outfit. Your size. In stock."))
                .font(FormeFont.sans(17))
                .foregroundStyle(FormeColor.muted)
            SectionLabel(text: t("Language"))
            ChoiceGrid(items: Array(LanguageChoice.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0.rawValue == language }) { item in
                language = item.rawValue
            }
        }
    }

    private var who: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(t("Who is this for?"))
                .font(FormeFont.display(34))
            FieldBlock(title: t("Name, if you want"), text: $name, prompt: t("Optional"))
            SectionLabel(text: t("Clothes"))
            ChoiceGrid(items: Array(Department.allCases), title: { t($0.title) }, detail: { _ in nil }, isSelected: { $0 == department }) { item in
                let next = item.shoeFit(keeping: shoeFit)
                shoeSize = FitEngine.keptFoot(shoeSize, system: shoeSystem, from: shoeFit, to: next)
                department = item
                shoeFit = next
            }
            if department == .all {
                SectionLabel(text: t("Shoe size is"))
                ChoiceGrid(items: Array(ShoeFit.allCases), title: { t($0.title) }, detail: { _ in nil }, isSelected: { $0 == shoeFit }) { next in
                    shoeSize = FitEngine.keptFoot(shoeSize, system: shoeSystem, from: shoeFit, to: next)
                    shoeFit = next
                }
            }
            Picker(t("Units"), selection: $metric) {
                Text("cm, kg").tag(true)
                Text("ft, lb").tag(false)
            }
            .pickerStyle(.segmented)
            StepperRow(title: t("Height"), value: heightText, minus: { nudgeHeight(-1) }, plus: { nudgeHeight(1) })
            StepperRow(title: t("Weight"), value: weightText, minus: { nudgeWeight(-1) }, plus: { nudgeWeight(1) })
            StepperRow(title: t("Shoe"), value: shoeText, minus: { nudgeShoe(-1) }, plus: { nudgeShoe(1) })
            ChoiceGrid(items: Array(ShoeSystem.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0 == shoeSystem }) { item in
                let fitScale = department?.shoeFit(keeping: shoeFit) ?? shoeFit
                shoeSize = FitEngine.size(in: item, size: shoeSize, from: shoeSystem, fit: fitScale)
                shoeSystem = item
            }
        }
        .padding(.top, 8)
    }

    private var shop: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(t("Style and budget"))
                .font(FormeFont.display(34))
            SectionLabel(text: t("Fit"))
            ChoiceGrid(items: Array(FitPreference.allCases), title: { t($0.title) }, detail: { _ in nil }, isSelected: { $0 == fit }) { fit = $0 }
            StyleMenu(language: language, style: style) { style = $0 }
            ShopMenu(language: language, marketID: marketID) { item in
                let fitScale = department?.shoeFit(keeping: shoeFit) ?? shoeFit
                shoeSize = FitEngine.size(in: item.shoeLabels, size: shoeSize, from: shoeSystem, fit: fitScale)
                shoeSystem = item.shoeLabels
                budget = Markets.convertedBudget(budget, from: marketID, to: item.id)
                marketID = item.id
            }
            StepperRow(
                title: t("Budget for one outfit"),
                value: Format.money(budget, Markets.market(id: marketID).currency),
                minus: { nudgeBudget(-1) },
                plus: { nudgeBudget(1) }
            )
            Text(draftSize)
                .font(FormeFont.sans(16))
                .foregroundStyle(FormeColor.muted)
        }
        .padding(.top, 8)
    }

    private var canContinue: Bool {
        let fit = department?.shoeFit(keeping: shoeFit) ?? shoeFit
        if page == 1 { return department != nil && shoeSystem.range(for: fit).contains(shoeSize) }
        return true
    }

    private func advance() {
        if page < lastPage {
            page += 1
        } else if let profile = makeProfile() {
            model.finishOnboarding(profile)
        }
    }

    private func makeProfile() -> ShopperProfile? {
        guard let department else { return nil }
        return ShopperProfile(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            department: department,
            heightCM: heightCM,
            weightKG: weightKG,
            shoeSize: shoeSize,
            shoeSystem: shoeSystem,
            shoeFit: department.shoeFit(keeping: shoeFit),
            fit: fit,
            styles: [style],
            lovedColors: [],
            avoidedColors: [],
            occasions: [.everyday, .work, .weekend, .date],
            budget: budget,
            climate: ["hk", "sg", "my", "au"].contains(marketID) ? .hot : .mild,
            marketID: marketID,
            languageCode: language
        )
    }

    private func t(_ english: String) -> String {
        L10n.text(english, language)
    }

    private var draftSize: String {
        guard let profile = makeProfile() else { return "" }
        return FormeSize.line(profile, language: language)
    }

    private var heightText: String {
        if metric { return "\(Int(heightCM.rounded())) cm" }
        let parts = BodyUnits.feetAndInches(centimeters: heightCM)
        return "\(parts.feet) ft \(parts.inches) in"
    }

    private var weightText: String {
        if metric { return String(format: "%g kg", (weightKG * 2).rounded() / 2) }
        return "\(Int(BodyUnits.pounds(kilograms: weightKG).rounded())) lb"
    }

    private var shoeText: String {
        "\(Format.sizeNumber(shoeSize)) \(shoeSystem.title)"
    }

    private func nudgeHeight(_ direction: Double) {
        if metric {
            heightCM = clampStep(heightCM, range: 140...210, delta: direction)
        } else {
            heightCM = clampStep(heightCM, range: 140...210, delta: direction * 2.54)
        }
    }

    private func nudgeWeight(_ direction: Double) {
        if metric {
            weightKG = clampStep(weightKG, range: 40...180, delta: direction * 0.5)
        } else {
            weightKG = clampStep(weightKG, range: 40...180, delta: direction * 0.45359237)
        }
    }

    private func nudgeShoe(_ direction: Double) {
        let fit = department?.shoeFit(keeping: shoeFit) ?? shoeFit
        shoeSize = clampStep(shoeSize, range: shoeSystem.range(for: fit), delta: direction * shoeSystem.step)
    }

    private func nudgeBudget(_ direction: Double) {
        let market = Markets.market(id: marketID)
        budget = clampStep(budget, range: market.budgetRange, delta: direction * market.budgetStep)
    }
}

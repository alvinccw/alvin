import SwiftUI
import FormeCore

struct OnboardingView: View {
    var model: AppModel

    @State private var page = 0
    @State private var name = ""
    @State private var department: Department?
    @State private var shoeFit: ShoeFit = .mens
    @State private var shoeFitTouched = false
    @State private var metric = true
    @State private var heightCM = 170.0
    @State private var weightKG = 65.0
    @State private var shoeSize = 9.0
    @State private var shoeSystem: ShoeSystem = .us
    @State private var fit: FitPreference = .regular
    @State private var styles: [StyleID] = [.classic]
    @State private var loved: [ColorFamily] = []
    @State private var avoided: [ColorFamily] = []
    @State private var occasions: [Occasion] = [.everyday]
    @State private var climate: Climate = .mild
    @State private var marketID = "sg"
    @State private var budget = Markets.market(id: "sg").defaultBudget
    @State private var knownTop = ""
    @State private var knowsWaist = false
    @State private var waist = 32

    private let lastPage = 5

    var body: some View {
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
                    .accessibilityLabel("Back")
                    Spacer()
                    Text("\(page + 1) of \(lastPage + 1)")
                        .font(FormeFont.sans(13, weight: .semibold))
                        .foregroundStyle(FormeColor.muted)
                }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    pageContent
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            PrimaryButton(title: page == lastPage ? "Find my outfit" : (page == 0 ? "Start" : "Continue"), action: advance)
                .disabled(!canContinue)
                .opacity(canContinue ? 1 : 0.45)
                .padding(.horizontal, 22)
                .padding(.bottom, 16)
        }
        .background(FormeColor.paper.ignoresSafeArea())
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
        case 2:
            measurements
        case 3:
            taste
        case 4:
            colors
        default:
            life
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Forme")
                .font(FormeFont.display(64))
                .padding(.top, 48)
            Text("A stylist for people who don't want to shop.")
                .font(FormeFont.display(28))
            Text("Tell it your size and what you actually wear. It brings back a full outfit that is in stock, in that size, at the lowest price it can verify.")
                .font(FormeFont.sans(17))
                .foregroundStyle(FormeColor.muted)
        }
    }

    private var who: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Who is this for?")
                .font(FormeFont.display(34))
            FieldBlock(title: "Name, if you want", text: $name, prompt: "Optional")
            SectionLabel(text: "Clothes")
            ChoiceGrid(items: Array(Department.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0 == department }) { item in
                department = item
                if !shoeFitTouched {
                    shoeFit = item == .womens ? .womens : .mens
                }
            }
            SectionLabel(text: "The shoe size you type is")
            ChoiceGrid(items: Array(ShoeFit.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0 == shoeFit }) { item in
                shoeFit = item
                shoeFitTouched = true
            }
        }
        .padding(.top, 8)
    }

    private var measurements: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("How you're built")
                .font(FormeFont.display(34))
            Text("Used the way a shop size chart is. You can replace the estimate with a size you already know.")
                .font(FormeFont.sans(15))
                .foregroundStyle(FormeColor.muted)
            Picker("Units", selection: $metric) {
                Text("cm, kg").tag(true)
                Text("ft, lb").tag(false)
            }
            .pickerStyle(.segmented)
            StepperRow(title: "Height", value: heightText, minus: { nudgeHeight(-1) }, plus: { nudgeHeight(1) })
            StepperRow(title: "Weight", value: weightText, minus: { nudgeWeight(-1) }, plus: { nudgeWeight(1) })
            StepperRow(title: "Shoe", value: shoeText, minus: { nudgeShoe(-1) }, plus: { nudgeShoe(1) })
            ChoiceGrid(items: Array(ShoeSystem.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0 == shoeSystem }) { item in
                shoeSystem = item
                shoeSize = min(max(shoeSize, item.range.lowerBound), item.range.upperBound)
            }
            FieldBlock(title: "Top size you already wear", text: $knownTop, prompt: "Leave blank to estimate")
            Toggle(isOn: $knowsWaist) {
                Text("I know my waist").font(FormeFont.sans(16))
            }
            .tint(FormeColor.accent)
            if knowsWaist {
                StepperRow(title: "Waist", value: "\(waist) in", minus: { waist = max(22, waist - 1) }, plus: { waist = min(48, waist + 1) })
            }
        }
        .padding(.top, 8)
    }

    private var taste: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Fit and style")
                .font(FormeFont.display(34))
            Text("The first style you pick leads. Pick up to three.")
                .font(FormeFont.sans(15))
                .foregroundStyle(FormeColor.muted)
            SectionLabel(text: "Fit")
            ChoiceGrid(items: Array(FitPreference.allCases), title: { $0.title }, detail: { $0.detail }, isSelected: { $0 == fit }) { fit = $0 }
            SectionLabel(text: "Style")
            ChoiceGrid(items: Array(StyleID.allCases), title: { $0.title }, detail: { $0.detail }, isSelected: { styles.contains($0) }) { item in
                if let index = styles.firstIndex(of: item) {
                    if styles.count > 1 { styles.remove(at: index) }
                } else if styles.count < 3 {
                    styles.append(item)
                }
            }
        }
        .padding(.top, 8)
    }

    private var colors: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Color")
                .font(FormeFont.display(34))
            Text("Love is optional. Avoid is honored, except we always keep a neutral so an outfit can still exist.")
                .font(FormeFont.sans(15))
                .foregroundStyle(FormeColor.muted)
            SectionLabel(text: "Colors you like")
            ChoiceGrid(items: Array(ColorFamily.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { loved.contains($0) }) { toggle(&loved, $0, &avoided) }
            SectionLabel(text: "Colors you won't wear")
            ChoiceGrid(items: Array(ColorFamily.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { avoided.contains($0) }) { toggle(&avoided, $0, &loved) }
        }
        .padding(.top, 8)
    }

    private var life: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Where and what for")
                .font(FormeFont.display(34))
            SectionLabel(text: "You get dressed for")
            ChoiceGrid(items: Array(Occasion.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { occasions.contains($0) }) { item in
                if let index = occasions.firstIndex(of: item) {
                    if occasions.count > 1 { occasions.remove(at: index) }
                } else {
                    occasions.append(item)
                }
            }
            SectionLabel(text: "Weather")
            ChoiceGrid(items: Array(Climate.allCases), title: { $0.title }, detail: { _ in nil }, isSelected: { $0 == climate }) { climate = $0 }
            SectionLabel(text: "Shop in")
            ChoiceGrid(items: Markets.all, title: { $0.name }, detail: { $0.id == marketID ? $0.detail : nil }, isSelected: { $0.id == marketID }) { item in
                budget = Markets.convertedBudget(budget, from: marketID, to: item.id)
                marketID = item.id
            }
            StepperRow(
                title: "Budget for one outfit",
                value: Format.money(budget, Markets.market(id: marketID).currency),
                minus: { nudgeBudget(-1) },
                plus: { nudgeBudget(1) }
            )
            Text(draftSize)
                .font(FormeFont.sans(16))
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .formeCard()
        }
        .padding(.top, 8)
    }

    private var canContinue: Bool {
        if page == 1 { return department != nil }
        if page == 2 { return shoeSystem.range.contains(shoeSize) }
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
        let top = knownTop.trimmingCharacters(in: .whitespacesAndNewlines)
        return ShopperProfile(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            department: department,
            heightCM: heightCM,
            weightKG: weightKG,
            shoeSize: shoeSize,
            shoeSystem: shoeSystem,
            shoeFit: shoeFit,
            fit: fit,
            styles: styles,
            lovedColors: loved,
            avoidedColors: avoided,
            occasions: occasions,
            budget: budget,
            climate: climate,
            marketID: marketID,
            knownTopSize: top.isEmpty ? nil : top,
            knownWaistInch: knowsWaist ? waist : nil
        )
    }

    private var draftSize: String {
        guard let profile = makeProfile() else { return "" }
        return FitEngine.make(profile).summary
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
        shoeSize = clampStep(shoeSize, range: shoeSystem.range, delta: direction * shoeSystem.step)
    }

    private func nudgeBudget(_ direction: Double) {
        let market = Markets.market(id: marketID)
        budget = clampStep(budget, range: market.budgetRange, delta: direction * market.budgetStep)
    }

    private func toggle(_ list: inout [ColorFamily], _ item: ColorFamily, _ other: inout [ColorFamily]) {
        if let index = list.firstIndex(of: item) {
            list.remove(at: index)
        } else {
            list.append(item)
            other.removeAll { $0 == item }
        }
    }
}

import SwiftUI
import UIKit
import FormeCore

struct ChoiceGrid<Item: Identifiable & Hashable>: View {
    var items: [Item]
    var title: (Item) -> String
    var detail: (Item) -> String?
    var isSelected: (Item) -> Bool
    var tap: (Item) -> Void

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(items) { item in
                FormeChip(title: title(item), detail: detail(item), selected: isSelected(item)) {
                    tap(item)
                }
            }
        }
    }
}

struct StepperRow: View {
    var title: String
    var value: String
    var minus: () -> Void
    var plus: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(FormeFont.sans(13)).foregroundStyle(FormeColor.muted)
                Text(value).font(FormeFont.display(28))
            }
            Spacer()
            HStack(spacing: 8) {
                stepButton("minus", minus)
                stepButton("plus", plus)
            }
        }
        .padding(16)
        .formeCard()
        .sensoryFeedback(.selection, trigger: value)
    }

    private func stepButton(_ system: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 16, weight: .semibold))
                .frame(width: 44, height: 44)
                .background(FormeColor.chip)
                .clipShape(Circle())
        }
        .buttonStyle(FormePress())
        .accessibilityLabel(system == "minus" ? "Decrease \(title)" : "Increase \(title)")
    }
}

struct FieldBlock: View {
    var title: String
    @Binding var text: String
    var prompt: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(text: title)
            TextField(prompt, text: $text)
                .font(FormeFont.sans(17))
                .padding(14)
                .background(FormeColor.card)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(FormeColor.line, lineWidth: 1)
                )
        }
    }
}

struct StyleMenu: View {
    var language: String
    var style: StyleID
    var choose: (StyleID) -> Void

    var body: some View {
        Menu {
            ForEach(Array(StyleID.allCases)) { item in
                Button(L10n.text(item.title, language)) { choose(item) }
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text("Style", language))
                        .font(FormeFont.sans(13))
                        .foregroundStyle(FormeColor.muted)
                    Text(L10n.text(style.title, language))
                        .font(FormeFont.sans(20, weight: .semibold))
                        .foregroundStyle(FormeColor.ink)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(FormeColor.muted)
            }
            .padding(16)
            .formeCard()
        }
        .buttonStyle(.plain)
    }
}

struct ShopMenu: View {
    var language: String
    var marketID: String
    var choose: (Market) -> Void

    private var market: Market { Markets.market(id: marketID) }

    var body: some View {
        Menu {
            ForEach(Markets.all) { item in
                Button {
                    choose(item)
                } label: {
                    Text("\(Markets.displayName(item, language: language)) · \(Format.symbol(for: item.currency))")
                }
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text("Shop in", language))
                        .font(FormeFont.sans(13))
                        .foregroundStyle(FormeColor.muted)
                    Text("\(Markets.displayName(market, language: language)) · \(Format.symbol(for: market.currency))")
                        .font(FormeFont.sans(20, weight: .semibold))
                        .foregroundStyle(FormeColor.ink)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(FormeColor.muted)
            }
            .padding(16)
            .formeCard()
        }
        .buttonStyle(.plain)
    }
}

enum FormeSize {
    static func line(_ profile: ShopperProfile, language: String) -> String {
        let size = FitEngine.make(profile)
        let letter = size.letters.prefix(2).joined(separator: " / ")
        let shoe: Double
        switch profile.shoeSystem {
        case .us: shoe = size.shoeUS
        case .uk: shoe = size.shoeUK
        case .eu: shoe = size.shoeEU
        case .cm: shoe = size.shoeCM
        }
        let who = L10n.text(profile.department.title, language)
        return "\(who) \(letter) · \(Format.sizeNumber(shoe)) \(profile.shoeSystem.title)"
    }
}

func clampStep(_ value: Double, range: ClosedRange<Double>, delta: Double) -> Double {
    min(max(value + delta, range.lowerBound), range.upperBound)
}

extension View {
    func formeKeyboardDone(_ language: String) -> some View {
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(L10n.text("Done", language)) {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
                .font(FormeFont.sans(16, weight: .semibold))
            }
        }
    }
}

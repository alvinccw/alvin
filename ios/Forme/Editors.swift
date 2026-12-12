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

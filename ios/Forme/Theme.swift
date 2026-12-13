import SwiftUI
import UIKit

enum FormeColor {
    static let paper = Color(uiColor: uiPaper)
    static let card = Color(uiColor: uiCard)
    static let ink = Color(uiColor: uiInk)
    static let muted = Color(uiColor: uiMuted)
    static let line = Color(uiColor: uiLine)
    static let accent = Color(uiColor: uiAccent)
    static let sale = Color(uiColor: uiSale)
    static let chip = Color(uiColor: uiChip)

    static let uiPaper = ui(light: (0.953, 0.929, 0.894), dark: (0.078, 0.071, 0.063))
    static let uiCard = ui(light: (0.992, 0.980, 0.965), dark: (0.122, 0.110, 0.098))
    static let uiInk = ui(light: (0.102, 0.086, 0.078), dark: (0.965, 0.945, 0.918))
    static let uiMuted = ui(light: (0.435, 0.404, 0.373), dark: (0.718, 0.663, 0.604))
    static let uiLine = ui(light: (0.894, 0.851, 0.800), dark: (0.227, 0.204, 0.173))
    static let uiAccent = ui(light: (0.612, 0.231, 0.180), dark: (0.878, 0.478, 0.373))
    static let uiSale = ui(light: (0.122, 0.420, 0.290), dark: (0.490, 0.808, 0.627))
    static let uiChip = ui(light: (0.925, 0.886, 0.835), dark: (0.180, 0.165, 0.145))

    private static func ui(light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> UIColor {
        UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: rgb.0, green: rgb.1, blue: rgb.2, alpha: 1)
        }
    }
}

enum FormeChrome {
    static func apply() {
        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = FormeColor.uiPaper
        tab.shadowColor = FormeColor.uiLine
        let selected = tab.stackedLayoutAppearance.selected
        selected.iconColor = FormeColor.uiInk
        selected.titleTextAttributes = [.foregroundColor: FormeColor.uiInk]
        let normal = tab.stackedLayoutAppearance.normal
        normal.iconColor = FormeColor.uiMuted
        normal.titleTextAttributes = [.foregroundColor: FormeColor.uiMuted]
        for layout in [tab.inlineLayoutAppearance, tab.compactInlineLayoutAppearance] {
            layout.selected.iconColor = FormeColor.uiInk
            layout.selected.titleTextAttributes = [.foregroundColor: FormeColor.uiInk]
            layout.normal.iconColor = FormeColor.uiMuted
            layout.normal.titleTextAttributes = [.foregroundColor: FormeColor.uiMuted]
        }
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab

        let bar = UINavigationBarAppearance()
        bar.configureWithOpaqueBackground()
        bar.backgroundColor = FormeColor.uiPaper
        bar.shadowColor = .clear
        bar.titleTextAttributes = [.foregroundColor: FormeColor.uiInk]
        UINavigationBar.appearance().standardAppearance = bar
        UINavigationBar.appearance().scrollEdgeAppearance = bar
        restyleExistingBars(tab: tab, navigation: bar)
    }

    /// Appearance proxies only style bars created afterward. Bars already on screen need the objects assigned directly.
    private static func restyleExistingBars(tab: UITabBarAppearance, navigation: UINavigationBarAppearance) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        for scene in scenes {
            for window in scene.windows {
                restyle(window, tab: tab, navigation: navigation)
            }
        }
    }

    private static func restyle(_ view: UIView, tab: UITabBarAppearance, navigation: UINavigationBarAppearance) {
        if let bar = view as? UITabBar {
            bar.standardAppearance = tab
            bar.scrollEdgeAppearance = tab
        }
        if let bar = view as? UINavigationBar {
            bar.standardAppearance = navigation
            bar.scrollEdgeAppearance = navigation
        }
        for child in view.subviews {
            restyle(child, tab: tab, navigation: navigation)
        }
    }
}

enum FormeFont {
    static func display(_ size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: .serif)
    }

    static func sans(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
}

struct FormeCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(FormeColor.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(FormeColor.line, lineWidth: 1)
            )
    }
}

struct FormePress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(.spring(duration: 0.22), value: configuration.isPressed)
    }
}

extension View {
    func formeCard() -> some View { modifier(FormeCard()) }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        let rows = rows(width: width, subviews: subviews)
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = rows(width: bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for index in row.indexes {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indexes: [Int]
        var height: CGFloat
    }

    private func rows(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var current = Row(indexes: [], height: 0)
        var x: CGFloat = 0
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            if x + size.width > width, !current.indexes.isEmpty {
                rows.append(current)
                current = Row(indexes: [], height: 0)
                x = 0
            }
            current.indexes.append(index)
            current.height = max(current.height, size.height)
            x += size.width + spacing
        }
        if !current.indexes.isEmpty { rows.append(current) }
        return rows
    }
}

struct PrimaryButton: View {
    var title: String
    var busy: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if busy { ProgressView().controlSize(.small).tint(FormeColor.paper) }
                Text(title)
            }
            .font(FormeFont.sans(17, weight: .semibold))
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(FormeColor.ink)
            .foregroundStyle(FormeColor.paper)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(FormePress())
        .disabled(busy)
    }
}

struct FormeChip: View {
    var title: String
    var detail: String?
    var selected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(FormeFont.sans(15, weight: .semibold))
                if let detail {
                    Text(detail)
                        .font(FormeFont.sans(12))
                        .foregroundStyle(selected ? FormeColor.paper.opacity(0.75) : FormeColor.muted)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: 280, alignment: .leading)
            .background(selected ? FormeColor.ink : FormeColor.card)
            .foregroundStyle(selected ? FormeColor.paper : FormeColor.ink)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(FormeColor.line, lineWidth: selected ? 0 : 1)
            )
        }
        .buttonStyle(FormePress())
    }
}

struct SectionLabel: View {
    var text: String
    var body: some View {
        Text(text)
            .font(FormeFont.sans(13, weight: .semibold))
            .foregroundStyle(FormeColor.muted)
            .textCase(.uppercase)
            .tracking(0.6)
    }
}

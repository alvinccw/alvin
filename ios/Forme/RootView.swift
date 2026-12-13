import SwiftUI

struct RootView: View {
    var model: AppModel

    var body: some View {
        Group {
            if model.profile == nil {
                OnboardingView(model: model)
            } else {
                TabView(selection: Binding(get: { model.page }, set: { model.page = $0 })) {
                    TodayView(model: model)
                        .tabItem { Label(L10n.text("Today", model.languageCode), systemImage: "sun.max") }
                        .tag(0)
                    SavedView(model: model)
                        .tabItem { Label(L10n.text("Saved", model.languageCode), systemImage: "bookmark") }
                        .tag(1)
                    YouView(model: model)
                        .tabItem { Label(L10n.text("You", model.languageCode), systemImage: "person") }
                        .tag(2)
                }
                .tint(FormeColor.ink)
            }
        }
        .background(FormeColor.paper)
    }
}

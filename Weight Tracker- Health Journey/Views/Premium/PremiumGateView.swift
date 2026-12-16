import SwiftUI

struct PremiumGateView<Content: View>: View {
  @State private var premium = PremiumService.shared
  @State private var showingPremium = false
  let featureName: String
  @ViewBuilder let content: () -> Content

  var body: some View {
    Group {
      if premium.isPremium {
        content()
      } else {
        ContentUnavailableView {
          Label(featureName, systemImage: "medal")
        } description: {
          Text("This feature is included with Weight Tracker Pro.")
        } actions: {
          Button("View plans") { showingPremium = true }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.ink)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.background)
      }
    }
    .task {
      if case .loading = premium.accessState { await premium.load() }
    }
    .sheet(isPresented: $showingPremium) { PremiumView() }
  }
}

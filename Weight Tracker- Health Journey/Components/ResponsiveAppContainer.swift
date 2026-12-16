import SwiftUI

/// Lets the app's responsive views lay themselves out at the window's native
/// size. Avoiding a root-level scale transform keeps text, SF Symbols, strokes,
/// and charts aligned to the display's pixel grid at every window size.
struct ResponsiveAppContainer<Content: View>: View {
  private let content: Content

  init(@ViewBuilder content: () -> Content) {
    self.content = content()
  }

  var body: some View {
    content
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }
}

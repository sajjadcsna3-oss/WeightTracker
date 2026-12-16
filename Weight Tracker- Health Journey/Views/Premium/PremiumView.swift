import StoreKit
import SwiftUI

struct PremiumView: View {
  @Environment(\.dismiss) private var dismiss
  @State private var store = PremiumService.shared
  @State private var selectedPlan = PremiumPlan.monthly

  var body: some View {
    GeometryReader { proxy in
      if proxy.size.width < 760 {
        ScrollView { VStack(spacing: 0) { benefits; plans.frame(minHeight: 560) } }
      } else {
        HStack(spacing: 0) {
          benefits.frame(width: proxy.size.width - 355)
          plans.frame(width: 355)
        }
      }
    }
    .frame(minWidth: 870, idealWidth: 870, minHeight: 560, idealHeight: 560)
    .background(AppTheme.background)
    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    .overlay(alignment: .topLeading) {
      Button { dismiss() } label: {
        Image(systemName: "chevron.left")
          .font(.system(size: 11, weight: .semibold))
          .frame(width: 28, height: 28)
          .background(AppTheme.surface.opacity(0.72), in: Circle())
          .overlay(Circle().stroke(AppTheme.stroke))
      }
      .buttonStyle(.plain)
      .help("Back")
      .accessibilityLabel("Back")
      .padding(14)
    }
    .task { await store.load() }
    .alert("Weight Tracker Pro", isPresented: Binding(
      get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } }
    )) { Button("OK") {} } message: { Text(store.errorMessage ?? "") }
  }

  private var benefits: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 10) {
        AppIconView(size: 36)
        Text("W E I G H T   T R A C K E R   P R O")
          .font(.system(size: 9, weight: .medium, design: .monospaced))
          .foregroundStyle(AppTheme.violet)
      }
      Text(
        "See what every\nmeal does to\nyour \(Text("trend.").foregroundStyle(Color(red: 0.30, green: 0.48, blue: 0.04)))"
      )
        .font(.system(size: 40, weight: .bold)).tracking(-1.65).lineSpacing(-8)
        .padding(.top, 18).padding(.bottom, 11)
      feature("sparkles", "Meal Lens AI", "Snap a meal, get calories & next-day impact")
      feature("timer", "Fasting Flow", "Live fasting timer, schedules and saved history")
      feature("calendar.badge.checkmark", "Weight Plan Pro", "Custom plans, milestones and progress tracking")
      feature("chart.line.uptrend.xyaxis", "What-if forecasts", "Model pace changes before you commit")
      feature("person.2", "Unlimited challenges", "Multiple partners and custom goals")
      feature("paintpalette", "Themes & app icons", "Four accents, alternate Dial icons")
      feature("tablecells", "Advanced export", "CSV with macros, body fat & notes")
      Spacer(minLength: 0)
    }
    .padding(.leading, 42).padding(.trailing, 30).padding(.top, 52).padding(.bottom, 38)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .background {
      LinearGradient(
        stops: [
          .init(color: AppTheme.violet.opacity(0.13), location: 0),
          .init(color: AppTheme.surface.opacity(0.96), location: 0.55),
          .init(color: AppTheme.background, location: 1)
        ], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
  }

  private var plans: some View {
    VStack(alignment: .leading, spacing: 0) {
      Text("Choose your plan").font(.system(size: 12, weight: .semibold)).padding(.bottom, 12)
      planButton(.monthly)
      planButton(.yearly).padding(.top, 11)
      if product(for: .family) != nil {
        planButton(.family).padding(.top, 11)
      }
      Spacer(minLength: 24)
      Button(action: purchaseSelectedPlan) {
        Group {
          if store.isLoading || store.purchaseInProgress { ProgressView().controlSize(.small) }
          else { Text(store.isPremium ? "Pro is active" : purchaseButtonTitle) }
        }
        .font(.system(size: 13, weight: .semibold))
        .frame(maxWidth: .infinity, minHeight: 42).contentShape(Rectangle())
      }
      .buttonStyle(.plain).foregroundStyle(AppTheme.ink)
      .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 11))
      .disabled(store.isLoading || store.purchaseInProgress || store.isPremium || product(for: selectedPlan) == nil)
      HStack {
        Button("Restore purchase") { Task { await store.restore() } }
        Spacer()
        HStack(spacing: 3) {
          Link("Terms", destination: URL(string: "https://sites.google.com/view/codebycatalyst/Terms-of-use")!)
          Text("|")
          Link("Privacy", destination: URL(string: "https://sites.google.com/view/codebycatalyst/Privacy-Policy")!)
        }
      }
      .buttonStyle(.plain).font(.system(size: 9)).foregroundStyle(.secondary).padding(.top, 12)
    }
    .padding(.horizontal, 29).padding(.top, 46).padding(.bottom, 27)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .background(AppTheme.sidebar)
  }

  private func feature(_ icon: String, _ title: String, _ detail: String) -> some View {
    HStack(spacing: 11) {
      Image(systemName: icon).font(.system(size: 13, weight: .medium)).foregroundStyle(AppTheme.violet)
        .frame(width: 30, height: 30).background(AppTheme.violet.opacity(0.10), in: RoundedRectangle(cornerRadius: 9))
      VStack(alignment: .leading, spacing: 2) {
        Text(title).font(.system(size: 12, weight: .semibold))
        Text(detail).font(.system(size: 10)).foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
    }.frame(height: 44)
  }

  private func planButton(_ plan: PremiumPlan) -> some View {
    let selected = selectedPlan == plan
    return Button {
      withAnimation(.easeInOut(duration: 0.22)) { selectedPlan = plan }
    } label: {
      ZStack(alignment: .topTrailing) {
        HStack(alignment: selected ? .top : .center) {
          VStack(alignment: .leading, spacing: selected ? 5 : 3) {
            Text(plan.title).font(.system(size: 12, weight: .semibold))
            if selected {
              HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(displayPrice(for: plan)).font(.system(size: 28, weight: .bold)).tracking(-0.8)
                Text(pricePeriod(for: plan)).font(.system(size: 9)).foregroundStyle(.secondary)
              }
              Text(expandedDetail(for: plan)).font(.system(size: 9)).foregroundStyle(.secondary)
            } else {
              Text(plan.subtitle).font(.system(size: 9)).foregroundStyle(.secondary)
            }
          }
          Spacer()
          if selected {
            Circle().fill(AppTheme.accent).frame(width: 15, height: 15)
              .overlay(Circle().fill(AppTheme.ink).frame(width: 5, height: 5)).padding(.top, 1)
          } else {
            Text(displayPrice(for: plan)).font(.system(size: 17, weight: .bold))
          }
        }
        .padding(.horizontal, 15).padding(.vertical, selected ? 15 : 13)
        .frame(maxWidth: .infinity, minHeight: selected ? 106 : 62, alignment: .leading)
      }
      .foregroundStyle(.primary)
      .background(selected ? AppTheme.accent.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 15))
      .overlay(RoundedRectangle(cornerRadius: 15).stroke(selected ? AppTheme.ink.opacity(0.8) : AppTheme.stroke))
      .overlay(alignment: .topTrailing) {
        if plan == .yearly {
          Text(yearlySavingsText)
            .font(.system(size: 8, weight: .bold))
            .foregroundStyle(AppTheme.ink)
            .frame(width: 60, height: 18)
            .background(AppTheme.accent, in: Capsule())
            .offset(x: -12, y: -9)
            .allowsHitTesting(false)
            .zIndex(2)
        }
      }
      .contentShape(RoundedRectangle(cornerRadius: 15))
    }.buttonStyle(.plain)
  }

  private func pricePeriod(for plan: PremiumPlan) -> String {
    plan == .monthly ? "/ month" : "/ year"
  }

  private func expandedDetail(for plan: PremiumPlan) -> String {
    plan == .yearly ? subscriptionDetail(for: plan) : plan.subtitle
  }

  private var monthlyEquivalent: String {
    guard let product = product(for: .yearly) else { return "Unavailable" }
    let monthly = product.price / 12
    return monthly.formatted(.currency(code: product.priceFormatStyle.currencyCode)) + "/mo"
  }

  private var purchaseButtonTitle: String {
    guard let offer = product(for: selectedPlan)?.subscription?.introductoryOffer else {
      return "Subscribe"
    }
    return offer.paymentMode == .freeTrial ? "Start free trial" : "Subscribe"
  }

  private func subscriptionDetail(for plan: PremiumPlan) -> String {
    guard let product = product(for: plan) else { return "Unavailable" }
    var parts = [monthlyEquivalent]
    if let offer = product.subscription?.introductoryOffer {
      let period = offer.period
      let unit: String
      switch period.unit {
      case .day: unit = period.value == 1 ? "day" : "days"
      case .week: unit = period.value == 1 ? "week" : "weeks"
      case .month: unit = period.value == 1 ? "month" : "months"
      case .year: unit = period.value == 1 ? "year" : "years"
      @unknown default: unit = "period"
      }
      if offer.paymentMode == .freeTrial { parts.append("\(period.value)-\(unit) free trial") }
    }
    return parts.joined(separator: " · ")
  }

  private var yearlySavingsText: String {
    guard let yearly = product(for: .yearly), let monthly = product(for: .monthly), monthly.price > 0 else {
      return "BEST VALUE"
    }
    let savings = (monthly.price * 12 - yearly.price) / (monthly.price * 12) * 100
    let percent = max(0, Int(NSDecimalNumber(decimal: savings).doubleValue.rounded()))
    return percent > 0 ? "SAVE \(percent)%" : "BEST VALUE"
  }

  private func displayPrice(for plan: PremiumPlan) -> String { product(for: plan)?.displayPrice ?? "—" }

  private func product(for plan: PremiumPlan) -> Product? {
    store.product(for: plan)
  }

  private func purchaseSelectedPlan() {
    guard let product = product(for: selectedPlan) else {
      store.errorMessage = "This subscription is not available from the App Store right now."
      return
    }
    Task { if await store.purchase(product) { dismiss() } }
  }
}

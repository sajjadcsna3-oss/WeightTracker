//
//  ContentView.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//


import SwiftUI
import SwiftData

enum AppSection: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case log = "Log"
    case trends = "Trends"
    case forecast = "Forecast"
    case bmi = "BMI"
    case fasting = "Fasting Flow"
    case weightPlan = "Weight Plan Pro"
    case water = "HydraFlow"
    case mealLens = "Meal Lens"
    case challenges = "Challenges"
    case settings = "Settings"

    var id: String { rawValue }
    var localizedTitle: LocalizedStringKey { LocalizedStringKey(rawValue) }
}

struct ContentView: View {
    // MARK: - State
    @State private var selected: AppSection = .overview
    @State private var mealLensDestination: MealLensDestination = .scan
    @State private var showingPremium = false
    @State private var premium = PremiumService.shared

    // MARK: - Body
    var body: some View {
      GeometryReader { proxy in
        let compactSidebar = proxy.size.width < 980
        HStack(spacing: 0) {

            // Sidebar
            SidebarView(
                selected: $selected,
                mealLensDestination: $mealLensDestination,
                compact: compactSidebar,
                onSelect: selectSection
            )

            Rectangle()
                .fill(AppTheme.stroke)
                .frame(width: 1)

            // Main Content
            Group {
                switch selected {

                case .overview:
                    OverviewView(
                        onOpenLog: { selected = .log },
                        onOpenMealLens: {
                            mealLensDestination = .diary
                            selectSection(.mealLens)
                        },
                        onOpenChallenges: { selected = .challenges }
                    )

                case .log:
                    WeightLogView()

                case .trends:
                    TrendsView()

                case .forecast:
                    PremiumGateView(featureName: "What-if forecasts") { ForecastView() }

                case .bmi:
                    BMIView()

                case .fasting:
                    PremiumGateView(featureName: "Fasting Flow") {
                        FastingView()
                    }

                case .weightPlan:
                    PremiumGateView(featureName: "Weight Plan Pro") {
                        WeightPlanView()
                    }

                case .water:
                    WaterView()

                case .mealLens:
                    PremiumGateView(featureName: "Meal Lens") {
                        MealLensView(destination: $mealLensDestination)
                    }

                case .challenges:
                    ChallengesView()

                case .settings:
                    SettingsView()
                }
            }
            .id(selected)
            .transition(.asymmetric(
                insertion: .opacity.combined(with: .move(edge: .trailing)),
                removal: .opacity
            ))
            .animation(.easeInOut(duration: 0.25), value: selected)
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
        }
      }
      .frame(minWidth: 900, minHeight: 650)
      .sheet(isPresented: $showingPremium) { PremiumView() }
    }

    private func selectSection(_ section: AppSection) {
        if isPremiumSection(section), !premium.isPremium {
            showingPremium = true
            return
        }
        selected = section
        if section == .mealLens { mealLensDestination = .scan }
    }

    private func isPremiumSection(_ section: AppSection) -> Bool {
        section == .fasting || section == .weightPlan || section == .mealLens
    }
}

// MARK: - Preview
#Preview {
    ContentView()
        .modelContainer(
            for: [
                WeightProfile.self,
                WeightEntry.self,
                MealEntry.self,
                FoodItem.self,
                Challenge.self,
                FastingSession.self,
                WeightPlan.self,
                WaterLog.self
            ],
            inMemory: true
        )
}

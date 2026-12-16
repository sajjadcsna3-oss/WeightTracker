//
//  SidebarView.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//
import SwiftUI
import SwiftData

struct SidebarView: View {
  @Binding var selected: AppSection
  @Binding var mealLensDestination: MealLensDestination
  var compact = false
  var onSelect: (AppSection) -> Void = { _ in }
  @Query private var entries: [WeightEntry]
  private let items: [SidebarItem] = [
    SidebarItem(section: .overview, systemName: "square.grid.2x2"),
    SidebarItem(section: .log, systemName: "list.bullet"),
    SidebarItem(section: .trends, systemName: "chart.xyaxis.line"),
    SidebarItem(section: .forecast, systemName: "chart.line.uptrend.xyaxis"),
    SidebarItem(section: .bmi, systemName: "scalemass"),
    SidebarItem(section: .fasting, systemName: "timer"),
    SidebarItem(section: .weightPlan, systemName: "calendar.badge.checkmark"),
    SidebarItem(section: .water, systemName: "drop"),
    SidebarItem(section: .mealLens, systemName: "camera"),
    SidebarItem(section: .challenges, systemName: "person.2"),
    SidebarItem(section: .settings, systemName: "gearshape"),
  ]

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
       HStack(spacing: 5) {
        AppIconView(size: 28)
          
        if !compact { VStack(alignment: .leading, spacing: 1) {
          Text("Weight Tracker- Health Journey").font(.system(size: 13, weight: .bold))
          Text("H E A L T H  A P P").font(.system(size: 7)).foregroundStyle(.secondary)
        } }
      }.padding(.horizontal, compact ? 21 : 20).padding(.top, 22).padding(.bottom, 20)
      ForEach(items) { item in
        let showsParentSelection = selected == item.section && (item.section != .mealLens || compact)
        Button {
          onSelect(item.section)
        } label: {
          HStack(spacing: 8) {
            sidebarIcon(item)
            if !compact {
              Text(item.section.localizedTitle)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
                .layoutPriority(1)
              Spacer(minLength: 4)
            }
            if isPro(item.section) && !compact {
              Text("PRO")
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(AppTheme.ink)
                .padding(.horizontal, 5).padding(.vertical, 4)
                .background(AppTheme.violet, in: RoundedRectangle(cornerRadius: 4))
            }
          }
          .font(.system(size: 13))
          .padding(.horizontal, compact ? 12 : 12)
          .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
          .contentShape(Rectangle())
          .foregroundStyle(showsParentSelection ? .white : .primary.opacity(0.8))
          .background(showsParentSelection ? AppTheme.ink : .clear)
          .clipShape(RoundedRectangle(cornerRadius: 10))
          .animation(.spring(response: 0.32, dampingFraction: 0.82), value: selected)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(Text(item.section.localizedTitle))
        .contentShape(Rectangle())
        .padding(.horizontal, 14)
        .padding(.bottom, 2)
        if item.section == .mealLens && selected == .mealLens && !compact {
          VStack(spacing: 2) {
            mealLensSubitem(.scan, systemName: "camera")
            mealLensSubitem(.diary, systemName: "book.closed")
          }
          .padding(.horizontal, 13)
          .padding(.bottom, 4)
        }
      }
      Spacer()
      if !compact { streakCard
        .padding(.horizontal, 14)
        .padding(.bottom, 16) }
    }.frame(width: compact ? 72 : 240).background(AppTheme.sidebar)
  }

  private func mealLensSubitem(
    _ destination: MealLensDestination,
    systemName: String? = nil
  ) -> some View {
    Button {
      onSelect(.mealLens)
      if PremiumService.shared.isPremium { mealLensDestination = destination }
    } label: {
      HStack(spacing: 11) {
        Group {
          if let systemName {
            Image(systemName: systemName)
          }
        }
        .frame(width: 17, height: 17)
        Text(LocalizedStringKey(destination.rawValue))
        Spacer()
      }
      .font(.system(size: 12))
      .padding(.leading, 27).padding(.trailing, 12)
      .frame(maxWidth: .infinity, minHeight: 36)
      .foregroundStyle(mealLensDestination == destination ? Color.white : Color.primary.opacity(0.72))
      .background(mealLensDestination == destination ? AppTheme.ink : Color.clear)
      .clipShape(RoundedRectangle(cornerRadius: 9))
      .contentShape(Rectangle())
    }.buttonStyle(.plain)
  }

  private func isPro(_ section: AppSection) -> Bool {
    section == .mealLens || section == .fasting || section == .weightPlan
  }

  private var streakCard: some View {
    HStack(spacing: 12) {
      Image(systemName: "flame")
        .font(.system(size: 16))
        .foregroundStyle(Color(red: 1, green: 0.35, blue: 0.25))
      VStack(alignment: .leading, spacing: 3) {
        Text("\(WeightMath.streak(entries))-day streak")
          .font(.system(size: 12, weight: .semibold))
        Text("Logged every morning")
          .font(.system(size: 10))
          .foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
    }
    .padding(.horizontal, 13)
    .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 12))
    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.stroke))
  }

  @ViewBuilder
  private func sidebarIcon(_ item: SidebarItem) -> some View {
    if item.section == .mealLens && selected == .mealLens {
      Image("MeallensProIcon")
        .renderingMode(.template)
        .resizable()
        .scaledToFit()
        .frame(width: 17, height: 17)
    } else if let systemName = item.systemName {
      Image(systemName: systemName)
        .symbolRenderingMode(.monochrome)
        .font(.system(size: 15, weight: .medium))
        .frame(width: 17, height: 17)
    }
  }

}

private struct SidebarItem: Identifiable {
  let section: AppSection
  var systemName: String?

  var id: AppSection { section }
}

#Preview {
  SidebarView(selected: .constant(.overview), mealLensDestination: .constant(.scan))
    .frame(height: 800)
}

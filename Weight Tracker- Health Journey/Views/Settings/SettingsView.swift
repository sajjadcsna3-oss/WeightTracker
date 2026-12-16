import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
  @Environment(\.modelContext) private var context
  @Query private var profiles: [WeightProfile]
  @Query(sort: \WeightEntry.date) private var entries: [WeightEntry]
  @Query(sort: \MealEntry.date) private var meals: [MealEntry]
  @AppStorage("appearance.mode") private var appearance = "auto"
  @AppStorage("appearance.accent") private var accent = "lime"
  @AppStorage("app.language") private var languageCode = AppLanguage.english.rawValue
  @State private var importing = false
  @State private var exporting = false
  @State private var exportDocument = WeightCSVDocument()
  @State private var editingProfile = false
  @State private var showingPremium = false
  @State private var premium = PremiumService.shared
  @State private var viewModel = SettingsViewModel()

  private var profile: WeightProfile? { profiles.first }

  var body: some View {
    GeometryReader { proxy in
      ZStack(alignment: .bottomTrailing) {
        ScrollView {
          VStack(alignment: .leading, spacing: 16) {
            Text("Settings")
              .font(.system(size: 27, weight: .bold))
            if proxy.size.width < 760 {
              VStack(spacing: 14) { leftColumn; rightColumn; premiumCard }
            } else {
              HStack(alignment: .top, spacing: 14) { leftColumn; rightColumn }
            }
          }
          .padding(.horizontal, 28)
          .padding(.vertical, 24)
          .frame(maxWidth: .infinity, alignment: .topLeading)
          .appScreenEntrance()
          .animation(.easeInOut(duration: 0.3), value: appearance)
          .animation(.easeInOut(duration: 0.3), value: accent)
        }

        if proxy.size.width >= 760 {
          premiumCard
            .frame(width: (proxy.size.width - 70) / 2)
            .padding(.trailing, 28)
            .padding(.bottom, 22)
        }
      }
    }
    .background(AppTheme.background)
    .fileImporter(isPresented: $importing, allowedContentTypes: [.commaSeparatedText, .plainText]) {
      viewModel.importCSV($0, entries: entries, context: context)
    }
    .fileExporter(isPresented: $exporting, document: exportDocument, contentType: .commaSeparatedText, defaultFilename: "weight-history") {
      if case .failure(let error) = $0 { viewModel.report(error) }
    }
    .sheet(isPresented: $editingProfile) { if let profile { SettingsProfileEditor(profile: profile) } }
    .sheet(isPresented: $showingPremium) { PremiumView() }
    .alert("Settings", isPresented: Binding(get: { viewModel.alertMessage != nil }, set: { if !$0 { viewModel.alertMessage = nil } })) { Button("OK") {} } message: { Text(viewModel.alertMessage ?? "") }
    .task {
      await premium.load()
      await viewModel.refreshSystemState(profile: profile, context: context)
    }
  }

  private var leftColumn: some View {
    VStack(spacing: 14) {
      card("PROFILE") {
        settingsRow("Height", value: heightText)
        divider
        settingsRow("Start weight", value: weightText(profile?.startingKilograms))
        divider
        settingsRow("Goal weight", value: weightText(profile?.goalKilograms))
        divider
        settingsRow("Weekly pace", value: weightText(profile?.paceKilogramsPerWeek))
      }
      .onTapGesture { editingProfile = profile != nil }
      card("UNITS") {
        unitSelector
      }
      card("APPEARANCE") {
        appearanceSelector
        HStack(spacing: 10) {
          Text("Accent")
          Spacer()
          accentButton("lime", color: AppTheme.lime)
          accentButton("coral", color: Color(red: 1, green: 0.39, blue: 0.27))
          accentButton("blue", color: Color(red: 0.42, green: 0.64, blue: 0.96))
          accentButton("violet", color: AppTheme.violet)
        }
      }
      card("LANGUAGE") {
        Picker("Language", selection: $languageCode) {
          ForEach(AppLanguage.allCases) { language in
            Text(language.nativeName).tag(language.rawValue)
          }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityLabel("Language")
      }
    }.frame(maxWidth: .infinity)
  }

  private var rightColumn: some View {
    VStack(spacing: 14) {
      card("PRIVACY & REMINDERS") {
        toggleRow("Touch ID lock", subtitle: viewModel.lockSubtitle, icon: "touchid", isOn: lockBinding, enabled: AuthenticationService.isAvailable, busy: viewModel.isUpdatingLock)
        divider
        toggleRow("Morning reminder", subtitle: viewModel.reminderSubtitle, icon: "bell", isOn: reminderBinding, busy: viewModel.isUpdatingReminder)
        if profile?.reminderEnabled == true {
          divider
          HStack {
            Text("Reminder time")
            Spacer()
            DatePicker("", selection: reminderTimeBinding, displayedComponents: .hourAndMinute)
              .labelsHidden()
          }
          .padding(.vertical, 8)
        }
      }
      card("DATA") {
        HStack(spacing: 10) {
          dataButton("Import CSV", icon: "arrow.down.to.line") { importing = true }
          dataButton("Export CSV", icon: "arrow.up.to.line") {
            exportDocument = WeightCSVDocument(
              text: premium.isPremium
                ? CSVService.exportAdvanced(weights: entries, meals: meals)
                : CSVService.export(entries))
            exporting = true
          }
        }
      }
    }.frame(maxWidth: .infinity)
  }

  private var premiumCard: some View {
    Button {
      if premium.isPremium,
        let url = URL(string: "https://apps.apple.com/account/subscriptions") {
        NSWorkspace.shared.open(url)
      } else {
        showingPremium = true
      }
    } label: {
      HStack(spacing: 14) {
        Image(systemName: "medal").foregroundStyle(AppTheme.violet)
        VStack(alignment: .leading, spacing: 3) {
          Text(premium.planTitle).font(.system(size: 14, weight: .semibold))
          Text(premium.renewalSubtitle).font(.system(size: 11)).foregroundStyle(Color.white.opacity(0.55))
        }
        Spacer()
        Text(premium.isPremium ? "Manage" : "View plans").font(.system(size: 12)).foregroundStyle(AppTheme.accent)
      }
      .padding(.horizontal, 20)
      .frame(maxWidth: .infinity, minHeight: 68)
      .foregroundStyle(.white)
      .background(AppTheme.ink, in: RoundedRectangle(cornerRadius: 16))
    }.buttonStyle(.plain)
  }

  private func card<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      Text(title)
        .font(.system(size: 10, design: .monospaced))
        .foregroundStyle(.secondary)
        .padding(.bottom, 5)
      content()
    }
      .padding(18).frame(maxWidth: .infinity, alignment: .leading).background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18)).overlay(RoundedRectangle(cornerRadius: 18).stroke(AppTheme.stroke))
  }

  private func settingsRow(_ title: LocalizedStringKey, value: String) -> some View {
    HStack(spacing: 10) {
      Text(title)
      Spacer()
      Text(value).fontWeight(.semibold)
      Image(systemName: "chevron.right")
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(.secondary)
    }
    .font(.system(size: 13))
    .frame(height: 43)
  }

  private func toggleRow(_ title: LocalizedStringKey, subtitle: LocalizedStringKey, icon: String, iconColor: Color = AppTheme.ink, isOn: Binding<Bool>, enabled: Bool = true, busy: Bool = false) -> some View {
    HStack(spacing: 10) {
      Image(systemName: icon)
        .font(.system(size: 15))
        .foregroundStyle(iconColor)
        .frame(width: 22)
      VStack(alignment: .leading, spacing: 2) {
        Text(title).font(.system(size: 14, weight: .medium))
        Text(subtitle).font(.system(size: 11)).foregroundStyle(.secondary)
      }
        
      Spacer()
      Button { isOn.wrappedValue.toggle() } label: {
        Capsule()
          .fill(AppTheme.ink)
          .frame(width: 38, height: 22)
          .overlay(alignment: isOn.wrappedValue ? .trailing : .leading) {
            Circle().fill(.white).frame(width: 18, height: 18).padding(2)
          }
      }
      .buttonStyle(.plain)
      .disabled(busy || !enabled)
      .opacity(busy || !enabled ? 0.55 : 1)
      .accessibilityLabel(Text(title))
      .accessibilityValue(Text(isOn.wrappedValue ? "On" : "Off"))
      .accessibilityHint(enabled ? Text(subtitle) : Text("Unavailable on this Mac"))
    }
    .frame(height: 54)
    .opacity(enabled ? 1 : 0.72)
  }

  private var divider: some View {
    Rectangle().fill(AppTheme.stroke.opacity(0.65)).frame(height: 1)
  }

  private var unitSelector: some View {
    HStack(spacing: 0) {
      segmentButton("kg · cm", selected: !(profile?.usesImperialUnits ?? false)) {
        viewModel.setUnits(imperial: false, profile: profile, context: context)
      }
      segmentButton("lbs · ft/in", selected: profile?.usesImperialUnits ?? false) {
        viewModel.setUnits(imperial: true, profile: profile, context: context)
      }
    }
    .padding(3)
    .frame(height: 38)
    .background(AppTheme.stroke.opacity(0.65), in: RoundedRectangle(cornerRadius: 10))
  }

  private var appearanceSelector: some View {
    HStack(spacing: 8) {
      appearanceButton("Light", value: "light")
      appearanceButton("Dark", value: "dark")
      appearanceButton("Auto", value: "auto")
    }
    .padding(.bottom, 8)
  }

  private func appearanceButton(_ title: LocalizedStringKey, value: String) -> some View {
    Button { appearance = value } label: {
      Text(title)
        .font(.system(size: 12, weight: appearance == value ? .semibold : .regular))
        .frame(maxWidth: .infinity, minHeight: 32)
        .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(appearance == value ? AppTheme.ink : AppTheme.stroke))
    }
    .buttonStyle(.plain)
  }

  private func segmentButton(_ title: LocalizedStringKey, selected: Bool, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Text(title)
        .font(.system(size: 12, weight: selected ? .semibold : .regular))
        .foregroundStyle(selected ? Color.white : Color.secondary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(selected ? AppTheme.ink : Color.clear, in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .contentShape(Rectangle())
  }

  private func accentButton(_ value: String, color: Color) -> some View {
    Button {
      if value != "lime" && !premium.isPremium { showingPremium = true }
      else { accent = value }
    } label: {
      Circle()
        .fill(color)
        .frame(width: 24, height: 24)
        .padding(2)
        .overlay(Circle().stroke(accent == value ? AppTheme.ink : Color.clear, lineWidth: 1.5))
    }
    .buttonStyle(.plain)
  }

  private func dataButton(_ title: LocalizedStringKey, icon: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Label(title, systemImage: icon)
        .font(.system(size: 13))
        .frame(maxWidth: .infinity, minHeight: 46)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .overlay(RoundedRectangle(cornerRadius: 11).stroke(AppTheme.stroke))
  }

  private var lockBinding: Binding<Bool> {
    Binding(get: { AuthenticationService.isAvailable && (profile?.lockEnabled ?? false) }, set: { value in
      Task { await viewModel.setLockEnabled(value, profile: profile, context: context) }
    })
  }

  private var reminderBinding: Binding<Bool> {
    Binding(get: { profile?.reminderEnabled ?? false }, set: { value in
      Task { await viewModel.setReminderEnabled(value, profile: profile, context: context) }
    })
  }

  private var reminderTimeBinding: Binding<Date> {
    Binding(
      get: {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        components.hour = profile?.reminderHour ?? 7
        components.minute = profile?.reminderMinute ?? 30
        return Calendar.current.date(from: components) ?? .now
      },
      set: { value in
        Task { await viewModel.setReminderTime(value, profile: profile, context: context) }
      })
  }

  private var heightText: String {
    guard let profile else { return "—" }
    if profile.usesImperialUnits {
      let inches = profile.heightCentimeters / 2.54
      return "\(Int(inches) / 12) ft \(Int(inches.rounded()) % 12) in"
    }
    return String(format: "%.0f cm", profile.heightCentimeters)
  }

  private func weightText(_ kilograms: Double?) -> String {
    guard let kilograms, let profile else { return "—" }
    if profile.usesImperialUnits { return String(format: "%.1f lbs", kilograms * 2.204_622_621_8) }
    return String(format: "%.1f kg", kilograms)
  }

}

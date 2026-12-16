import SwiftData
import SwiftUI

private struct FeatureCard<Content: View>: View {
  let title: String
  let subtitle: String?
  @ViewBuilder var content: Content

  init(_ title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
    self.title = title
    self.subtitle = subtitle
    self.content = content()
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      VStack(alignment: .leading, spacing: 3) {
        Text(title).font(.system(size: 15, weight: .semibold))
        if let subtitle { Text(subtitle).font(.system(size: 11)).foregroundStyle(.secondary) }
      }
      content
    }
    .padding(18)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 18))
    .overlay(RoundedRectangle(cornerRadius: 18).stroke(AppTheme.stroke))
  }
}

private struct FeatureHeader: View {
  let eyebrow: String
  let title: String
  let subtitle: String
  let icon: String

  var body: some View {
    HStack(spacing: 14) {
      Image(systemName: icon)
        .font(.system(size: 20, weight: .semibold))
        .frame(width: 46, height: 46)
        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14))
      VStack(alignment: .leading, spacing: 4) {
        Text(eyebrow.uppercased()).font(.system(size: 9, design: .monospaced)).foregroundStyle(.secondary)
        Text(title).font(.system(size: 26, weight: .bold)).tracking(-0.8)
        Text(subtitle).font(.system(size: 12)).foregroundStyle(.secondary)
      }
      Spacer()
    }
  }
}

struct FastingView: View {
  @Environment(\.modelContext) private var context
  @Query(sort: \FastingSession.startedAt, order: .reverse) private var sessions: [FastingSession]
  @AppStorage("fasting.plan") private var plan = "16:8"
  @AppStorage("fasting.startHour") private var startHour = 20
  @State private var animatedProgress = 0.0
  @State private var heroVisible = false
  @State private var errorMessage: String?
  private let plans = [("14:10", 14), ("16:8", 16), ("18:6", 18), ("20:4", 20)]

  private var fastingHours: Int { plans.first(where: { $0.0 == plan })?.1 ?? 16 }
  private var activeSession: FastingSession? { sessions.first(where: \.isActive) }

  var body: some View {
    GeometryReader { proxy in
      ScrollView {
        VStack(alignment: .leading, spacing: 16) {
          FeatureHeader(eyebrow: "Intermittent fasting", title: "Fasting Flow", subtitle: "Build a routine that works around your day.", icon: "timer")
          hero
          if proxy.size.width < 780 { VStack(spacing: 14) { schedule; planPicker; history } }
          else { HStack(alignment: .top, spacing: 14) { VStack(spacing: 14) { schedule; history }; planPicker.frame(width: 300) } }
        }
        .padding(28).frame(maxWidth: 1240, alignment: .topLeading).frame(maxWidth: .infinity, alignment: .top)
      }
    }.background(AppTheme.background)
      .alert("Fasting", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) { Button("OK") {} } message: { Text(errorMessage ?? "") }
  }

  private var hero: some View {
    TimelineView(.periodic(from: .now, by: 1)) { timeline in
      let progress = fastingProgress(at: timeline.date)
      HStack(spacing: 24) {
        ZStack {
          Circle().stroke(Color.white.opacity(0.13), lineWidth: 10)
          Circle().trim(from: 0, to: activeSession == nil ? animatedProgress : progress).stroke(AppTheme.accent, style: StrokeStyle(lineWidth: 10, lineCap: .round)).rotationEffect(.degrees(-90))
          VStack(spacing: 2) {
            Text(activeSession.map { remainingText($0, at: timeline.date) } ?? "READY")
              .font(.system(size: activeSession == nil ? 25 : 20, weight: .bold, design: .rounded))
            Text(activeSession == nil ? "to begin" : "remaining").font(.system(size: 10)).foregroundStyle(.white.opacity(0.55))
          }
        }.frame(width: 135, height: 135)
        VStack(alignment: .leading, spacing: 8) {
          Text(activeSession == nil ? "Start your next fast" : "Your fast is in progress").font(.system(size: 21, weight: .bold))
          Text("\(activeSession?.plannedHours ?? fastingHours) hour fast · \(Int(progress * 100))% complete").font(.system(size: 12)).foregroundStyle(.white.opacity(0.6))
          Button(activeSession == nil ? "Start fasting" : "End fast") { toggleFast() }
            .buttonStyle(.plain).font(.system(size: 12, weight: .semibold)).foregroundStyle(AppTheme.ink)
            .padding(.horizontal, 18).frame(height: 38).background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 11)).padding(.top, 7)
        }
        Spacer()
      }
    }
    .padding(24).foregroundStyle(.white).background(AppTheme.ink, in: RoundedRectangle(cornerRadius: 22))
    .opacity(heroVisible ? 1 : 0).offset(y: heroVisible ? 0 : 10)
    .onAppear {
      withAnimation(.easeOut(duration: 0.45)) { heroVisible = true }
      withAnimation(.easeOut(duration: 1).delay(0.15)) { animatedProgress = activeSession == nil ? 0.04 : fastingProgress(at: .now) }
    }
  }

  private var schedule: some View {
    FeatureCard("Today's schedule", subtitle: "Your eating window is calculated automatically") {
      HStack {
        schedulePoint("Fast starts", value: scheduleStart.formatted(date: .omitted, time: .shortened), icon: "moon.stars")
        line
        schedulePoint("Eating starts", value: scheduleEnd.formatted(date: .omitted, time: .shortened), icon: "sun.max")
      }
      Stepper("Preferred start: \(String(format: "%02d:00", startHour))", value: $startHour, in: 0...23)
        .font(.system(size: 11)).disabled(activeSession != nil)
    }
  }

  private var planPicker: some View {
    FeatureCard("Choose a plan", subtitle: "You can change it whenever you like") {
      VStack(spacing: 8) {
        ForEach(plans, id: \.0) { item in
          Button { withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { plan = item.0 } } label: {
            HStack { Text(item.0).fontWeight(.semibold); Spacer(); Text("\(item.1)h fast").foregroundStyle(.secondary); Image(systemName: plan == item.0 ? "checkmark.circle.fill" : "circle").foregroundStyle(plan == item.0 ? AppTheme.accent : .secondary) }
              .font(.system(size: 12)).padding(12).background(plan == item.0 ? AppTheme.accent.opacity(0.16) : AppTheme.subtleFill, in: RoundedRectangle(cornerRadius: 11))
              .scaleEffect(plan == item.0 ? 1 : 0.985)
          }.buttonStyle(.plain).disabled(activeSession != nil)
        }
      }
    }
  }

  private var history: some View {
    FeatureCard("This week") {
      HStack { ForEach(weekDays, id: \.self) { day in let done = sessions.contains { $0.completed && Calendar.current.isDate($0.startedAt, inSameDayAs: day) }; VStack { Circle().fill(done ? AppTheme.accent : AppTheme.subtleFill).frame(width: 26, height: 26).overlay(Image(systemName: done ? "checkmark" : "minus").font(.system(size: 9))); Text(day.formatted(.dateTime.weekday(.narrow))).font(.system(size: 9)).foregroundStyle(.secondary) }.frame(maxWidth: .infinity) } }
      Text("\(sessions.filter(\.completed).count) completed fasts total").font(.system(size: 11)).foregroundStyle(.secondary)
    }
  }

  private var scheduleStart: Date {
    activeSession?.startedAt ?? Calendar.current.date(bySettingHour: startHour, minute: 0, second: 0, of: .now) ?? .now
  }
  private var scheduleEnd: Date { activeSession?.plannedEnd ?? scheduleStart.addingTimeInterval(TimeInterval(fastingHours * 3600)) }
  private var weekDays: [Date] {
    let calendar = Calendar.current
    let interval = calendar.dateInterval(of: .weekOfYear, for: .now)
    return (0..<7).compactMap { offset in
      interval.flatMap { week in calendar.date(byAdding: .day, value: offset, to: week.start) }
    }
  }

  private func fastingProgress(at date: Date) -> Double {
    guard let session = activeSession else { return 0 }
    return min(max(date.timeIntervalSince(session.startedAt) / TimeInterval(session.plannedHours * 3600), 0), 1)
  }

  private func remainingText(_ session: FastingSession, at date: Date) -> String {
    let seconds = max(Int(session.plannedEnd.timeIntervalSince(date)), 0)
    return String(format: "%02d:%02d:%02d", seconds / 3600, (seconds % 3600) / 60, seconds % 60)
  }

  private func toggleFast() {
    if let session = activeSession {
      session.endedAt = .now
      ReminderService.disableFastingCompletion()
      withAnimation(.easeInOut(duration: 0.5)) { animatedProgress = 0.04 }
    } else {
      let session = FastingSession(plannedHours: fastingHours)
      context.insert(session)
      Task {
        do { try await ReminderService.scheduleFastingCompletion(at: session.plannedEnd) }
        catch { errorMessage = error.localizedDescription }
      }
    }
    do { try context.save() } catch { errorMessage = error.localizedDescription }
  }

  private func schedulePoint(_ title: String, value: String, icon: String) -> some View { VStack(alignment: .leading, spacing: 5) { Label(title, systemImage: icon).font(.system(size: 10)).foregroundStyle(.secondary); Text(value).font(.system(size: 20, weight: .bold)) } }
  private var line: some View { Rectangle().fill(AppTheme.stroke).frame(height: 1).overlay(Image(systemName: "arrow.right").font(.system(size: 9)).padding(5).background(AppTheme.surface)) }
}

struct WeightPlanView: View {
  @Environment(\.modelContext) private var context
  @Query private var profiles: [WeightProfile]
  @Query(sort: \WeightEntry.date, order: .reverse) private var entries: [WeightEntry]
  @Query(sort: \WeightPlan.startedAt, order: .reverse) private var plans: [WeightPlan]
  @State private var editing = false
  @State private var creating = false
  @State private var animatedProgress = 0.0
  @State private var contentVisible = false

  private var profile: WeightProfile? { profiles.first }
  private var activePlan: WeightPlan? { plans.first(where: \.isActive) }
  private var start: Double { activePlan?.startingKilograms ?? profile?.startingKilograms ?? 82.4 }
  private var target: Double { activePlan?.targetKilograms ?? profile?.goalKilograms ?? 70 }
  private var current: Double { entries.first?.kilograms ?? start }
  private var progress: Double { activePlan?.progress(currentKilograms: current) ?? 0 }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        HStack { FeatureHeader(eyebrow: "Goal", title: "Weight Plan Pro", subtitle: "A clear route from today's weight to your goal.", icon: "calendar.badge.checkmark"); Button("New plan") { creating = true }.buttonStyle(.bordered); Button("Edit plan") { editing = true }.buttonStyle(.borderedProminent).disabled(activePlan == nil) }
        HStack(spacing: 12) { metric("Start", value: weightText(start), icon: "figure.stand"); metric("Current", value: weightText(current), icon: "scalemass"); metric("Goal", value: weightText(target), icon: "flag"); metric("Weekly pace", value: paceText, icon: "speedometer") }
        planHero
        HStack(alignment: .top, spacing: 14) { milestones; customPlan }
      }
      .padding(28).frame(maxWidth: 1240, alignment: .topLeading).frame(maxWidth: .infinity, alignment: .top)
      .opacity(contentVisible ? 1 : 0).offset(y: contentVisible ? 0 : 12)
    }.background(AppTheme.background)
      .sheet(isPresented: $editing) { if let activePlan { WeightPlanEditorSheet(plan: activePlan, plans: plans, profile: profile) } }
      .sheet(isPresented: $creating) { WeightPlanEditorSheet(plan: nil, plans: plans, profile: profile) }
      .task { createInitialPlanIfNeeded() }
      .onAppear {
        withAnimation(.easeOut(duration: 0.5)) { contentVisible = true }
        withAnimation(.easeOut(duration: 1.15).delay(0.2)) { animatedProgress = progress }
      }
  }

  private var planHero: some View {
    VStack(alignment: .leading, spacing: 18) {
      HStack { VStack(alignment: .leading, spacing: 4) { Text(activePlan?.name ?? "Create a weight plan").font(.system(size: 20, weight: .bold)); Text("\(Int(progress * 100))% of the plan completed").font(.system(size: 12)).foregroundStyle(.white.opacity(0.6)) }; Spacer(); Text(statusText).font(.system(size: 9, weight: .bold)).padding(.horizontal, 10).frame(height: 27).background(AppTheme.accent, in: Capsule()).foregroundStyle(AppTheme.ink) }
      GeometryReader { geo in ZStack(alignment: .leading) { Capsule().fill(Color.white.opacity(0.14)); Capsule().fill(AppTheme.accent).frame(width: geo.size.width * animatedProgress) } }.frame(height: 9)
      HStack { Text(weightText(start)); Spacer(); Text(weightText(current)).foregroundStyle(AppTheme.accent); Spacer(); Text(weightText(target)) }.font(.system(size: 10, design: .monospaced)).foregroundStyle(.white.opacity(0.55))
    }.padding(24).foregroundStyle(.white).background(AppTheme.ink, in: RoundedRectangle(cornerRadius: 22))
  }

  private var milestones: some View {
    FeatureCard("Plan milestones", subtitle: "Small checkpoints keep the goal manageable") {
      VStack(spacing: 0) { milestone("First checkpoint", milestoneWeight(0.25), progress >= 0.25); Divider(); milestone("Halfway point", milestoneWeight(0.5), progress >= 0.5); Divider(); milestone("Final checkpoint", milestoneWeight(0.75), progress >= 0.75); Divider(); milestone("Goal reached", weightText(target), progress >= 1) }
    }
  }

  private var customPlan: some View {
    FeatureCard("Plan details", subtitle: "Your saved schedule and earlier plans") {
      LabeledContent("Target date", value: activePlan?.targetDate.formatted(date: .abbreviated, time: .omitted) ?? "—").font(.system(size: 12))
      LabeledContent("Remaining", value: weightText(abs(target - current))).font(.system(size: 12))
      Divider()
      ForEach(plans.filter { !$0.isActive }.prefix(2)) { plan in
        HStack { Text(plan.name).lineLimit(1); Spacer(); Button("Activate") { activate(plan) }.buttonStyle(.borderless) }.font(.system(size: 11))
      }
    }.frame(width: 320)
  }

  private func metric(_ title: String, value: String, icon: String) -> some View { FeatureCard(title) { Label(value, systemImage: icon).font(.system(size: 18, weight: .bold)) } }
  private func milestone(_ title: String, _ value: String, _ done: Bool) -> some View { HStack { Image(systemName: done ? "checkmark.circle.fill" : "circle").foregroundStyle(done ? AppTheme.accent : .secondary).symbolEffect(.bounce, value: contentVisible); Text(title).font(.system(size: 12)); Spacer(); Text(value).font(.system(size: 11)).foregroundStyle(.secondary) }.frame(height: 42) }

  private var paceText: String { String(format: "%.1f %@", activePlan?.weeklyPaceKilograms ?? profile?.paceKilogramsPerWeek ?? 0.5, "kg/wk") }
  private var statusText: String {
    guard let plan = activePlan else { return "NO PLAN" }
    if progress >= 1 { return "COMPLETE" }
    let timeProgress = min(max(Date.now.timeIntervalSince(plan.startedAt) / max(plan.targetDate.timeIntervalSince(plan.startedAt), 1), 0), 1)
    return progress + 0.05 >= timeProgress ? "ON TRACK" : "BEHIND"
  }
  private func weightText(_ value: Double) -> String { String(format: "%.1f kg", value) }
  private func milestoneWeight(_ fraction: Double) -> String { weightText(start + (target - start) * fraction) }
  private func activate(_ plan: WeightPlan) { plans.forEach { $0.isActive = $0.id == plan.id }; try? context.save() }
  private func createInitialPlanIfNeeded() {
    guard plans.isEmpty, let profile else { return }
    let weeks = abs(profile.goalKilograms - profile.startingKilograms) / max(profile.paceKilogramsPerWeek, 0.1)
    let targetDate = Calendar.current.date(byAdding: .day, value: max(Int(weeks * 7), 7), to: .now) ?? .now
    context.insert(WeightPlan(name: "My weight plan", startingKilograms: current, targetKilograms: profile.goalKilograms, weeklyPaceKilograms: profile.paceKilogramsPerWeek, targetDate: targetDate))
    try? context.save()
  }
}

private struct WeightPlanEditorSheet: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var context
  let plan: WeightPlan?
  let plans: [WeightPlan]
  let profile: WeightProfile?
  @State private var name: String
  @State private var start: Double
  @State private var target: Double
  @State private var pace: Double
  @State private var targetDate: Date
  @State private var error: String?

  init(plan: WeightPlan?, plans: [WeightPlan], profile: WeightProfile?) {
    self.plan = plan; self.plans = plans; self.profile = profile
    _name = State(initialValue: plan?.name ?? "My weight plan")
    _start = State(initialValue: plan?.startingKilograms ?? profile?.startingKilograms ?? 70)
    _target = State(initialValue: plan?.targetKilograms ?? profile?.goalKilograms ?? 65)
    _pace = State(initialValue: plan?.weeklyPaceKilograms ?? profile?.paceKilogramsPerWeek ?? 0.5)
    _targetDate = State(initialValue: plan?.targetDate ?? Calendar.current.date(byAdding: .month, value: 3, to: .now) ?? .now)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text(plan == nil ? "New weight plan" : "Edit weight plan").font(.title2.bold())
      TextField("Plan name", text: $name)
      LabeledContent("Starting weight (kg)") { TextField("Start", value: $start, format: .number).frame(width: 110) }
      LabeledContent("Target weight (kg)") { TextField("Target", value: $target, format: .number).frame(width: 110) }
      LabeledContent("Weekly pace (kg)") { TextField("Pace", value: $pace, format: .number).frame(width: 110) }
      DatePicker("Target date", selection: $targetDate, in: Date.now..., displayedComponents: .date)
      if let error { Text(error).font(.caption).foregroundStyle(.red) }
      HStack { Button("Cancel") { dismiss() }; Spacer(); Button("Save plan", action: save).buttonStyle(.borderedProminent) }
    }.padding(26).frame(width: 410)
  }

  private func save() {
    guard !name.trimmingCharacters(in: .whitespaces).isEmpty,
          (20...500).contains(start), (20...500).contains(target),
          (0.1...5).contains(pace), targetDate > .now else {
      error = "Enter a valid name, weights, pace, and future target date."
      return
    }
    let saved: WeightPlan
    if let plan { saved = plan }
    else {
      plans.forEach { $0.isActive = false }
      saved = WeightPlan(name: name, startingKilograms: start, targetKilograms: target, weeklyPaceKilograms: pace, targetDate: targetDate)
      context.insert(saved)
    }
    saved.name = name.trimmingCharacters(in: .whitespaces)
    saved.startingKilograms = start; saved.targetKilograms = target
    saved.weeklyPaceKilograms = pace; saved.targetDate = targetDate; saved.isActive = true
    profile?.goalKilograms = target; profile?.paceKilogramsPerWeek = pace
    do { try context.save(); dismiss() } catch { self.error = error.localizedDescription }
  }
}

struct WaterView: View {
  @Environment(\.modelContext) private var context
  @Query(sort: \WaterLog.date, order: .reverse) private var logs: [WaterLog]
  @AppStorage("water.target") private var target = 8
  @AppStorage("water.reminders") private var reminders = true
  @AppStorage("water.interval") private var interval = 2
  @State private var animatedProgress = 0.0
  @State private var dropBounce = 0
  @State private var heroVisible = false
  @State private var errorMessage: String?

  private var todayLogs: [WaterLog] { logs.filter { Calendar.current.isDateInToday($0.date) } }
  private var glasses: Int { todayLogs.reduce(0) { $0 + max($1.milliliters / 250, 1) } }
  private var progress: Double { min(Double(glasses) / Double(max(target, 1)), 1) }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        FeatureHeader(eyebrow: "Hydration", title: "HydraFlow", subtitle: "Gentle reminders to keep hydration on track.", icon: "drop.fill")
        hero
        HStack(alignment: .top, spacing: 14) { reminderCard; targetCard }
        FeatureCard("Today's log", subtitle: "Each glass represents 250 ml") {
          HStack(spacing: 12) { ForEach(0..<target, id: \.self) { index in Button { setGlassCount(index + 1) } label: { Image(systemName: index < glasses ? "drop.fill" : "drop").font(.system(size: 20)).foregroundStyle(index < glasses ? Color.blue : .secondary).frame(maxWidth: .infinity, minHeight: 44).background(AppTheme.subtleFill, in: RoundedRectangle(cornerRadius: 10)).scaleEffect(index < glasses ? 1 : 0.9) }.buttonStyle(.plain) } }
        }
      }.padding(28).frame(maxWidth: 1240, alignment: .topLeading).frame(maxWidth: .infinity, alignment: .top)
    }.background(AppTheme.background)
      .alert("Water reminder", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) { Button("OK") {} } message: { Text(errorMessage ?? "") }
      .task { reminders = await ReminderService.areWaterRemindersEnabled() }
  }

  private var hero: some View {
    HStack(spacing: 24) {
      ZStack { Circle().stroke(Color.white.opacity(0.13), lineWidth: 10); Circle().trim(from: 0, to: animatedProgress).stroke(Color.blue, style: StrokeStyle(lineWidth: 10, lineCap: .round)).rotationEffect(.degrees(-90)); VStack { Image(systemName: "drop.fill").foregroundStyle(.blue).symbolEffect(.bounce, value: dropBounce); Text("\(glasses)/\(target)").font(.system(size: 27, weight: .bold)).contentTransition(.numericText()); Text("glasses").font(.system(size: 10)).foregroundStyle(.white.opacity(0.55)) } }.frame(width: 135, height: 135)
      VStack(alignment: .leading, spacing: 7) { Text(glasses >= target ? "Daily goal complete" : "Keep sipping").font(.system(size: 21, weight: .bold)).contentTransition(.opacity); Text("\(todayLogs.reduce(0) { $0 + $1.milliliters }) ml of \(target * 250) ml today").font(.system(size: 12)).foregroundStyle(.white.opacity(0.6)).contentTransition(.numericText()); Button { addGlass() } label: { Label("Add a glass", systemImage: "plus") }.buttonStyle(.plain).font(.system(size: 12, weight: .semibold)).foregroundStyle(AppTheme.ink).padding(.horizontal, 17).frame(height: 38).background(.white, in: RoundedRectangle(cornerRadius: 11)).padding(.top, 7) }
      Spacer()
    }
    .padding(24).foregroundStyle(.white).background(AppTheme.ink, in: RoundedRectangle(cornerRadius: 22))
    .opacity(heroVisible ? 1 : 0).offset(y: heroVisible ? 0 : 10)
    .onAppear {
      withAnimation(.easeOut(duration: 0.45)) { heroVisible = true }
      withAnimation(.easeOut(duration: 1).delay(0.15)) { animatedProgress = progress }
    }
    .onChange(of: progress) { _, newValue in withAnimation(.spring(response: 0.55, dampingFraction: 0.8)) { animatedProgress = newValue } }
  }

  private var reminderCard: some View {
    FeatureCard("Water notifications", subtitle: "Receive a reminder during your day") {
      Toggle("Reminders", isOn: Binding(get: { reminders }, set: { setReminders($0) })).toggleStyle(.switch)
      Divider()
      Stepper("Every \(interval) hour\(interval == 1 ? "" : "s")", value: $interval, in: 1...4).disabled(!reminders)
      Label(reminders ? "Next reminder: \(nextReminderText)" : "Notifications are off", systemImage: "bell").font(.system(size: 11)).foregroundStyle(.secondary)
    }
    .onChange(of: interval) { _, _ in if reminders { setReminders(true) } }
  }

  private var targetCard: some View {
    FeatureCard("Daily target", subtitle: "Set a goal that suits your routine") {
      Stepper("\(target) glasses", value: $target, in: 4...16)
      Text("\(target * 250) ml per day").font(.system(size: 22, weight: .bold))
      Button("Reset today's water") { resetToday() }.buttonStyle(.borderless).font(.system(size: 11))
    }.frame(width: 320)
  }

  private var nextReminderText: String {
    let calendar = Calendar.current
    let currentHour = calendar.component(.hour, from: .now)
    let scheduled = stride(from: 8, through: 22, by: max(interval, 1)).first { $0 > currentHour }
    guard let hour = scheduled, let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: .now) else { return "tomorrow at 8:00 AM" }
    return date.formatted(date: .omitted, time: .shortened)
  }

  private func addGlass() {
    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
      context.insert(WaterLog()); dropBounce += 1
    }
    do { try context.save() } catch { errorMessage = error.localizedDescription }
  }

  private func setGlassCount(_ count: Int) {
    if count > glasses { for _ in glasses..<count { context.insert(WaterLog()) } }
    else if count < glasses { for log in todayLogs.prefix(glasses - count) { context.delete(log) } }
    dropBounce += 1
    do { try context.save() } catch { errorMessage = error.localizedDescription }
  }

  private func resetToday() {
    withAnimation(.easeInOut(duration: 0.5)) { todayLogs.forEach(context.delete) }
    do { try context.save() } catch { errorMessage = error.localizedDescription }
  }

  private func setReminders(_ enabled: Bool) {
    if !enabled { reminders = false; ReminderService.disableWaterReminders(); return }
    Task {
      do { try await ReminderService.enableWaterReminders(everyHours: interval); reminders = true }
      catch { reminders = false; errorMessage = error.localizedDescription }
    }
  }
}

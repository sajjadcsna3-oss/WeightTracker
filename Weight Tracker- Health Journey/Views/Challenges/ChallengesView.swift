import SwiftData
import SwiftUI

struct ChallengesView: View {
  @Environment(\.modelContext) private var context
  @Query(sort: \Challenge.createdAt, order: .reverse) private var challenges: [Challenge]
  @Query(sort: \WeightEntry.date) private var entries: [WeightEntry]
  @Query private var profiles: [WeightProfile]
  @State private var showingNewChallenge = false
  @State private var challengePendingDeletion: Challenge?
  @State private var errorMessage: String?
  @State private var premium = PremiumService.shared
  @State private var showingPremium = false

  private var active: [Challenge] { challenges.filter { !isCompleted($0) } }
  private var completed: [Challenge] { challenges.filter { isCompleted($0) } }
  private var imperial: Bool { profiles.first?.usesImperialUnits ?? false }

  var body: some View {
    GeometryReader { proxy in
      ScrollView {
        VStack(alignment: .leading, spacing: 16) {
          ViewThatFits(in: .horizontal) {
            HStack { title; Spacer(); newButton }
            VStack(alignment: .leading, spacing: 12) { title; newButton }
          }
          if let challenge = active.first { activeCard(challenge, compact: proxy.size.width < 720) }
          else { emptyCard }
          if active.count > 1 || !completed.isEmpty { challengeHistory }
        }
        .padding(.horizontal, 28).padding(.vertical, 24)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .appScreenEntrance()
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: challenges.count)
      }
    }
    .background(AppTheme.background)
    .sheet(isPresented: $showingNewChallenge) { NewChallengeView() }
    .sheet(isPresented: $showingPremium) { PremiumView() }
    .task { if case .loading = premium.accessState { await premium.load() } }
    .confirmationDialog(
      "Delete challenge?",
      isPresented: Binding(
        get: { challengePendingDeletion != nil },
        set: { if !$0 { challengePendingDeletion = nil } }
      ),
      titleVisibility: .visible
    ) {
      Button("Delete", role: .destructive) {
        if let challenge = challengePendingDeletion { delete(challenge) }
        challengePendingDeletion = nil
      }
      Button("Cancel", role: .cancel) { challengePendingDeletion = nil }
    } message: {
      Text("The challenge and its invite code will be permanently removed. Your weight entries will not be changed.")
    }
    .alert(
      "Challenges",
      isPresented: Binding(
        get: { errorMessage != nil },
        set: { if !$0 { errorMessage = nil } }
      )
    ) {
      Button("OK") { errorMessage = nil }
    } message: {
      Text(errorMessage ?? "")
    }
  }

  private var title: some View {
    VStack(alignment: .leading, spacing: 5) {
      Text("\(active.count) ACTIVE · \(completed.count) COMPLETED").font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary)
      Text("Challenges").font(.system(size: 27, weight: .bold))
    }
  }

  private var newButton: some View {
    Button {
      if !premium.isPremium && !challenges.isEmpty { showingPremium = true }
      else { showingNewChallenge = true }
    } label: {
      Label(!premium.isPremium && !challenges.isEmpty ? "Unlock more challenges" : "New challenge", systemImage: !premium.isPremium && !challenges.isEmpty ? "medal" : "plus")
        .padding(.horizontal, 16).frame(height: 40).background(AppTheme.ink, in: RoundedRectangle(cornerRadius: 11)).foregroundStyle(.white)
    }.buttonStyle(.plain)
  }

  private func activeCard(_ challenge: Challenge, compact: Bool) -> some View {
    let progress = progress(for: challenge)
    return VStack(alignment: .leading, spacing: 18) {
      HStack(alignment: .firstTextBaseline) {
        VStack(alignment: .leading, spacing: 5) { Text(challenge.name).font(.system(size: 25, weight: .bold)); Text("\(challenge.kind.rawValue) · ends \(challenge.endDate.formatted(.dateTime.day().month(.abbreviated)))").font(.system(size: 12)).foregroundStyle(.secondary) }
        Spacer()
        Text("Day \(dayNumber(challenge))/\(challenge.durationDays)").font(.system(size: 25, weight: .light))
        challengeMenu(challenge)
      }
      VStack(alignment: .leading, spacing: 8) {
        HStack { Text(profiles.first?.displayName.isEmpty == false ? profiles.first!.displayName : "You").fontWeight(.semibold); Spacer(); Text(progress.detail).foregroundStyle(.secondary); Text("\(Int(progress.value * 100))%").font(.system(size: 22, weight: .bold)).frame(width: 65, alignment: .trailing) }
        GeometryReader { p in Capsule().fill(AppTheme.stroke); Capsule().fill(AppTheme.ink).frame(width: p.size.width * progress.value) }.frame(height: 12)
      }
      ViewThatFits(in: .horizontal) {
        HStack(spacing: 10) { streakCard; inviteCard(challenge) }
        VStack(spacing: 10) { streakCard; inviteCard(challenge) }
      }
    }
    .padding(24).background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 20)).overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.stroke))
  }

  private var streakCard: some View {
    Label("\(WeightMath.streak(entries))-day logging streak", systemImage: "flame")
      .font(.system(size: 13, weight: .semibold)).padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 58, alignment: .leading).background(AppTheme.accent.opacity(0.8), in: RoundedRectangle(cornerRadius: 14))
  }

  private func inviteCard(_ challenge: Challenge) -> some View {
    ShareLink(item: "Join my Weight Tracker- Health Journey challenge with code \(challenge.inviteCode)") {
      HStack { Image(systemName: "person.badge.plus"); VStack(alignment: .leading) { Text("Invite a partner").fontWeight(.semibold); Text(challenge.inviteCode).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary) }; Spacer(); Image(systemName: "square.and.arrow.up") }
        .padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 58).background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.stroke))
    }.buttonStyle(.plain)
  }

  private var emptyCard: some View {
    ContentUnavailableView("No active challenge", systemImage: "person.2", description: Text("Create a measurable goal based on your real weight log or logging streak."))
      .frame(maxWidth: .infinity, minHeight: 300).background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 20)).overlay(RoundedRectangle(cornerRadius: 20).stroke(AppTheme.stroke))
  }

  private var challengeHistory: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text("Challenge history").font(.headline)
      ForEach(Array(active.dropFirst()) + completed) { challenge in
        HStack { Image(systemName: challenge.kind.icon); Text(challenge.name); Spacer(); Text(isCompleted(challenge) ? "Completed" : "Active").foregroundStyle(.secondary); Text("\(Int(progress(for: challenge).value * 100))%").monospacedDigit(); challengeMenu(challenge) }
          .padding(14).background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 12))
      }
    }
  }

  private func dayNumber(_ challenge: Challenge) -> Int {
    min(challenge.durationDays, max(1, (Calendar.current.dateComponents([.day], from: challenge.startDate, to: .now).day ?? 0) + 1))
  }

  private func progress(for challenge: Challenge) -> (value: Double, detail: String) {
    let challengeEntries = entries.filter { $0.date >= challenge.startDate }
    let current = challengeEntries.last?.kilograms ?? challenge.startingKilograms
    switch challenge.kind {
    case .streak:
      let days = WeightMath.streak(challengeEntries)
      return (min(Double(days) / max(challenge.target, 1), 1), "\(days) of \(Int(challenge.target)) days")
    case .percentage:
      let lost = max(0, challenge.startingKilograms - current)
      let percent = challenge.startingKilograms > 0 ? lost / challenge.startingKilograms * 100 : 0
      return (min(percent / max(challenge.target, 0.1), 1), String(format: "%.1f of %.1f%%", percent, challenge.target))
    case .goal:
      guard let goal = profiles.first?.goalKilograms else { return (0, "No goal") }
      let total = abs(challenge.startingKilograms - goal)
      let moved = total - abs(current - goal)
      return (total > 0 ? min(max(moved / total, 0), 1) : 1, AppUnits.weightText(current, imperial: imperial))
    }
  }

  private func isCompleted(_ challenge: Challenge) -> Bool {
    challenge.isComplete || progress(for: challenge).value >= 1
  }

  private func challengeMenu(_ challenge: Challenge) -> some View {
    Menu {
      ShareLink(item: "Join my Weight Tracker- Health Journey challenge with code \(challenge.inviteCode)") {
        Label("Share invite", systemImage: "square.and.arrow.up")
      }
      Divider()
      Button("Delete challenge", systemImage: "trash", role: .destructive) {
        challengePendingDeletion = challenge
      }
    } label: {
      Image(systemName: "ellipsis.circle")
        .font(.system(size: 16))
        .frame(width: 30, height: 30)
        .contentShape(Rectangle())
    }
    .menuStyle(.borderlessButton)
    .fixedSize()
  }

  private func delete(_ challenge: Challenge) {
    context.delete(challenge)
    do {
      try context.save()
    } catch {
      context.rollback()
      errorMessage = "The challenge could not be deleted. \(error.localizedDescription)"
    }
  }
}

private struct NewChallengeView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var context
  @Query(sort: \WeightEntry.date) private var entries: [WeightEntry]
  @State private var name = ""
  @State private var kind = ChallengeKind.percentage
  @State private var duration = 30
  @State private var target = 3.5
  @State private var errorMessage: String?

  private var normalizedName: String {
    name.trimmingCharacters(in: .whitespacesAndNewlines)
  }
  private var targetIsValid: Bool {
    guard kind != .goal else { return true }
    guard target.isFinite, target > 0 else { return false }
    return kind != .streak || target <= Double(duration)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      Text("CHALLENGES / NEW").font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary)
      Text("New challenge").font(.system(size: 27, weight: .bold))
      HStack(spacing: 10) { ForEach(ChallengeKind.allCases) { item in typeButton(item) } }
      VStack(spacing: 0) {
        TextField("Challenge name", text: $name).textFieldStyle(.plain).padding(15); Divider()
        Picker("Duration", selection: $duration) { Text("14 days").tag(14); Text("30 days").tag(30); Text("60 days").tag(60) }.padding(12)
        Divider()
        HStack { Text(kind == .streak ? "Target days" : kind == .percentage ? "Target %" : "Goal from profile"); Spacer(); if kind != .goal { TextField("Target", value: $target, format: .number).frame(width: 70) } }.padding(15)
      }.background(AppTheme.surface, in: RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.stroke))
      Spacer()
      if !targetIsValid {
        Text(kind == .streak ? "Target days must be between 1 and the challenge duration." : "Enter a target greater than zero.")
          .font(.caption).foregroundStyle(.red)
      }
      HStack { Button("Cancel") { dismiss() }; Spacer(); Button("Create challenge") { save() }.buttonStyle(.borderedProminent).tint(AppTheme.ink).disabled(normalizedName.isEmpty || normalizedName.count > 50 || entries.last == nil || !targetIsValid) }
    }.padding(28).frame(width: 650, height: 470).background(AppTheme.background)
      .alert(
        "New challenge",
        isPresented: Binding(
          get: { errorMessage != nil },
          set: { if !$0 { errorMessage = nil } }
        )
      ) {
        Button("OK") { errorMessage = nil }
      } message: {
        Text(errorMessage ?? "")
      }
  }

  private func typeButton(_ item: ChallengeKind) -> some View {
    Button { kind = item; target = item == .streak ? 30 : 3.5 } label: {
      VStack(alignment: .leading, spacing: 10) { Image(systemName: item.icon); Text(item.rawValue).fontWeight(.semibold) }
        .padding(14).frame(maxWidth: .infinity, minHeight: 90, alignment: .leading).foregroundStyle(kind == item ? AppTheme.ink : Color.primary).background(kind == item ? AppTheme.accent.opacity(0.8) : AppTheme.surface, in: RoundedRectangle(cornerRadius: 15)).overlay(RoundedRectangle(cornerRadius: 15).stroke(kind == item ? AppTheme.ink : AppTheme.stroke))
    }.buttonStyle(.plain)
  }

  private func save() {
    guard let start = entries.last?.kilograms else {
      errorMessage = "Log a weight before starting a challenge."
      return
    }
    guard !normalizedName.isEmpty, normalizedName.count <= 50, targetIsValid else {
      errorMessage = "Check the challenge name and target, then try again."
      return
    }
    context.insert(Challenge(name: normalizedName, kind: kind, startDate: .now, durationDays: duration, target: kind == .goal ? 1 : target, startingKilograms: start))
    do {
      try context.save()
      dismiss()
    } catch {
      context.rollback()
      errorMessage = "The challenge could not be created. \(error.localizedDescription)"
    }
  }
}

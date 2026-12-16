//
//  WeightHistoryView.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 08/10/2026.
//

import SwiftData
import SwiftUI

struct WeightHistoryView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var context
  @Query private var profiles: [WeightProfile]
  let entries: [WeightEntry]
  @ObservedObject var viewModel: OverviewViewModel
  @State private var editing: WeightEntry?
  @State private var error: String?
  @State private var pendingDeletion: WeightEntry?
  private var imperial: Bool { profiles.first?.usesImperialUnits ?? false }

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack {
        Text("Weight history").font(.title2.bold())
        Spacer()
        Button("Done") { dismiss() }
      }
      if entries.isEmpty {
        ContentUnavailableView(
          "No weight records", systemImage: "scalemass",
          description: Text("Log your first weight from Overview."))
      } else {
        List {
          ForEach(entries.sorted(by: { $0.date > $1.date })) { entry in
            HStack {
              VStack(alignment: .leading) {
                Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                if !entry.note.isEmpty {
                  Text(entry.note).font(.caption).foregroundStyle(.secondary)
                }
              }
              Spacer()
              Text(AppUnits.weightText(entry.kilograms, imperial: imperial)).bold()
              Button("Edit") { editing = entry }
              Button(role: .destructive) {
                pendingDeletion = entry
              } label: {
                Image(systemName: "trash")
              }
            }
          }
        }
      }
      if let error { Text(error).foregroundStyle(.red).font(.caption) }
    }.padding(24).frame(width: 650, height: 480)
      .sheet(item: $editing) { entry in
        LogWeightSheet(
          initialWeight: entry.kilograms, existing: entry,
          save: viewModel.save)
      }
      .confirmationDialog(
        "Delete weight entry?",
        isPresented: Binding(
          get: { pendingDeletion != nil },
          set: { if !$0 { pendingDeletion = nil } }
        ),
        titleVisibility: .visible
      ) {
        Button("Delete", role: .destructive) {
          guard let entry = pendingDeletion else { return }
          context.delete(entry)
          do { try context.save() }
          catch {
            context.rollback()
            self.error = error.localizedDescription
          }
          pendingDeletion = nil
        }
        Button("Cancel", role: .cancel) { pendingDeletion = nil }
      } message: {
        Text("This permanently removes the measurement from your history.")
      }
  }
}

#Preview {
  WeightHistoryView(
    entries: [
      WeightEntry(date: .now, kilograms: 81.5, note: "Morning check-in"),
      WeightEntry(date: .now.addingTimeInterval(-86_400), kilograms: 81.9),
    ],
    viewModel: OverviewViewModel()
  )
  .modelContainer(for: [WeightProfile.self, WeightEntry.self], inMemory: true)
}

//
//  WeightLogEditorView.swift
//  Weight Tracker- Health Journey
//
//  Created by Mac Mini on 09/10/2026.
//


import SwiftUI
import SwiftData

struct WeightLogEditorView: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var profiles: [WeightProfile]

    let entry: WeightEntry

    @State private var weight: Double
    @State private var date: Date
    @State private var bodyFat: String
    @State private var note: String
    @State private var errorMessage: String?
    @State private var didApplyUnit = false

    private var imperial: Bool { profiles.first?.usesImperialUnits ?? false }

    init(entry: WeightEntry) {
        self.entry = entry
        _weight = State(initialValue: entry.kilograms)
        _date = State(initialValue: entry.date)
        _bodyFat = State(
            initialValue: entry.bodyFatPercent.map { String($0) } ?? ""
        )
        _note = State(initialValue: entry.note)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Edit weight")
                    .font(.system(size: 22, weight: .semibold))

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 28, height: 28)
                        .background(AppTheme.subtleFill)
                        .clipShape(Circle())
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Close")
            }

            HStack {
                Button {
                    let minimum = AppUnits.weight(fromKilograms: 20, imperial: imperial)
                    weight = max(minimum, (weight * 10 - 1).rounded() / 10)
                } label: {
                    Image(systemName: "minus")
                }

                Spacer()

                Text(weight, format: .number.precision(.fractionLength(1)))
                    .font(.system(size: 60, weight: .light))
                    .monospacedDigit()

                Text(AppUnits.weightUnit(imperial: imperial))
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    let maximum = AppUnits.weight(fromKilograms: 500, imperial: imperial)
                    weight = min(maximum, (weight * 10 + 1).rounded() / 10)
                } label: {
                    Image(systemName: "plus")
                }
            }
            .buttonStyle(.bordered)

            DatePicker(
                "Date & Time",
                selection: $date,
                in: ...Date(),
                displayedComponents: [.date, .hourAndMinute]
            )

            HStack {
                Text("Body fat %")
                Spacer()
                TextField("Optional", text: $bodyFat)
                    .frame(width: 100)
                    .textFieldStyle(.roundedBorder)
            }

            TextField("Note", text: $note)
                .textFieldStyle(.roundedBorder)

            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.caption)
            }

            HStack {
                Spacer()

                Button("Cancel") {
                    dismiss()
                }

                Button("Save") {
                    save()
                }
                .buttonStyle(.borderedProminent)
                .tint(.black)
            }
        }
        .padding(28)
        .frame(width: 520, height: 390)
        .background(AppTheme.background)
        .onAppear {
            guard !didApplyUnit else { return }
            weight = AppUnits.weight(fromKilograms: weight, imperial: imperial)
            didApplyUnit = true
        }
    }

    private func save() {
        let trimmed = bodyFat.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let fat = Double(trimmed)

        if !trimmed.isEmpty &&
           (fat == nil || !(1...75).contains(fat!)) {
            errorMessage = "Enter a body fat value between 1 and 75%."
            return
        }

        guard date <= Date().addingTimeInterval(60) else {
            errorMessage = "You cannot log a future time."
            return
        }

        entry.kilograms = AppUnits.kilograms(fromDisplayWeight: weight, imperial: imperial)
        entry.date = date
        entry.bodyFatPercent = fat
        entry.note = note.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            try context.save()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

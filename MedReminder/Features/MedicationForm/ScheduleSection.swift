//
//  ScheduleSection.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import DesignSystem
import SwiftUI

struct ScheduleSection: View {
    @Bindable var viewModel: MedicationFormViewModel

    var body: some View {
        Section(Localizable.string("formSchedule")) {
            Picker(Localizable.string("formScheduleKind"), selection: $viewModel.draft.scheduleKind) {
                ForEach(MedicationDraft.ScheduleKind.allCases) { kind in
                    Text(kind.title).tag(kind)
                }
            }
            .pickerStyle(.segmented)

            switch viewModel.draft.scheduleKind {
            case .interval:
                intervalFields
            case .fixedTimes:
                fixedTimesFields
            }
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private var intervalFields: some View {
        Stepper(
            Localizable.string("scheduleEveryHours", viewModel.draft.intervalHours),
            value: $viewModel.draft.intervalHours,
            in: MedicationDraft.intervalRange
        )
        DatePicker(Localizable.string("formFirstDose"), selection: $viewModel.draft.startDate)
    }

    @ViewBuilder
    private var fixedTimesFields: some View {
        ForEach(viewModel.draft.times.indices, id: \.self) { index in
            DatePicker(
                Localizable.string("formTime"),
                selection: Binding(
                    get: { viewModel.time(at: index) },
                    set: { viewModel.setTime($0, at: index) }
                ),
                displayedComponents: .hourAndMinute
            )
        }
        .onDelete { viewModel.removeTimes(at: $0) }

        Button {
            viewModel.addTime()
        } label: {
            Label(Localizable.string("formAddTime"), icon: .plus)
        }

        WeekdayPicker(selection: viewModel.draft.weekdays) { viewModel.toggle($0) }
    }
}

// MARK: - WeekdayPicker

private struct WeekdayPicker: View {
    let selection: Set<Weekday>
    let onToggle: (Weekday) -> Void

    var body: some View {
        HStack(spacing: Spacing.xxs) {
            ForEach(Weekday.ordered(), id: \.self) { weekday in
                let isSelected = selection.contains(weekday)
                Button {
                    onToggle(weekday)
                } label: {
                    Text(weekday.veryShortName())
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(isSelected ? Color.accentColor : Color.secondary.opacity(0.15), in: .circle)
                        .foregroundStyle(isSelected ? Color.white : Color.primary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(weekday.shortName())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(.vertical, Spacing.xxs)
    }
}

// MARK: - Presentation

extension MedicationDraft.ScheduleKind {
    var title: String {
        switch self {
        case .fixedTimes: Localizable.string("scheduleKindFixedTimes")
        case .interval: Localizable.string("scheduleKindInterval")
        }
    }
}

#if DEBUG
    #Preview {
        Form {
            ScheduleSection(viewModel: MedicationFormViewModel(medication: .mock, dependencies: .mock))
            ScheduleSection(viewModel: MedicationFormViewModel(medication: .mock2, dependencies: .mock))
        }
    }
#endif

//
//  AdherenceSection.swift
//  MedReminder
//
//  Created by NJ Development on 13/12/26.
//

import Core
import DesignSystem
import SwiftUI

struct AdherenceSection: View {
    let adherence: Adherence
    let days: Int

    var body: some View {
        Section {
            if let rate = adherence.rate {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(rate, format: .percent.precision(.fractionLength(0)))
                        .font(.largeTitle.bold())
                    ProgressView(value: rate)
                        .tint(.green)
                    HStack {
                        counter(Localizable.string("doseTaken"), adherence.taken, .green)
                        counter(Localizable.string("doseSkipped"), adherence.skipped, .gray)
                        counter(Localizable.string("doseMissed"), adherence.missed, .orange)
                    }
                }
                .padding(.vertical, Spacing.xxs)
            } else {
                Text(Localizable.string("adherenceEmpty"))
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text(Localizable.string("adherenceHeader", days))
        }
    }

    private func counter(_ title: String, _ value: Int, _ color: Color) -> some View {
        VStack(alignment: .leading) {
            Text(value, format: .number)
                .font(.headline)
                .foregroundStyle(color)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#if DEBUG
    #Preview {
        List {
            AdherenceSection(adherence: Adherence(taken: 18, skipped: 2, missed: 4), days: 30)
            AdherenceSection(adherence: Adherence(taken: 0, skipped: 0, missed: 0), days: 30)
        }
    }
#endif

//
//  UpcomingDose+Mock.swift
//  Core
//
//  Created by NJ Development on 15/12/26.
//

#if DEBUG
    import Foundation

    public extension UpcomingDose {
        /// Overdue by half an hour, no patient.
        static let mock = UpcomingDose(
            medicationID: Medication.mock.id,
            medicationName: Medication.mock.name,
            dosage: Medication.mock.dosage,
            scheduledDate: .now.addingTimeInterval(-30 * 60),
            patientID: nil,
            patientName: nil,
            patientColor: nil
        )

        /// In two hours, for a patient.
        static let mock2 = UpcomingDose(
            medicationID: Medication.mock2.id,
            medicationName: Medication.mock2.name,
            dosage: Medication.mock2.dosage,
            scheduledDate: .now.addingTimeInterval(2 * 3600),
            patientID: Patient.mock.id,
            patientName: Patient.mock.name,
            patientColor: Patient.mock.color
        )

        /// In five hours, long name, another patient.
        static let mock3 = UpcomingDose(
            medicationID: Medication.longNameMock.id,
            medicationName: Medication.longNameMock.name,
            dosage: Medication.longNameMock.dosage,
            scheduledDate: .now.addingTimeInterval(5 * 3600),
            patientID: Patient.mock2.id,
            patientName: Patient.mock2.name,
            patientColor: Patient.mock2.color
        )

        /// Tomorrow morning, no patient.
        static let mock4 = UpcomingDose(
            medicationID: Medication.mock.id,
            medicationName: Medication.mock.name,
            dosage: Medication.mock.dosage,
            scheduledDate: .now.addingTimeInterval(14 * 3600)
        )

        static let mocks: [UpcomingDose] = [.mock, .mock2, .mock3]
    }

    /// Counts reloads, for tests.
    public actor WidgetReloaderMock: WidgetReloading {
        public private(set) var reloadCount = 0

        public init() {}

        public func reloadAll() async {
            reloadCount += 1
        }
    }
#endif

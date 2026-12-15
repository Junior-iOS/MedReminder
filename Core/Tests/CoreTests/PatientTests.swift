//
//  PatientTests.swift
//  CoreTests
//
//  Created by NJ Development on 14/12/26.
//

@testable import Core
import Foundation
import Testing

struct PatientTests {
    private let lucas = Patient(name: "Lucas", color: .blue)
    private let ana = Patient(name: "Ana", color: .pink)

    // MARK: - Name

    @Test
    func validatedName_trimsWhitespace() throws {
        #expect(try Patient.validatedName("  Lucas \n") == "Lucas")
    }

    @Test
    func validatedName_blank_throwsMissingName() {
        #expect(throws: PatientError.missingName) { try Patient.validatedName("   ") }
    }

    // MARK: - Color

    @Test
    func nextColor_picksFirstUnused() {
        #expect(PatientColor.next(after: []) == .blue)
        #expect(PatientColor.next(after: [.blue, .green]) == .teal)
    }

    @Test
    func nextColor_whenAllUsed_cyclesThroughPalette() {
        let used = PatientColor.allCases + [.blue]
        #expect(PatientColor.next(after: used) == PatientColor.allCases[1])
    }

    // MARK: - Filter

    @Test
    func filter_includesOnlyTheSelectedPatientsMedications() {
        let own = Medication(name: "A", dosage: "1", patientID: lucas.id, schedule: .interval(hours: 8), startDate: .now)
        let other = Medication(name: "B", dosage: "1", patientID: ana.id, schedule: .interval(hours: 8), startDate: .now)
        let unassigned = Medication(name: "C", dosage: "1", schedule: .interval(hours: 8), startDate: .now)

        #expect(PatientFilter.patient(lucas.id).includes(own))
        #expect(!PatientFilter.patient(lucas.id).includes(other))
        #expect(!PatientFilter.patient(lucas.id).includes(unassigned))
        #expect(PatientFilter.all.includes(unassigned))
    }

    @Test
    func filter_normalized_keepsExistingPatient() {
        #expect(PatientFilter.patient(lucas.id).normalized(for: [lucas, ana]) == .patient(lucas.id))
    }

    @Test
    func filter_normalized_fallsBackToAllForDeletedPatient() {
        #expect(PatientFilter.patient(UUID()).normalized(for: [lucas, ana]) == .all)
    }

    @Test
    func filter_storageValue_roundTrips() {
        #expect(PatientFilter(storageValue: PatientFilter.all.storageValue) == .all)
        #expect(PatientFilter(storageValue: PatientFilter.patient(lucas.id).storageValue) == .patient(lucas.id))
    }

    @Test(arguments: [nil, "", "garbage"])
    func filter_unreadableStorageValue_isAll(value: String?) {
        #expect(PatientFilter(storageValue: value) == .all)
    }

    @Test
    func filter_normalized_fallsBackToAllBelowTwoPatients() {
        #expect(PatientFilter.patient(lucas.id).normalized(for: [lucas]) == .all)
    }
}

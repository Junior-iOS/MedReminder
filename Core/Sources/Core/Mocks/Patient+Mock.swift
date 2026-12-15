//
//  Patient+Mock.swift
//  Core
//
//  Created by NJ Development on 14/12/26.
//

#if DEBUG
    import Foundation

    public extension Patient {
        static let mock = Patient(name: "Rafael", color: .blue)
        static let mock2 = Patient(name: "Mariana", color: .pink)

        static let mocks: [Patient] = [.mock2, .mock]
    }

    /// In-memory `PatientRepository` for previews and ViewModel tests.
    /// Unlike the real one, deleting doesn't touch medications.
    public actor PatientRepositoryMock: PatientRepository {
        public private(set) var patients: [UUID: Patient]
        /// When set, every call throws it.
        public var error: PersistenceError?

        public init(patients: [Patient] = Patient.mocks, error: PersistenceError? = nil) {
            self.patients = Dictionary(uniqueKeysWithValues: patients.map { ($0.id, $0) })
            self.error = error
        }

        public func setError(_ error: PersistenceError?) {
            self.error = error
        }

        // MARK: - PatientRepository

        public func fetchAll() async throws(PersistenceError) -> [Patient] {
            if let error { throw error }
            return patients.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }

        public func save(_ patient: Patient) async throws(PersistenceError) {
            if let error { throw error }
            patients[patient.id] = patient
        }

        public func delete(id: UUID) async throws(PersistenceError) {
            if let error { throw error }
            guard patients.removeValue(forKey: id) != nil else { throw .notFound }
        }
    }
#endif

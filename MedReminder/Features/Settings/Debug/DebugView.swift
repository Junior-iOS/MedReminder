//
//  DebugView.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

#if DEBUG
    import Core
    import SwiftUI

    struct DebugView: View {
        @State private var viewModel: DebugViewModel
        @State private var isConfirmingCrash = false

        init(dependencies: FeatureDependencies) {
            _viewModel = State(initialValue: DebugViewModel(dependencies: dependencies))
        }

        var body: some View {
            Form {
                actionsSection
                eventsSection
            }
            .navigationTitle(Localizable.string("settingsDebug"))
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { viewModel.loadEvents() }
        }

        // MARK: - Sections

        private var actionsSection: some View {
            Section {
                Button(Localizable.string("debugAddSamples")) {
                    Task { await viewModel.addSampleMedications() }
                }
                Button(Localizable.string("debugReschedule")) {
                    Task { await viewModel.rescheduleReminders() }
                }
                Button(Localizable.string("debugResetOnboarding"), role: .destructive) {
                    viewModel.resetOnboarding()
                }
                Button(Localizable.string("debugCrash"), role: .destructive) {
                    isConfirmingCrash = true
                }
                .confirmationDialog(
                    Localizable.string("debugCrash"),
                    isPresented: $isConfirmingCrash,
                    titleVisibility: .visible
                ) {
                    Button(Localizable.string("debugCrashConfirm"), role: .destructive) {
                        viewModel.crash()
                    }
                } message: {
                    Text(Localizable.string("debugCrashMessage"))
                }
            } footer: {
                if let message = viewModel.message {
                    Text(message)
                }
            }
        }

        private var eventsSection: some View {
            Section {
                if viewModel.events.isEmpty {
                    Text(Localizable.string("debugNoEvents"))
                        .foregroundStyle(.secondary)
                }
                ForEach(viewModel.events) { event in
                    VStack(alignment: .leading) {
                        Text(event.name)
                            .font(.subheadline.monospaced())
                        Text(event.parameters.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ", "))
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text(Localizable.string("debugEvents"))
            } footer: {
                Button(Localizable.string("debugClearEvents")) {
                    viewModel.clearEvents()
                }
            }
        }
    }

    #Preview {
        NavigationStack {
            DebugView(dependencies: .mock)
        }
    }
#endif

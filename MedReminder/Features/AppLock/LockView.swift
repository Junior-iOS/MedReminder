//
//  LockView.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import DesignSystem
import SwiftUI

/// Covers the whole app until the owner authenticates.
struct LockView: View {
    let viewModel: AppLockViewModel

    var body: some View {
        VStack(spacing: Spacing.lg) {
            Image(icon: .lockFill)
                .font(.system(size: 56))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)

            Text(Localizable.string("lockTitle"))
                .font(.title2.bold())

            Button(Localizable.string("lockUnlock")) {
                Task { await viewModel.unlock() }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(viewModel.isAuthenticating)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
        .task { await viewModel.unlock() }
    }
}

#if DEBUG
    #Preview {
        LockView(viewModel: AppLockViewModel(biometrics: BiometricAuthenticatorMock(error: .cancelled)))
    }
#endif

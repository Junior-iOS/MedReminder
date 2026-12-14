//
//  ProfileSection.swift
//  MedReminder
//
//  Created by NJ Development on 14/12/26.
//

import Core
import DesignSystem
import PhotosUI
import SwiftUI

struct ProfileSection: View {
    @Bindable var viewModel: SettingsViewModel
    @State private var photoItem: PhotosPickerItem?

    var body: some View {
        Section {
            HStack(spacing: Spacing.md) {
                // The picker label is `@Sendable`: hand it plain data, not the ViewModel.
                let photoData = viewModel.photoData
                PhotosPicker(selection: $photoItem, matching: .images) {
                    AvatarView(photoData: photoData)
                }
                .accessibilityLabel(Localizable.string("profileChoosePhoto"))
                .contextMenu {
                    if viewModel.photoData != nil {
                        Button(role: .destructive) {
                            Task { await viewModel.removePhoto() }
                        } label: {
                            Label(Localizable.string("profileRemovePhoto"), icon: .trash)
                        }
                    }
                }

                TextField(Localizable.string("profileName"), text: $viewModel.name)
                    .font(.title3)
                    .textContentType(.name)
                    .submitLabel(.done)
                    .onSubmit { Task { await viewModel.saveName() } }
            }
            .padding(.vertical, Spacing.xxs)
        }
        // Typing without tapping "Done" still keeps the name.
        .onDisappear { Task { await viewModel.saveName() } }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                await load(item)
                photoItem = nil
            }
        }
    }

    // MARK: - Helpers

    private func load(_ item: PhotosPickerItem) async {
        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                await viewModel.setPhoto(data)
            }
        } catch {
            Log.settings.error("Photo load failed: \(error.localizedDescription, privacy: .public)")
            viewModel.errorMessage = Localizable.string("photoInvalid")
        }
    }
}

// MARK: - AvatarView

private struct AvatarView: View {
    let photoData: Data?

    var body: some View {
        if let photoData, let image = UIImage(data: photoData) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 64, height: 64)
                .clipShape(.circle)
        } else {
            Image(icon: .personCropCircleFill)
                .resizable()
                .frame(width: 64, height: 64)
                .foregroundStyle(.secondary)
        }
    }
}

#if DEBUG
    #Preview {
        Form {
            ProfileSection(viewModel: SettingsViewModel(dependencies: .mock))
        }
    }
#endif

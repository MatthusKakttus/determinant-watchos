//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import SwiftUI

struct SpacesScreen: View {
    @Bindable var context: SpacesScreenViewModel.Context

    var body: some View {
        List {
            allSpacesRow
            if context.viewState.isLoading {
                ProgressView()
            } else if context.viewState.spaces.isEmpty {
                Text(WatchStrings.noSpaces).foregroundStyle(Color.compound.textSecondary)
            } else {
                ForEach(context.viewState.spaces) { space in
                    row(for: space)
                }
            }
        }
        .navigationTitle(WatchStrings.spaces)
    }

    private var allSpacesRow: some View {
        row(id: nil, name: WatchStrings.allSpaces, isSelected: !context.viewState.isLoading && context.viewState.selectedSpaceID == nil) {
            Image(compound: \.space).frame(width: 32, height: 32)
        } trailing: { }
    }

    private func row(for space: SpaceItem) -> some View {
        row(id: space.id, name: space.name, isSelected: context.viewState.selectedSpaceID == space.id) {
            AvatarView(name: space.name, mxcURL: space.avatarURL, size: 32)
        } trailing: {
            if space.hasUnread {
                UnreadDot(isMention: space.hasUnreadMentions)
            }
        }
    }

    private func row(id: String?, name: String, isSelected: Bool,
                     @ViewBuilder icon: () -> some View, @ViewBuilder trailing: () -> some View) -> some View {
        Button { context.send(viewAction: .selectSpace(id)) } label: {
            HStack(spacing: 8) {
                icon()
                Text(name).font(.headline).lineLimit(2)
                Spacer(minLength: 4)
                trailing()
                if isSelected {
                    Image(compound: \.check).foregroundStyle(Color.compound.iconAccentPrimary)
                }
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Previews

struct SpacesScreen_Previews: PreviewProvider {
    static let spaces = [
        SpaceItem(id: "1", name: "Climbing", avatarURL: nil, hasUnread: true, hasUnreadMentions: false),
        SpaceItem(id: "2", name: "Family", avatarURL: nil, hasUnread: true, hasUnreadMentions: true),
        SpaceItem(id: "3", name: "Matrix Community", avatarURL: nil, hasUnread: false, hasUnreadMentions: false)
    ]

    static var previews: some View {
        NavigationStack { SpacesScreen(context: makeViewModel(spaces: spaces).context) }
            .previewDisplayName("Spaces")
        NavigationStack { SpacesScreen(context: makeViewModel(spaces: spaces, selectedSpaceID: "2").context) }
            .previewDisplayName("Selected")
        NavigationStack { SpacesScreen(context: makeViewModel(spaces: []).context) }
            .previewDisplayName("No spaces")
        NavigationStack { SpacesScreen(context: makeViewModel(spaces: nil).context) }
            .previewDisplayName("Loading")
    }

    static func makeViewModel(spaces: [SpaceItem]?, selectedSpaceID: String? = nil) -> SpacesScreenViewModel {
        let viewModel = SpacesScreenViewModel(clientProxy: ClientProxyMock.preview, spaceSelection: SpaceSelection(userID: "preview"))
        viewModel.state.spaces = spaces ?? []
        viewModel.state.selectedSpaceID = selectedSpaceID
        viewModel.state.isLoading = spaces == nil
        return viewModel
    }
}

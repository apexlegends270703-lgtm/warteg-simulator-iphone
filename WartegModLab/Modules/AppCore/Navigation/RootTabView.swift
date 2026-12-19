import SwiftUI

struct RootTabView: View {
    @State private var selectedTab: AppTab = .home

    var body: some View {
        ZStack {
            AppTheme.backgroundPrimary.ignoresSafeArea()

            Group {
                switch selectedTab {
                case .home:
                    NavigationStack {
                        DashboardView { targetTab in
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedTab = targetTab
                            }
                        }
                    }
                case .inspector:
                    NavigationStack {
                        GameInspectorView()
                    }
                case .valueEditor:
                    NavigationStack {
                        ValueEditorView {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedTab = .history
                            }
                        }
                    }
                case .explorer:
                    NavigationStack {
                        ExplorerView { targetTab in
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedTab = targetTab
                            }
                        }
                    }
                case .history:
                    NavigationStack {
                        HistoryView()
                    }
                case .settings:
                    NavigationStack {
                        SettingsView()
                    }
                }
            }
            .transition(.opacity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomNavigationBar
        }
        .tint(AppTheme.accentBlueLight)
        .preferredColorScheme(.dark)
    }

    /// Custom dark iPhone-first tab bar keeping all 6 required destinations directly accessible
    /// without pushing History or Settings into UIKit's legacy "More" overflow tab.
    private var bottomNavigationBar: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(AppTheme.borderSubtle)
                .frame(height: 1)

            HStack(spacing: 0) {
                ForEach(AppTab.allCases) { tab in
                    let isSelected = selectedTab == tab
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            selectedTab = tab
                        }
                    } label: {
                        VStack(spacing: 4) {
                            ZStack {
                                if isSelected {
                                    Capsule()
                                        .fill(AppTheme.accentBlue.opacity(0.2))
                                        .frame(width: 44, height: 26)
                                }
                                Image(systemName: tab.systemImage)
                                    .font(.system(size: 15, weight: isSelected ? .bold : .medium))
                            }
                            .frame(height: 26)

                            Text(tab.label)
                                .font(.system(size: 10, weight: isSelected ? .bold : .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .foregroundStyle(isSelected ? AppTheme.accentBlueLight : AppTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .padding(.bottom, 6)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tab.navigationTitle)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 4)
            .background(AppTheme.backgroundSecondary.opacity(0.98))
        }
    }
}

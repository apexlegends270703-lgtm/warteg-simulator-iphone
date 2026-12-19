import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = SettingsViewModel()
    @State private var showResetConfirmation = false
    @State private var showClearHistoryConfirmation = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let statusMessage = viewModel.statusMessage {
                    feedbackBanner(statusMessage, color: AppTheme.statusSuccess)
                }

                if let errorMessage = viewModel.errorMessage {
                    feedbackBanner(errorMessage, color: AppTheme.statusDanger)
                }

                dataManagementSection

                integrationSection

                sandboxTransparencySection

                testDatasetControlsSection

                aboutSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(AppTheme.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .alert("Reset Local Test Dataset?", isPresented: $showResetConfirmation) {
            Button("Reset to Defaults", role: .destructive) {
                viewModel.resetTestDataset(in: modelContext)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Cash will reset to 5,000, Bank to 25,000, Income to 1,000, and Expenses to 500. A reset entry will be logged in History.")
        }
        .alert("Clear Modification History?", isPresented: $showClearHistoryConfirmation) {
            Button("Clear History", role: .destructive) {
                viewModel.clearHistory(in: modelContext)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes all stored history records inside Warteg Mod Lab.")
        }
    }

    private var dataManagementSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Data Management")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
                .textCase(.uppercase)
                .tracking(0.8)

            NavigationLink {
                BackupManagerView()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "externaldrive.badge.checkmark")
                        .font(.title3)
                        .foregroundStyle(AppTheme.accentBlueLight)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Backup & Restore Manager")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Create SHA-256 backups, import & export JSON")
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .labCard()
            }
            .buttonStyle(.plain)
        }
    }

    private var integrationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Original Game Integration")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
                .textCase(.uppercase)
                .tracking(0.8)

            IntegrationStatusBanner(message: viewModel.integrationMessage, showDisclosure: true)

            VStack(spacing: 10) {
                ForEach(viewModel.channels) { channel in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Label(channel.kind.rawValue, systemImage: channel.kind.systemImage)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.textPrimary)
                            Spacer()
                            LabBadgeView(
                                text: channel.availability.badgeText,
                                color: channel.availability.isAvailable ? AppTheme.statusSuccess : AppTheme.statusWarning
                            )
                        }
                        Text(channel.availability.message)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .padding(12)
                    .background(AppTheme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            .labCard()
        }
    }

    private var sandboxTransparencySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Sandbox & Research Integrity", systemImage: "lock.shield.fill")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
            Text("Target: \(viewModel.targetAppName). Warteg Mod Lab runs on non-jailbroken iPhone hardware without private container access, memory injection, or fake game claims. Only user-authorized files and local test datasets are analyzed.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .labCard()
    }

    private var testDatasetControlsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Local Test Dataset Controls")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
                .textCase(.uppercase)
                .tracking(0.8)

            VStack(spacing: 10) {
                Button {
                    showResetConfirmation = true
                } label: {
                    Label("Reset Test Dataset to Defaults", systemImage: "arrow.counterclockwise.circle")
                }
                .secondaryLabButton()

                Button {
                    showClearHistoryConfirmation = true
                } label: {
                    Label("Clear Modification History", systemImage: "trash")
                }
                .primaryLabButton(isDestructive: true)
            }
            .labCard()
        }
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Version")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text(viewModel.appVersion)
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            HStack {
                Text("Architecture")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text("MVVM • SwiftUI • SwiftData • CryptoKit")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            HStack {
                Text("Android Milestone 8")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                LabBadgeView(text: "GATED ON IPHONE", color: AppTheme.statusWarning)
            }
        }
        .labCard()
    }

    private func feedbackBanner(_ message: String, color: Color) -> some View {
        Text(message)
            .font(.caption.weight(.medium))
            .foregroundStyle(AppTheme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

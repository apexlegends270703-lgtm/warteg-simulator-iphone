import SwiftData
import SwiftUI

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = DashboardViewModel()
    var onSelectTab: (AppTab) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerSection

                if let errorMessage = viewModel.errorMessage {
                    errorBanner(errorMessage)
                }

                heroTotalAssetsCard

                HStack(spacing: 12) {
                    balanceMetricCard(
                        title: "Cash",
                        value: viewModel.cash,
                        subtitle: "On-hand balance",
                        icon: "banknote.fill",
                        tint: AppTheme.accentBlueLight
                    )
                    balanceMetricCard(
                        title: "Bank",
                        value: viewModel.bank,
                        subtitle: "Reserve account",
                        icon: "building.columns.fill",
                        tint: AppTheme.statusSuccess
                    )
                }

                economyStatisticsCard

                lastModificationCard

                IntegrationStatusBanner(message: viewModel.integrationMessage)

                applicationHealthCard

                quickActionsSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(AppTheme.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Warteg Mod Lab")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        viewModel.refresh(context: modelContext)
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(AppTheme.accentBlueLight)
                }
                .accessibilityLabel("Refresh dashboard")
            }
        }
        .refreshable {
            viewModel.refresh(context: modelContext)
        }
        .onAppear {
            viewModel.refresh(context: modelContext)
        }
    }

    private var headerSection: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Research Environment")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .textCase(.uppercase)
                    .tracking(0.8)

                Text(viewModel.dataSourceStatus.displayLabel)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
            }

            Spacer()

            if viewModel.isTestData {
                LabBadgeView(
                    text: "TEST DATA",
                    color: AppTheme.statusWarning,
                    systemImage: "flask.fill"
                )
            } else {
                LabBadgeView(
                    text: "USER EXPORT",
                    color: AppTheme.accentBlueLight,
                    systemImage: "doc.fill"
                )
            }
        }
    }

    private var heroTotalAssetsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Total Assets", systemImage: "chart.pie.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text("cash + bank")
                    .font(.caption2.monospaced())
                    .foregroundStyle(AppTheme.accentBlueLight)
            }

            Text(CurrencyFormatter.format(viewModel.totalAssets))
                .font(.system(size: 38, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(AppTheme.textPrimary)
                .contentTransition(.numericText())

            VStack(alignment: .leading, spacing: 6) {
                GeometryReader { proxy in
                    let width = proxy.size.width
                    let cashWidth = max(width * viewModel.cashShare, 6)
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(AppTheme.statusSuccess.opacity(0.65))
                            .frame(height: 8)
                        Capsule()
                            .fill(AppTheme.accentBarGradient)
                            .frame(width: min(cashWidth, width), height: 8)
                            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: viewModel.cashShare)
                    }
                }
                .frame(height: 8)

                HStack {
                    HStack(spacing: 6) {
                        Circle().fill(AppTheme.accentBlue).frame(width: 7, height: 7)
                        Text("Cash \(CurrencyFormatter.formatPercent(viewModel.cashShare))")
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        Circle().fill(AppTheme.statusSuccess).frame(width: 7, height: 7)
                        Text("Bank \(CurrencyFormatter.formatPercent(1 - viewModel.cashShare))")
                    }
                }
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusLarge, style: .continuous)
                .fill(AppTheme.heroCardGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusLarge, style: .continuous)
                .stroke(AppTheme.accentBlue.opacity(0.35), lineWidth: 1)
        )
    }

    private func balanceMetricCard(
        title: String,
        value: Double,
        subtitle: String,
        icon: String,
        tint: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
                Spacer()
                Text(title.uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(AppTheme.textSecondary)
                    .tracking(0.5)
            }

            Text(CurrencyFormatter.format(value))
                .font(.title2.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(AppTheme.textPrimary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .labCard()
    }

    private var economyStatisticsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Economy Statistics")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                LabBadgeView(text: "LOCAL MODEL", color: AppTheme.accentBlueLight)
            }

            HStack(spacing: 12) {
                statPill(
                    label: "Income",
                    value: CurrencyFormatter.format(viewModel.income),
                    color: AppTheme.statusSuccess
                )
                statPill(
                    label: "Expenses",
                    value: CurrencyFormatter.format(viewModel.expenses),
                    color: AppTheme.statusDanger
                )
                statPill(
                    label: "Net Flow",
                    value: CurrencyFormatter.formatDelta(viewModel.netCashFlow),
                    color: viewModel.netCashFlow >= 0 ? AppTheme.accentBlueLight : AppTheme.statusDanger
                )
            }

            Divider().background(AppTheme.borderSubtle)

            HStack {
                Text("Cash Coverage Ratio")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text(viewModel.expenses > 0 ? String(format: "%.1fx expenses", viewModel.liquidityRatio) : "No expenses recorded")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.textPrimary)
            }
        }
        .labCard()
    }

    private func statPill(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
            Text(value)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .fill(AppTheme.backgroundSecondary)
        )
    }

    private var lastModificationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Last Modification", systemImage: "clock.arrow.circlepath")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Button("View All") {
                    onSelectTab(.history)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.accentBlueLight)
            }

            if let field = viewModel.lastModificationField,
               let delta = viewModel.lastModificationDelta,
               let date = viewModel.lastModificationDate {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(field)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(CurrencyFormatter.formatTimestamp(date))
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    Text(CurrencyFormatter.formatDelta(delta))
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(delta >= 0 ? AppTheme.statusSuccess : AppTheme.statusDanger)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill((delta >= 0 ? AppTheme.statusSuccess : AppTheme.statusDanger).opacity(0.14))
                        )
                }
            } else {
                Text("No edits recorded yet. Open Value Editor to adjust the local test dataset.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .labCard()
    }

    private var applicationHealthCard: some View {
        let levelColor: Color = {
            switch viewModel.appHealthStatus.level {
            case .healthy: return AppTheme.statusSuccess
            case .warning: return AppTheme.statusWarning
            case .degraded: return AppTheme.statusDanger
            }
        }()

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Application Health", systemImage: "waveform.path.ecg")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                LabBadgeView(text: viewModel.appHealthStatus.level.label.uppercased(), color: levelColor)
            }

            healthRow(icon: "externaldrive.fill", label: "Persistence", value: viewModel.appHealthStatus.storageStatus)
            healthRow(icon: "checkmark.seal.fill", label: "Backup Integrity", value: viewModel.appHealthStatus.backupIntegritySummary)
            healthRow(icon: "lock.shield.fill", label: "Environment", value: viewModel.appHealthStatus.sandboxModeLabel)
        }
        .labCard()
    }

    private func healthRow(icon: String, label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(AppTheme.accentBlueLight)
                .frame(width: 18)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.textSecondary)
                Text(value)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textPrimary)
            }
            Spacer(minLength: 0)
        }
    }

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quick Workflows")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.textSecondary)
                .textCase(.uppercase)
                .tracking(0.8)

            HStack(spacing: 10) {
                Button {
                    onSelectTab(.valueEditor)
                } label: {
                    Label("Edit Values", systemImage: "slider.horizontal.3")
                }
                .primaryLabButton()

                Button {
                    onSelectTab(.inspector)
                } label: {
                    Label("Inspect Data", systemImage: "doc.text.magnifyingglass")
                }
                .secondaryLabButton()
            }
        }
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(AppTheme.statusDanger)
            Text(message)
                .font(.caption)
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .fill(AppTheme.statusDanger.opacity(0.14))
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .stroke(AppTheme.statusDanger.opacity(0.4), lineWidth: 1)
        )
    }
}

import SwiftData
import SwiftUI

struct ExplorerView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = ExplorerViewModel()
    var onSelectTab: (AppTab) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerBanner

                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(AppTheme.statusDanger)
                        .labCard()
                }

                allocationCard

                projectionCard

                schemaExplorerCard

                quickNavigationCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(AppTheme.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Explorer")
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            viewModel.load(from: modelContext)
        }
    }

    private var headerBanner: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Economy Analytics Explorer")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Pure local simulation on \(viewModel.snapshot.name)")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer()
            LabBadgeView(
                text: viewModel.snapshot.isTestData ? "TEST DATA" : "IMPORTED",
                color: viewModel.snapshot.isTestData ? AppTheme.statusWarning : AppTheme.accentBlueLight
            )
        }
        .labCard()
    }

    private var allocationCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Asset Allocation & Metrics", systemImage: "chart.bar.xaxis")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            HStack(spacing: 12) {
                metricBox(
                    title: "Cash Share",
                    value: String(format: "%.1f%%", viewModel.report.cashSharePercent),
                    color: AppTheme.accentBlueLight
                )
                metricBox(
                    title: "Bank Share",
                    value: String(format: "%.1f%%", viewModel.report.bankSharePercent),
                    color: AppTheme.statusSuccess
                )
                metricBox(
                    title: "Expense Ratio",
                    value: CurrencyFormatter.formatPercent(viewModel.report.expenseToIncomeRatio),
                    color: viewModel.report.expenseToIncomeRatio > 1 ? AppTheme.statusDanger : AppTheme.statusWarning
                )
            }

            Divider().background(AppTheme.borderSubtle)

            VStack(alignment: .leading, spacing: 6) {
                ForEach(viewModel.report.healthNotes, id: \.self) { note in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.accentBlueLight)
                            .padding(.top, 2)
                        Text(note)
                            .font(.caption)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }
        }
        .labCard()
    }

    private var projectionCard: some View {
        let finalPoint = viewModel.projectionPoints.last
        let maxAsset = max(viewModel.projectionPoints.map(\.projectedAssets).max() ?? 1, 1)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Net Flow Projection", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text("Read-only simulation")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Picker("Horizon", selection: Binding(
                get: { viewModel.selectedHorizon },
                set: { viewModel.updateHorizon($0) }
            )) {
                ForEach(viewModel.availableHorizons, id: \.self) { days in
                    Text("\(days)d").tag(days)
                }
            }
            .pickerStyle(.segmented)

            if let finalPoint {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Projected Total (Period \(finalPoint.period))")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                        Text(CurrencyFormatter.format(finalPoint.projectedAssets))
                            .font(.title2.weight(.bold).monospacedDigit())
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    Spacer()
                    Text(CurrencyFormatter.formatDelta(finalPoint.cumulativeNetFlow))
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(finalPoint.cumulativeNetFlow >= 0 ? AppTheme.statusSuccess : AppTheme.statusDanger)
                }
            }

            // Pure SwiftUI bar trend chart with zero third-party chart dependencies.
            GeometryReader { geo in
                let sampled = sampledPoints(maxBars: 14)
                let barSpacing: CGFloat = 4
                let barWidth = max((geo.size.width - CGFloat(max(sampled.count - 1, 0)) * barSpacing) / CGFloat(max(sampled.count, 1)), 4)

                HStack(alignment: .bottom, spacing: barSpacing) {
                    ForEach(sampled) { point in
                        let normalizedHeight = CGFloat(point.projectedAssets / maxAsset)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(viewModel.report.netFlow >= 0 ? AppTheme.accentBarGradient : LinearGradient(colors: [AppTheme.statusDanger, AppTheme.statusWarning], startPoint: .bottom, endPoint: .top))
                            .frame(width: barWidth, height: max(normalizedHeight * (geo.size.height - 8), 4))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
            .frame(height: 110)
            .padding(.top, 4)

            HStack {
                Text("Now: \(CurrencyFormatter.formatCompact(viewModel.snapshot.totalAssets))")
                Spacer()
                Text("End: \(CurrencyFormatter.formatCompact(finalPoint?.projectedAssets ?? viewModel.snapshot.totalAssets))")
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(AppTheme.textSecondary)
        }
        .labCard()
    }

    private var schemaExplorerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Dataset Schema & Keys", systemImage: "chevron.left.forwardslash.chevron.right")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            ForEach(EconomyField.allCases) { field in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(field.jsonKey)
                            .font(.caption.monospaced().weight(.semibold))
                            .foregroundStyle(AppTheme.accentBlueLight)
                        Text(field.subtitle)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(CurrencyFormatter.format(viewModel.snapshot.value(for: field)))
                            .font(.caption.weight(.bold).monospacedDigit())
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(field.isEditable ? "Editable" : "Computed")
                            .font(.caption2)
                            .foregroundStyle(field.isEditable ? AppTheme.statusSuccess : AppTheme.textSecondary)
                    }
                }
                .padding(10)
                .background(AppTheme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .labCard()
    }

    private var quickNavigationCard: some View {
        HStack(spacing: 10) {
            NavigationLink {
                BackupManagerView()
            } label: {
                Label("Backups", systemImage: "externaldrive.badge.checkmark")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                            .fill(AppTheme.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                            .stroke(AppTheme.borderSubtle, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)

            Button {
                onSelectTab(.inspector)
            } label: {
                Label("File Inspector", systemImage: "doc.text.magnifyingglass")
            }
            .primaryLabButton()
        }
    }

    private func metricBox(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(AppTheme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func sampledPoints(maxBars: Int) -> [ProjectionPoint] {
        let all = viewModel.projectionPoints
        guard all.count > maxBars else { return all }
        let step = Double(all.count - 1) / Double(maxBars - 1)
        return (0..<maxBars).map { idx in
            let sourceIdx = min(Int(round(Double(idx) * step)), all.count - 1)
            return all[sourceIdx]
        }
    }
}

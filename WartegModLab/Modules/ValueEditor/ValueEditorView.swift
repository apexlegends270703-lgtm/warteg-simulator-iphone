import SwiftData
import SwiftUI

struct ValueEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = ValueEditorViewModel()
    var onOpenHistory: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                testDataNotice

                searchField

                if let statusMessage = viewModel.statusMessage {
                    feedbackBanner(message: statusMessage, color: AppTheme.statusSuccess, icon: "checkmark.circle.fill")
                }

                if let errorMessage = viewModel.errorMessage {
                    feedbackBanner(message: errorMessage, color: AppTheme.statusDanger, icon: "exclamationmark.triangle.fill")
                }

                if viewModel.filteredFields.isEmpty {
                    emptySearchState
                } else {
                    ForEach(viewModel.filteredFields) { field in
                        if field == .totalAssets {
                            totalAssetsReadOnlyCard
                        } else {
                            editableFieldCard(field)
                        }
                    }
                }

                if viewModel.hasPendingChanges {
                    changePreviewCard
                }

                noteAndActionsCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(AppTheme.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Value Editor")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            _ = viewModel.undoLastChange(in: modelContext)
                        }
                    } label: {
                        Image(systemName: "arrow.uturn.backward.circle")
                            .foregroundStyle(viewModel.canUndo ? AppTheme.accentBlueLight : AppTheme.textSecondary.opacity(0.45))
                    }
                    .disabled(!viewModel.canUndo)
                    .accessibilityLabel("Undo last change")

                    Button {
                        onOpenHistory()
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                            .foregroundStyle(AppTheme.accentBlueLight)
                    }
                    .accessibilityLabel("View modification history")
                }
            }
        }
        .onAppear {
            viewModel.load(from: modelContext)
        }
    }

    private var testDataNotice: some View {
        HStack(spacing: 10) {
            LabBadgeView(text: "TEST DATA", color: AppTheme.statusWarning, systemImage: "flask.fill")
            Text("Changes apply only to the authorized local dataset.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .fill(AppTheme.surfaceCharcoal)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .stroke(AppTheme.borderSubtle, lineWidth: 1)
        )
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.textSecondary)
            TextField("Search field or numeric value (e.g. cash, 5000)", text: $viewModel.searchQuery)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(AppTheme.textPrimary)
            if !viewModel.searchQuery.isEmpty {
                Button {
                    viewModel.searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .fill(AppTheme.backgroundSecondary)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .stroke(AppTheme.borderSubtle, lineWidth: 1)
        )
    }

    private func editableFieldCard(_ field: EconomyField) -> some View {
        let error = viewModel.fieldErrors[field]
        let currentVal = viewModel.currentSnapshot.value(for: field)
        let binding = Binding<String>(
            get: { viewModel.input(for: field) },
            set: { viewModel.setInput($0, for: field) }
        )

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(field.displayName, systemImage: field.systemImage)
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text(field.jsonKey)
                    .font(.caption2.monospaced())
                    .foregroundStyle(AppTheme.accentBlueLight)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(AppTheme.accentBlue.opacity(0.14), in: Capsule())
            }

            Text("\(field.subtitle) • Stored: \(CurrencyFormatter.format(currentVal))")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            TextField("Enter \(field.displayName.lowercased()) value", text: binding)
                .keyboardType(.decimalPad)
                .font(.title3.weight(.semibold).monospacedDigit())
                .foregroundStyle(AppTheme.textPrimary)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                        .fill(AppTheme.backgroundSecondary)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                        .stroke(error == nil ? AppTheme.borderSubtle : AppTheme.statusDanger, lineWidth: 1)
                )

            if let error {
                Label(error, systemImage: "exclamationmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(AppTheme.statusDanger)
            }

            HStack(spacing: 8) {
                quickPresetButton("+1,000") { viewModel.adjustField(field, by: 1000) }
                quickPresetButton("+10,000") { viewModel.adjustField(field, by: 10000) }
                quickPresetButton("-500") { viewModel.adjustField(field, by: -500) }
                quickPresetButton("Zero") { viewModel.setInput("0", for: field) }
            }
        }
        .labCard()
    }

    private func quickPresetButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption2.weight(.semibold).monospacedDigit())
                .foregroundStyle(AppTheme.accentBlueLight)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(AppTheme.surfaceElevated, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(AppTheme.borderSubtle, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private var totalAssetsReadOnlyCard: some View {
        let currentTotal = viewModel.currentSnapshot.totalAssets
        let previewTotal = viewModel.proposedTotalAssets
        let delta = previewTotal - currentTotal

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Total Assets", systemImage: "chart.pie.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                LabBadgeView(text: "COMPUTED", color: AppTheme.accentBlueLight)
            }

            Text("total_assets = cash + bank")
                .font(.caption2.monospaced())
                .foregroundStyle(AppTheme.textSecondary)

            HStack(alignment: .firstTextBaseline) {
                Text(CurrencyFormatter.format(previewTotal))
                    .font(.title.weight(.bold).monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                if abs(delta) > 0.0001 {
                    Text(CurrencyFormatter.formatDelta(delta))
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(delta >= 0 ? AppTheme.statusSuccess : AppTheme.statusDanger)
                }
            }
        }
        .labCard(elevated: true)
    }

    private var changePreviewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Preview Changes", systemImage: "eye.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                LabBadgeView(text: "\(viewModel.pendingChanges.count) PENDING", color: AppTheme.accentBlueLight)
            }

            ForEach(viewModel.pendingChanges) { change in
                HStack {
                    Text(change.field.displayName)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.textPrimary)
                    Spacer()
                    Text("\(CurrencyFormatter.format(change.previousValue)) → \(CurrencyFormatter.format(change.proposedValue))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(CurrencyFormatter.formatDelta(change.delta))
                        .font(.caption.weight(.bold).monospacedDigit())
                        .foregroundStyle(change.delta >= 0 ? AppTheme.statusSuccess : AppTheme.statusDanger)
                }
            }
        }
        .labCard(elevated: true)
    }

    private var noteAndActionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Optional research note (saved to History)", text: $viewModel.editNote)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                        .fill(AppTheme.backgroundSecondary)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                        .stroke(AppTheme.borderSubtle, lineWidth: 1)
                )

            HStack(spacing: 10) {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        _ = viewModel.applyChanges(in: modelContext)
                    }
                } label: {
                    if viewModel.isSaving {
                        ProgressView()
                            .tint(AppTheme.textPrimary)
                    } else {
                        Label("Apply Changes", systemImage: "checkmark.circle.fill")
                    }
                }
                .primaryLabButton()
                .disabled(!viewModel.hasPendingChanges || viewModel.hasValidationErrors || viewModel.isSaving)

                Button {
                    viewModel.revertPendingInputs()
                } label: {
                    Text("Reset Draft")
                }
                .secondaryLabButton()
                .disabled(!viewModel.hasPendingChanges && !viewModel.hasValidationErrors)
            }
        }
        .labCard()
    }

    private var emptySearchState: some View {
        VStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.title2)
                .foregroundStyle(AppTheme.textSecondary)
            Text("No matching fields")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
            Text("Try searching for cash, bank, income, expenses, or a stored value.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .labCard()
    }

    private func feedbackBanner(message: String, color: Color, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(message)
                .font(.caption.weight(.medium))
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .fill(color.opacity(0.14))
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                .stroke(color.opacity(0.4), lineWidth: 1)
        )
    }
}

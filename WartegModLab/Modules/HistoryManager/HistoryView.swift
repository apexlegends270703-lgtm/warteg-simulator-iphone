import SwiftData
import SwiftUI

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = HistoryViewModel()
    @State private var recordToRevert: ModificationRecord?
    @State private var showClearConfirmation = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                filterControls

                if let statusMessage = viewModel.statusMessage {
                    infoBanner(statusMessage, color: AppTheme.statusSuccess)
                }

                if let errorMessage = viewModel.errorMessage {
                    infoBanner(errorMessage, color: AppTheme.statusDanger)
                }

                if viewModel.filteredRecords.isEmpty {
                    emptyState
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(viewModel.filteredRecords) { record in
                            recordCard(record)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(AppTheme.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if !viewModel.records.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear") {
                        showClearConfirmation = true
                    }
                    .foregroundStyle(AppTheme.statusDanger)
                }
            }
        }
        .confirmationDialog(
            "Revert Field Value?",
            isPresented: Binding(
                get: { recordToRevert != nil },
                set: { if !$0 { recordToRevert = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let record = recordToRevert {
                Button("Revert \(record.fieldName) to \(CurrencyFormatter.format(record.previousValue))") {
                    viewModel.revertRecord(record, in: modelContext)
                    recordToRevert = nil
                }
            }
            Button("Cancel", role: .cancel) { recordToRevert = nil }
        } message: {
            Text("This updates only the authorized local test dataset and records an undo entry.")
        }
        .alert("Clear Modification History?", isPresented: $showClearConfirmation) {
            Button("Clear All", role: .destructive) {
                viewModel.clearAllHistory(in: modelContext)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All audit log entries will be deleted locally. Your current dataset values will stay unchanged.")
        }
        .onAppear {
            viewModel.load(from: modelContext)
        }
    }

    private var filterControls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(AppTheme.textSecondary)
                TextField("Search field or note...", text: $viewModel.searchQuery)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundStyle(AppTheme.textPrimary)
                if !viewModel.searchQuery.isEmpty {
                    Button { viewModel.searchQuery = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }
            .padding(11)
            .background(AppTheme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(AppTheme.borderSubtle, lineWidth: 1)
            )

            Picker("Filter", selection: $viewModel.selectedFilter) {
                ForEach(HistoryFilterAction.allCases) { filter in
                    Text(filter.rawValue).tag(filter)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private func recordCard(_ record: ModificationRecord) -> some View {
        let badgeColor: Color = {
            switch record.actionType {
            case "undo": return AppTheme.statusWarning
            case "restore": return AppTheme.accentBlueLight
            case "import": return AppTheme.statusSuccess
            case "reset": return AppTheme.statusDanger
            default: return AppTheme.accentBlue
            }
        }()

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(record.fieldName)
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                LabBadgeView(text: record.actionType.uppercased(), color: badgeColor)
                Spacer()
                Text(CurrencyFormatter.formatDelta(record.delta))
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(record.delta >= 0 ? AppTheme.statusSuccess : AppTheme.statusDanger)
            }

            HStack {
                Text("\(CurrencyFormatter.format(record.previousValue)) → \(CurrencyFormatter.format(record.newValue))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text(CurrencyFormatter.formatTimestamp(record.timestamp))
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            if !record.note.isEmpty {
                Text(record.note)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            if let field = EconomyField(rawValue: record.fieldKey), field.isEditable {
                HStack {
                    Text(record.datasetName)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary.opacity(0.8))
                    Spacer()
                    Button {
                        recordToRevert = record
                    } label: {
                        Label("Revert", systemImage: "arrow.uturn.backward")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.accentBlueLight)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .labCard()
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 36))
                .foregroundStyle(AppTheme.accentBlueLight)
            Text("No Modification History")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
            Text("Edits, undos, restores, and JSON imports will appear here automatically.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .labCard()
    }

    private func infoBanner(_ message: String, color: Color) -> some View {
        Text(message)
            .font(.caption.weight(.medium))
            .foregroundStyle(AppTheme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct BackupManagerView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = BackupManagerViewModel()
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var backupToRestore: BackupRecord?
    @State private var backupToDelete: BackupRecord?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                createBackupCard

                importExportCard

                if let statusMessage = viewModel.statusMessage {
                    statusBanner(statusMessage, color: AppTheme.statusSuccess, icon: "checkmark.circle.fill")
                }

                if let errorMessage = viewModel.errorMessage {
                    statusBanner(errorMessage, color: AppTheme.statusDanger, icon: "exclamationmark.triangle.fill")
                }

                backupListSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(AppTheme.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Backup & Restore")
        .navigationBarTitleDisplayMode(.large)
        .fileExporter(
            isPresented: $showExporter,
            document: viewModel.exportDocument,
            contentType: .json,
            defaultFilename: "warteg_mod_lab_dataset.json"
        ) { result in
            switch result {
            case .success(let url):
                viewModel.statusMessage = "Exported JSON to \(url.lastPathComponent)."
            case .failure(let error):
                viewModel.errorMessage = "JSON export failed: \(error.localizedDescription)"
            }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    viewModel.importJSON(from: url, in: modelContext)
                }
            case .failure(let error):
                viewModel.errorMessage = "JSON import failed: \(error.localizedDescription)"
            }
        }
        .alert(
            "Restore Backup?",
            isPresented: Binding(
                get: { backupToRestore != nil },
                set: { if !$0 { backupToRestore = nil } }
            )
        ) {
            if let backup = backupToRestore {
                Button("Restore") {
                    viewModel.restore(backup, in: modelContext)
                    backupToRestore = nil
                }
            }
            Button("Cancel", role: .cancel) { backupToRestore = nil }
        } message: {
            Text("The SHA-256 digest will be verified before overwriting your active local test dataset.")
        }
        .alert(
            "Delete Backup?",
            isPresented: Binding(
                get: { backupToDelete != nil },
                set: { if !$0 { backupToDelete = nil } }
            )
        ) {
            if let backup = backupToDelete {
                Button("Delete", role: .destructive) {
                    viewModel.delete(backup, in: modelContext)
                    backupToDelete = nil
                }
            }
            Button("Cancel", role: .cancel) { backupToDelete = nil }
        } message: {
            Text("This permanently removes the selected local backup snapshot.")
        }
        .onAppear {
            viewModel.load(from: modelContext)
        }
    }

    private var createBackupCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Create Local Backup", systemImage: "externaldrive.badge.plus")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                LabBadgeView(text: "SHA-256", color: AppTheme.accentBlueLight)
            }

            TextField("Optional backup label (e.g. Before lunch test)", text: $viewModel.customBackupLabel)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)
                .padding(12)
                .background(AppTheme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(AppTheme.borderSubtle, lineWidth: 1)
                )

            Button {
                viewModel.createBackup(in: modelContext)
            } label: {
                Label("Create Verified Backup", systemImage: "checkmark.shield.fill")
            }
            .primaryLabButton()
        }
        .labCard()
    }

    private var importExportCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("JSON Import & Export", systemImage: "arrow.up.arrow.down.square")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            HStack(spacing: 10) {
                Button {
                    if viewModel.prepareExportDocument(from: modelContext) != nil {
                        showExporter = true
                    }
                } label: {
                    Label("Export JSON", systemImage: "square.and.arrow.up")
                }
                .secondaryLabButton()

                Button {
                    showImporter = true
                } label: {
                    Label("Import JSON", systemImage: "square.and.arrow.down")
                }
                .secondaryLabButton()
            }
        }
        .labCard()
    }

    private var backupListSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Saved Backups (\(viewModel.backups.count))")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                if !viewModel.backups.isEmpty {
                    Button("Verify All") {
                        viewModel.verifyAll()
                        let invalidCount = viewModel.integrityStatusByID.values.filter { !$0 }.count
                        if invalidCount == 0 {
                            viewModel.statusMessage = "All \(viewModel.backups.count) backup(s) passed SHA-256 verification."
                        } else {
                            viewModel.errorMessage = "\(invalidCount) backup(s) failed SHA-256 integrity verification."
                        }
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.accentBlueLight)
                }
            }

            if viewModel.backups.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "externaldrive")
                        .font(.title2)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("No backups yet")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Create a verified snapshot before running economy experiments.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .labCard()
            } else {
                ForEach(viewModel.backups) { backup in
                    let isVerified = viewModel.integrityStatusByID[backup.id] ?? true
                    backupCard(backup, isVerified: isVerified)
                }
            }
        }
    }

    private func backupCard(_ backup: BackupRecord, isVerified: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(backup.label)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(CurrencyFormatter.formatTimestamp(backup.createdAt))
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                LabBadgeView(
                    text: isVerified ? "VERIFIED" : "CORRUPTED",
                    color: isVerified ? AppTheme.statusSuccess : AppTheme.statusDanger,
                    systemImage: isVerified ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
                )
            }

            HStack(spacing: 14) {
                Text("Cash: \(CurrencyFormatter.format(backup.cashSnapshot))")
                Text("Bank: \(CurrencyFormatter.format(backup.bankSnapshot))")
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(AppTheme.textPrimary)

            Text("SHA-256: \(backup.shortDigest)…")
                .font(.caption2.monospaced())
                .foregroundStyle(AppTheme.textSecondary)

            HStack(spacing: 10) {
                Button {
                    backupToRestore = backup
                } label: {
                    Label("Restore", systemImage: "arrow.counterclockwise")
                }
                .secondaryLabButton()
                .disabled(!isVerified)

                Button(role: .destructive) {
                    backupToDelete = backup
                } label: {
                    Label("Delete", systemImage: "trash")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.statusDanger)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(AppTheme.statusDanger.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(AppTheme.statusDanger.opacity(0.35), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .labCard()
    }

    private func statusBanner(_ message: String, color: Color, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(message)
                .font(.caption)
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
        }
        .padding(12)
        .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

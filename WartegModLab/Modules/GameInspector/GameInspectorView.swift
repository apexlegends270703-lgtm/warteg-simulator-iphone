import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct GameInspectorView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = GameInspectorViewModel()
    @State private var showFileImporter = false

    private let supportedTypes: [UTType] = [
        .json,
        .commaSeparatedText,
        .sqliteDatabase,
        .sqlite3Database,
        .genericDatabase
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                importControlsCard

                if viewModel.isLoading {
                    ProgressView("Parsing authorized file...")
                        .tint(AppTheme.accentBlueLight)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                        .labCard()
                }

                if let errorMessage = viewModel.errorMessage {
                    statusBanner(text: errorMessage, color: AppTheme.statusDanger, icon: "exclamationmark.triangle.fill")
                }

                if let statusMessage = viewModel.statusMessage {
                    statusBanner(text: statusMessage, color: AppTheme.statusSuccess, icon: "checkmark.circle.fill")
                }

                if let inspection = viewModel.currentInspection {
                    fileMetadataCard(inspection)

                    Picker("Inspector View", selection: $viewModel.selectedMode) {
                        ForEach(InspectorTabMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    switch viewModel.selectedMode {
                    case .keyValue:
                        keyValueSection
                    case .structure:
                        structureSection(inspection)
                    case .numericSearch:
                        numericSearchSection
                    case .compare:
                        comparisonSection
                    }
                } else if !viewModel.isLoading {
                    emptyStateView
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(AppTheme.backgroundPrimary.ignoresSafeArea())
        .navigationTitle("Data Inspector")
        .navigationBarTitleDisplayMode(.large)
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: supportedTypes,
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let firstURL = urls.first {
                    viewModel.importFile(from: firstURL)
                }
            case .failure(let error):
                viewModel.errorMessage = "File selection failed: \(error.localizedDescription)"
            }
        }
        .toolbar {
            if viewModel.currentInspection != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear") {
                        withAnimation {
                            viewModel.clearInspection()
                        }
                    }
                    .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }

    private var importControlsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Authorized File Sources", systemImage: "folder.badge.gearshape")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                LabBadgeView(text: "READ-ONLY", color: AppTheme.accentBlueLight)
            }

            Text("Inspect JSON, CSV, or accessible SQLite databases selected via Apple's Document Picker.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            Button {
                showFileImporter = true
            } label: {
                Label("Pick Authorized File", systemImage: "doc.badge.plus")
            }
            .primaryLabButton()

            HStack(spacing: 10) {
                Button {
                    viewModel.loadBundledSampleJSON()
                } label: {
                    Label("Sample JSON", systemImage: "curlybraces")
                }
                .secondaryLabButton()

                Button {
                    viewModel.loadBundledSampleCSV()
                } label: {
                    Label("Sample CSV", systemImage: "tablecells")
                }
                .secondaryLabButton()
            }
        }
        .labCard()
    }

    private func fileMetadataCard(_ result: InspectedDatasetResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(result.fileName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("\(result.format.rawValue) • \(result.fileSizeBytes) bytes • \(result.entries.count) entries")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                if result.isSampleData {
                    LabBadgeView(text: "TEST DATA", color: AppTheme.statusWarning)
                } else {
                    LabBadgeView(text: result.format.rawValue, color: AppTheme.accentBlueLight)
                }
            }

            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.statusSuccess)
                Text("SHA-256: \(result.shortDigest)…")
                    .font(.caption2.monospaced())
                    .foregroundStyle(AppTheme.textSecondary)
            }

            if !result.sqliteTables.isEmpty {
                Divider().background(AppTheme.borderSubtle)
                VStack(alignment: .leading, spacing: 4) {
                    Text("SQLite Tables (\(result.sqliteTables.count))")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(AppTheme.textSecondary)
                    ForEach(result.sqliteTables) { table in
                        Text("• \(table.tableName) (\(table.rowCount) rows, \(table.columns.count) columns)")
                            .font(.caption.monospaced())
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                }
            }
        }
        .labCard(elevated: true)
    }

    private var keyValueSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            searchBar(text: $viewModel.keySearchQuery, placeholder: "Filter key, path, or value...")

            if viewModel.filteredKeyValueEntries.isEmpty {
                inlineEmptyMessage("No key-value entries match your filter.")
            } else {
                VStack(spacing: 8) {
                    ForEach(viewModel.filteredKeyValueEntries) { entry in
                        HStack(alignment: .top, spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(entry.path)
                                    .font(.caption.monospaced().weight(.semibold))
                                    .foregroundStyle(AppTheme.accentBlueLight)
                                Text(entry.typeLabel)
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            Spacer()
                            Text(entry.rawValue)
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(AppTheme.textPrimary)
                                .multilineTextAlignment(.trailing)
                        }
                        .padding(10)
                        .background(AppTheme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }
        }
        .labCard()
    }

    private func structureSection(_ inspection: InspectedDatasetResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Data Structure Tree", systemImage: "list.bullet.indent")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            ForEach(inspection.rootNodes) { node in
                InspectorNodeRow(node: node, depth: 0)
            }
        }
        .labCard()
    }

    private var numericSearchSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            searchBar(text: $viewModel.numericSearchQuery, placeholder: "Search numeric value or key (e.g. 5000)")

            HStack(spacing: 10) {
                TextField("Min value", text: $viewModel.minNumericFilter)
                    .keyboardType(.decimalPad)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(10)
                    .background(AppTheme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                TextField("Max value", text: $viewModel.maxNumericFilter)
                    .keyboardType(.decimalPad)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(10)
                    .background(AppTheme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }

            if viewModel.filteredNumericEntries.isEmpty {
                inlineEmptyMessage("No numeric entries matched your search or range.")
            } else {
                ForEach(viewModel.filteredNumericEntries) { entry in
                    HStack {
                        Text(entry.path)
                            .font(.caption.monospaced())
                            .foregroundStyle(AppTheme.textSecondary)
                        Spacer()
                        Text(CurrencyFormatter.format(entry.numericValue ?? 0))
                            .font(.subheadline.weight(.bold).monospacedDigit())
                            .foregroundStyle(AppTheme.accentBlueLight)
                    }
                    .padding(10)
                    .background(AppTheme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
        .labCard()
    }

    private var comparisonSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Before / After Comparison", systemImage: "arrow.left.arrow.right")
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
            }

            HStack(spacing: 10) {
                Button {
                    viewModel.captureBaseline()
                } label: {
                    Label("Set Baseline", systemImage: "pin.fill")
                }
                .secondaryLabButton()

                Button {
                    if let dataset = try? PersistenceController.ensureSeedDataset(in: modelContext) {
                        viewModel.compareWithLocalDataset(dataset)
                    }
                } label: {
                    Label("vs Local Data", systemImage: "square.stack.3d.up")
                }
                .secondaryLabButton()
            }

            if let baseline = viewModel.baselineInspection {
                Text("Baseline: \(baseline.fileName)")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)

                let nonUnchanged = viewModel.comparisonDiffs.filter { $0.kind != .unchanged }
                if nonUnchanged.isEmpty {
                    inlineEmptyMessage("No differences detected between baseline and current inspection.")
                } else {
                    ForEach(nonUnchanged) { diff in
                        diffRow(diff)
                    }
                }
            } else {
                inlineEmptyMessage("Tap 'Set Baseline' or 'vs Local Data', then inspect a modified file to compare changes.")
            }
        }
        .labCard()
    }

    private func diffRow(_ diff: ComparisonDiffItem) -> some View {
        let color: Color = {
            switch diff.kind {
            case .added: return AppTheme.statusSuccess
            case .removed: return AppTheme.statusDanger
            case .modified: return AppTheme.statusWarning
            case .unchanged: return AppTheme.textSecondary
            }
        }()

        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(diff.path)
                    .font(.caption.monospaced().weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                LabBadgeView(text: diff.kind.rawValue, color: color)
            }
            HStack {
                Text(diff.beforeValue ?? "—")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(AppTheme.textSecondary)
                Image(systemName: "arrow.right")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textSecondary)
                Text(diff.afterValue ?? "—")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(color)
            }
        }
        .padding(10)
        .background(AppTheme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 38))
                .foregroundStyle(AppTheme.accentBlueLight)
            Text("No File Loaded")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)
            Text("Pick a JSON, CSV, or accessible SQLite file you own, or load a clearly labeled sample dataset above.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .labCard()
    }

    private func searchBar(text: Binding<String>, placeholder: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.textSecondary)
            TextField(placeholder, text: text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(AppTheme.textPrimary)
            if !text.wrappedValue.isEmpty {
                Button { text.wrappedValue = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
        .padding(10)
        .background(AppTheme.backgroundSecondary, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func inlineEmptyMessage(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(AppTheme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
    }

    private func statusBanner(text: String, color: Color, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(text)
                .font(.caption)
                .foregroundStyle(AppTheme.textPrimary)
            Spacer()
        }
        .padding(12)
        .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct InspectorNodeRow: View {
    let node: InspectorNode
    let depth: Int
    @State private var isExpanded: Bool

    init(node: InspectorNode, depth: Int) {
        self.node = node
        self.depth = depth
        self._isExpanded = State(initialValue: depth < 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let children = node.children, !children.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        isExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(AppTheme.accentBlueLight)
                            .frame(width: 12)
                        Text(node.key)
                            .font(.caption.monospaced().weight(.semibold))
                            .foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                        Text(node.valuePreview)
                            .font(.caption2.monospaced())
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .padding(.vertical, 6)
                    .padding(.leading, CGFloat(depth) * 14)
                }
                .buttonStyle(.plain)

                if isExpanded {
                    ForEach(children) { child in
                        InspectorNodeRow(node: child, depth: depth + 1)
                    }
                }
            } else {
                HStack(spacing: 6) {
                    Circle()
                        .fill(node.numericValue != nil ? AppTheme.accentBlueLight : AppTheme.borderSubtle)
                        .frame(width: 5, height: 5)
                        .padding(.leading, 4)
                    Text(node.key)
                        .font(.caption.monospaced())
                        .foregroundStyle(AppTheme.textSecondary)
                    Spacer()
                    Text(node.valuePreview)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(node.numericValue != nil ? AppTheme.accentBlueLight : AppTheme.textPrimary)
                        .lineLimit(2)
                }
                .padding(.vertical, 4)
                .padding(.leading, CGFloat(depth) * 14 + 12)
            }
        }
    }
}

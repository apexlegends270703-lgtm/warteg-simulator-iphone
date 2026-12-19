import SwiftUI

struct IntegrationStatusBanner: View {
    let message: String
    var showDisclosure: Bool = true
    @State private var isExpanded: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.statusWarning)
                    .padding(.top, 1)

                VStack(alignment: .leading, spacing: 4) {
                    Text(message)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("Operating strictly within the iOS sandbox. Use authorized file imports or local test datasets.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }

                Spacer(minLength: 0)

                if showDisclosure {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            isExpanded.toggle()
                        }
                    } label: {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(6)
                            .background(AppTheme.surfaceElevated, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Toggle sandbox integration details")
                }
            }

            if showDisclosure && isExpanded {
                Divider()
                    .background(AppTheme.borderSubtle)

                VStack(alignment: .leading, spacing: 6) {
                    Label("No private app container access", systemImage: "lock.fill")
                    Label("No memory inspection or code injection", systemImage: "nosign")
                    Label("Local edits apply only to authorized test data", systemImage: "checkmark.shield.fill")
                }
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                .fill(AppTheme.statusWarning.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                .stroke(AppTheme.statusWarning.opacity(0.32), lineWidth: 1)
        )
    }
}

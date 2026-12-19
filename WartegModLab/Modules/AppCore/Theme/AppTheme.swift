import SwiftUI

enum AppTheme {
    // MARK: - Core Palette (Dark Navy, Charcoal, Blue Accents, White Typography)
    static let backgroundPrimary = Color(red: 10.0 / 255.0, green: 17.0 / 255.0, blue: 32.0 / 255.0)   // #0A1120
    static let backgroundSecondary = Color(red: 17.0 / 255.0, green: 27.0 / 255.0, blue: 46.0 / 255.0) // #111B2E
    static let surfaceCharcoal = Color(red: 23.0 / 255.0, green: 32.0 / 255.0, blue: 51.0 / 255.0)     // #172033
    static let surfaceElevated = Color(red: 30.0 / 255.0, green: 41.0 / 255.0, blue: 59.0 / 255.0)     // #1E293B
    static let borderSubtle = Color(red: 42.0 / 255.0, green: 55.0 / 255.0, blue: 80.0 / 255.0)        // #2A3750

    static let accentBlue = Color(red: 59.0 / 255.0, green: 130.0 / 255.0, blue: 246.0 / 255.0)        // #3B82F6
    static let accentBlueLight = Color(red: 96.0 / 255.0, green: 165.0 / 255.0, blue: 250.0 / 255.0)   // #60A5FA

    static let textPrimary = Color(red: 248.0 / 255.0, green: 250.0 / 255.0, blue: 252.0 / 255.0)      // #F8FAFC
    static let textSecondary = Color(red: 148.0 / 255.0, green: 163.0 / 255.0, blue: 184.0 / 255.0)    // #94A3B8

    static let statusSuccess = Color(red: 34.0 / 255.0, green: 197.0 / 255.0, blue: 94.0 / 255.0)      // #22C55E
    static let statusWarning = Color(red: 245.0 / 255.0, green: 158.0 / 255.0, blue: 11.0 / 255.0)     // #F59E0B
    static let statusDanger = Color(red: 239.0 / 255.0, green: 68.0 / 255.0, blue: 68.0 / 255.0)       // #EF4444

    // MARK: - Gradients
    static let heroCardGradient = LinearGradient(
        colors: [
            Color(red: 22.0 / 255.0, green: 39.0 / 255.0, blue: 72.0 / 255.0),
            surfaceCharcoal
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let accentBarGradient = LinearGradient(
        colors: [accentBlue, accentBlueLight],
        startPoint: .leading,
        endPoint: .trailing
    )

    // MARK: - Layout Metrics
    static let cornerRadiusLarge: CGFloat = 18
    static let cornerRadiusMedium: CGFloat = 14
    static let cornerRadiusSmall: CGFloat = 10
    static let cardPadding: CGFloat = 16
}

struct LabCardModifier: ViewModifier {
    var elevated: Bool = false

    func body(content: Content) -> some View {
        content
            .padding(AppTheme.cardPadding)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                    .fill(elevated ? AppTheme.surfaceElevated : AppTheme.surfaceCharcoal)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusMedium, style: .continuous)
                    .stroke(AppTheme.borderSubtle, lineWidth: 1)
            )
    }
}

struct LabBadgeView: View {
    let text: String
    let color: Color
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 10, weight: .semibold))
            }
            Text(text)
                .font(.caption2.weight(.bold))
                .tracking(0.4)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule(style: .continuous)
                .fill(color.opacity(0.14))
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(color.opacity(0.35), lineWidth: 1)
        )
    }
}

struct PrimaryLabButtonStyle: ButtonStyle {
    var isDestructive: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        let baseColor = isDestructive ? AppTheme.statusDanger : AppTheme.accentBlue
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(AppTheme.textPrimary)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .fill(configuration.isPressed ? baseColor.opacity(0.75) : baseColor)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct SecondaryLabButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(AppTheme.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .fill(configuration.isPressed ? AppTheme.surfaceElevated.opacity(0.7) : AppTheme.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.cornerRadiusSmall, style: .continuous)
                    .stroke(AppTheme.borderSubtle, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

extension View {
    func labCard(elevated: Bool = false) -> some View {
        modifier(LabCardModifier(elevated: elevated))
    }

    func labBadge(text: String, color: Color, systemImage: String? = nil) -> some View {
        overlay(alignment: .topTrailing) {
            LabBadgeView(text: text, color: color, systemImage: systemImage)
        }
    }

    func primaryLabButton(isDestructive: Bool = false) -> some View {
        buttonStyle(PrimaryLabButtonStyle(isDestructive: isDestructive))
    }

    func secondaryLabButton() -> some View {
        buttonStyle(SecondaryLabButtonStyle())
    }
}

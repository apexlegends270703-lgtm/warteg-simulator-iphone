import Foundation

enum AppTab: Int, CaseIterable, Identifiable, Sendable {
    case home = 0
    case inspector = 1
    case valueEditor = 2
    case explorer = 3
    case history = 4
    case settings = 5

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .home: return "Home"
        case .inspector: return "Inspector"
        case .valueEditor: return "Editor"
        case .explorer: return "Explorer"
        case .history: return "History"
        case .settings: return "Settings"
        }
    }

    var navigationTitle: String {
        switch self {
        case .home: return "Warteg Mod Lab"
        case .inspector: return "Data Inspector"
        case .valueEditor: return "Value Editor"
        case .explorer: return "Explorer"
        case .history: return "History"
        case .settings: return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .inspector: return "doc.text.magnifyingglass"
        case .valueEditor: return "slider.horizontal.3"
        case .explorer: return "chart.bar.xaxis"
        case .history: return "clock.arrow.circlepath"
        case .settings: return "gearshape.fill"
        }
    }
}

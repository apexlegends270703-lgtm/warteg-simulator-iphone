import SwiftData
import SwiftUI
import UIKit

@main
struct WartegModLabApp: App {
    private let sharedModelContainer: ModelContainer

    init() {
        do {
            sharedModelContainer = try PersistenceController.makeContainer(inMemory: false)
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }

        // Configure dark navigation bar styling matching AppTheme.
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = UIColor(red: 10.0 / 255.0, green: 17.0 / 255.0, blue: 32.0 / 255.0, alpha: 1.0)
        navAppearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .task {
                    let context = sharedModelContainer.mainContext
                    _ = try? PersistenceController.ensureSeedDataset(in: context)
                }
        }
        .modelContainer(sharedModelContainer)
    }
}

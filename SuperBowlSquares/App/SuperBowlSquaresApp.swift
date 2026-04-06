import SwiftUI

@main
struct SuperBowlSquaresApp: App {
    @State private var appModel = AppModel()

    var body: some Scene {
        WindowGroup {
            DashboardView()
                .environment(appModel)
        }
    }
}

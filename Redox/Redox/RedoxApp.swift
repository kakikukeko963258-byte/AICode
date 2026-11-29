import SwiftUI

@main
struct RedoxApp: App {
    @StateObject private var stars = StarStore()
    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(stars)
        }
    }
}

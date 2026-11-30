import SwiftUI

@main
struct VerbPatternsApp: App {
    @StateObject private var stars = StarStore()
    var body: some Scene { WindowGroup { ContentView().environmentObject(stars) } }
}

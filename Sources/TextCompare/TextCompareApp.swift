import SwiftUI

@main
struct TextCompareApp: App {
    var body: some Scene {
        WindowGroup("Text Compare") {
            ContentView()
        }
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}

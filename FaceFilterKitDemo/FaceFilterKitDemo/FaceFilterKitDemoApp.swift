//
//  FaceFilterKitDemoApp.swift
//  FaceFilterKitDemo
//

import SwiftUI

@main
struct FaceFilterKitDemoApp: App {
    var body: some Scene {
        WindowGroup {
            DemoRootView()
        }
    }
}

struct DemoRootView: View {
    /// `-playground` để mở thẳng màn placement khi chạy bằng simctl/automation.
    private var startsInPlayground: Bool {
        ProcessInfo.processInfo.arguments.contains("-playground")
    }

    var body: some View {
        NavigationView {
            if startsInPlayground {
                PlacementPlaygroundView()
            } else {
                ScreenListView()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

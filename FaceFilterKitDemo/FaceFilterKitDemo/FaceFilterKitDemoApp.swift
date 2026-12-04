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
    /// `-playground` / `-still` để mở thẳng một màn khi chạy bằng simctl/automation.
    private var startsInPlayground: Bool {
        ProcessInfo.processInfo.arguments.contains("-playground")
    }

    private var startsInStillImage: Bool {
        ProcessInfo.processInfo.arguments.contains("-still")
    }

    var body: some View {
        NavigationView {
            if startsInPlayground {
                PlacementPlaygroundView()
            } else if startsInStillImage {
                StillImageView()
            } else {
                ScreenListView()
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

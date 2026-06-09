//
//  CatchBackCompanionApp.swift
//  CatchBackCompanion
//

import SwiftUI

@main
struct CatchBackCompanionApp: App {
    @State private var engine = RipEngine.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(engine)
        }
    }
}

//
//  PersonalLearningApp.swift
//  PersonalLearning
//
//  Created by Li, Yi on 2026/3/2.
//

import SwiftUI
import CoreData

@main
struct PersonalLearningApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}

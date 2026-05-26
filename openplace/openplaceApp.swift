//
//  openplaceApp.swift
//  openplace
//
//  Created by Alumno on 25/03/26.
//

import SwiftUI

@main
struct openplaceApp: App {
    @StateObject private var sessionViewModel = SessionViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(sessionViewModel)
                .preferredColorScheme(.light)
                .task {
                    LocalNotificationManager.shared.solicitarPermisosSiHaceFalta()
                }
        }
    }
}

import SwiftUI

@main
struct iPetApp: App {
    @StateObject private var pet = PetStore()
    @StateObject private var pictureInPicture = PetPiPController()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(pet)
                .environmentObject(pictureInPicture)
        }
    }
}

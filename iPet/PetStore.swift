import Foundation

@MainActor
final class PetStore: ObservableObject {
    @Published private(set) var affection: Int
    @Published private(set) var hunger: Int
    @Published private(set) var energy: Int
    @Published private(set) var writingPoints: Int

    private struct Snapshot: Codable {
        var affection: Int
        var hunger: Int
        var energy: Int
        var writingPoints: Int
        var savedAt: Date
    }

    private static let storageKey = "ipet.snapshot.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) {
            affection = snapshot.affection
            hunger = snapshot.hunger
            energy = snapshot.energy
            writingPoints = snapshot.writingPoints

            let elapsedHours = max(0, Date().timeIntervalSince(snapshot.savedAt) / 3600)
            hunger = max(0, hunger - Int(elapsedHours * 4))
            energy = max(0, energy - Int(elapsedHours * 2))
        } else {
            affection = 35
            hunger = 72
            energy = 80
            writingPoints = 0
        }
        save()
    }

    var moodText: String {
        if hunger < 25 { return "배가 고파요" }
        if energy < 20 { return "졸려요" }
        if affection > 75 { return "함께 있어서 행복해요" }
        return "오늘도 곁에 있을게요"
    }

    func pet() {
        affection = min(100, affection + 2)
        save()
    }

    func play() {
        affection = min(100, affection + 4)
        energy = max(0, energy - 3)
        save()
    }

    func feed() {
        guard writingPoints >= 10 else { return }
        writingPoints -= 10
        hunger = min(100, hunger + 25)
        affection = min(100, affection + 3)
        save()
    }

    func sleep() {
        energy = min(100, energy + 30)
        save()
    }

    @discardableResult
    func rewardWriting(strokeCount: Int) -> Int {
        let reward = min(30, max(0, strokeCount * 2))
        writingPoints += reward
        affection = min(100, affection + min(5, strokeCount / 3))
        save()
        return reward
    }

    private func save() {
        let snapshot = Snapshot(
            affection: affection,
            hunger: hunger,
            energy: energy,
            writingPoints: writingPoints,
            savedAt: Date()
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
}

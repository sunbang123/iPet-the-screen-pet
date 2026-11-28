import Foundation

struct DailyNote: Identifiable, Codable, Equatable {
    let id: UUID
    let createdAt: Date
    var text: String
}

enum SpeechNoteScope: String, CaseIterable, Codable, Identifiable {
    case today
    case recentWeek
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: "오늘"
        case .recentWeek: "최근 7일"
        case .all: "전체"
        }
    }

    var emptyMessage: String {
        switch self {
        case .today: "오늘 메모를 들려줘!"
        case .recentWeek: "최근 7일 메모가 없어요."
        case .all: "저장한 메모를 들려줘!"
        }
    }
}

@MainActor
final class PetStore: ObservableObject {
    @Published private(set) var affection: Int
    @Published private(set) var hunger: Int
    @Published private(set) var energy: Int
    @Published private(set) var writingPoints: Int
    @Published private(set) var notes: [DailyNote]
    @Published private(set) var speechNoteScope: SpeechNoteScope
    @Published private(set) var reaction: ParrotExpression = .idle
    @Published private(set) var reactionMessage: String?
    @Published private(set) var activeNoteID: UUID? = nil

    private var reactionTask: Task<Void, Never>?
    private var noteCycleTask: Task<Void, Never>?

    private struct Snapshot: Codable {
        var affection: Int
        var hunger: Int
        var energy: Int
        var writingPoints: Int
        var notes: [DailyNote]?
        var speechNoteScope: SpeechNoteScope?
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
            notes = snapshot.notes ?? []
            speechNoteScope = snapshot.speechNoteScope ?? .today

            let elapsedHours = max(0, Date().timeIntervalSince(snapshot.savedAt) / 3600)
            hunger = max(0, hunger - Int(elapsedHours * 4))
            energy = max(0, energy - Int(elapsedHours * 2))
        } else {
            affection = 35
            hunger = 72
            energy = 80
            writingPoints = 0
            notes = []
            speechNoteScope = .today
        }
        save()
        restartNoteCycle()
    }

    var moodText: String {
        if hunger < 25 { return "배가 고파요" }
        if energy < 20 { return "졸려요" }
        if affection > 75 { return "함께 있어서 행복해요" }
        return "오늘도 곁에 있을게요"
    }

    var todayNotes: [DailyNote] {
        notes
            .filter { Calendar.current.isDateInToday($0.createdAt) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var spokenNotes: [DailyNote] {
        let selectedNotes: [DailyNote]
        switch speechNoteScope {
        case .today:
            selectedNotes = todayNotes
        case .recentWeek:
            let calendar = Calendar.current
            let startOfToday = calendar.startOfDay(for: Date())
            let cutoff = calendar.date(byAdding: .day, value: -6, to: startOfToday) ?? startOfToday
            selectedNotes = notes.filter { $0.createdAt >= cutoff }
        case .all:
            selectedNotes = notes
        }
        return selectedNotes.sorted { $0.createdAt > $1.createdAt }
    }

    var speechText: String {
        if let reactionMessage {
            return reactionMessage
        }
        if let activeNoteID,
           let note = spokenNotes.first(where: { $0.id == activeNoteID }) {
            return note.text
        }
        return spokenNotes.first?.text ?? speechNoteScope.emptyMessage
    }

    func setSpeechNoteScope(_ scope: SpeechNoteScope) {
        guard speechNoteScope != scope else { return }
        speechNoteScope = scope
        activeNoteID = nil
        restartNoteCycle()
        save()
    }

    func pet() {
        affection = min(100, affection + 2)
        react(
            as: .happy,
            message: ["짹짹!", "좋아! 짹짹!"].randomElement() ?? "짹짹!",
            duration: 3
        )
        save()
    }

    func play() {
        affection = min(100, affection + 4)
        energy = max(0, energy - 3)
        react(as: .flapping, message: "파다닥!", duration: 3)
        save()
    }

    func feed() {
        guard writingPoints >= 10 else { return }
        writingPoints -= 10
        hunger = min(100, hunger + 25)
        affection = min(100, affection + 3)
        react(
            as: .happy,
            message: ["냠냠! 짹짹!", "맛있다! 짹짹!"].randomElement() ?? "짹짹!",
            duration: 4
        )
        save()
    }

    func sleep() {
        energy = min(100, energy + 30)
        react(as: .sleeping, message: "쿨쿨...", duration: 8)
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

    func saveTodayNote(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let note = DailyNote(id: UUID(), createdAt: Date(), text: trimmed)
        notes.insert(
            note,
            at: 0
        )
        if notes.count > 100 {
            notes = Array(notes.prefix(100))
        }
        activeNoteID = note.id
        restartNoteCycle()
        save()
    }

    func deleteNote(id: UUID) {
        guard notes.contains(where: { $0.id == id }) else { return }
        notes.removeAll { $0.id == id }
        if activeNoteID == id {
            activeNoteID = spokenNotes.randomElement()?.id
        }
        restartNoteCycle()
        save()
    }

    private func restartNoteCycle() {
        noteCycleTask?.cancel()

        let currentNotes = spokenNotes
        if activeNoteID == nil || !currentNotes.contains(where: { $0.id == activeNoteID }) {
            activeNoteID = currentNotes.randomElement()?.id
        }

        noteCycleTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(nanoseconds: 6_000_000_000)
                } catch {
                    return
                }
                guard let self else { return }
                let currentNotes = self.spokenNotes
                guard !currentNotes.isEmpty else {
                    self.activeNoteID = nil
                    continue
                }
                let alternatives = currentNotes.filter { $0.id != self.activeNoteID }
                self.activeNoteID = (alternatives.randomElement() ?? currentNotes.first)?.id
            }
        }
    }

    private func react(as expression: ParrotExpression, message: String, duration: UInt64) {
        reactionTask?.cancel()
        reaction = expression
        reactionMessage = message
        reactionTask = Task { [weak self] in
            do {
                try await Task.sleep(nanoseconds: duration * 1_000_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled, let self else { return }
            reaction = .idle
            reactionMessage = nil
        }
    }

    private func save() {
        let snapshot = Snapshot(
            affection: affection,
            hunger: hunger,
            energy: energy,
            writingPoints: writingPoints,
            notes: notes,
            speechNoteScope: speechNoteScope,
            savedAt: Date()
        )
        if let data = try? JSONEncoder().encode(snapshot) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
}

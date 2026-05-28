import Foundation
import Combine

@MainActor
final class HabitStore: ObservableObject {
    enum StoreState: Equatable {
        case loading
        case ready
        case failed(String)
    }

    @Published private(set) var habits: [Habit] = []
    @Published private(set) var state: StoreState = .loading
    @Published var lastUnlockedMedal: (habitTitle: String, tier: MedalTier)?

    private let storageURL: URL
    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
        let documentsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        storageURL = (documentsURL ?? FileManager.default.temporaryDirectory).appendingPathComponent("tappy-habit-bird-habits.json")
    }

    func load() async {
        state = .loading

        do {
            guard FileManager.default.fileExists(atPath: storageURL.path) else {
                habits = []
                state = .ready
                return
            }

            let data = try Data(contentsOf: storageURL)
            habits = try JSONDecoder.tappy.decode([Habit].self, from: data)
            applyMissedDaysIfNeeded()
            try saveToDisk()
            state = .ready
        } catch {
            habits = []
            state = .failed("Could not load saved progress. You can start again; existing data will not be overwritten until the next successful save.")
        }
    }

    func retryLoad() {
        Task { await load() }
    }

    func createHabit(title: String, category: HabitCategory, avatar: HabitAvatar) {
        habits.insert(.new(title: title.trimmedHabitTitle, category: category, avatar: avatar), at: 0)
        persistAfterChange()
    }

    func updateHabit(_ habit: Habit, title: String, category: HabitCategory, avatar: HabitAvatar) {
        guard let index = habits.firstIndex(where: { $0.id == habit.id }) else { return }
        habits[index].title = title.trimmedHabitTitle
        habits[index].category = category
        habits[index].avatar = avatar
        persistAfterChange()
    }

    func deleteHabit(_ habit: Habit) {
        habits.removeAll { $0.id == habit.id }
        persistAfterChange()
    }

    func checkIn(_ habit: Habit) {
        guard let index = habits.firstIndex(where: { $0.id == habit.id }) else { return }
        guard !habits[index].completedToday else { return }

        habits[index].isGameOver = false
        habits[index].currentStreak += 1
        habits[index].bestStreak = max(habits[index].bestStreak, habits[index].currentStreak)
        habits[index].lastCheckInDate = Date()
        habits[index].history.append(.init(id: UUID(), date: Date(), outcome: .success))

        if let unlockedTier = newlyUnlockedTier(for: habits[index]) {
            habits[index].medals.append(.init(id: UUID(), tier: unlockedTier, unlockedAt: Date()))
            lastUnlockedMedal = (habits[index].title, unlockedTier)
        }

        persistAfterChange()
    }

    func playAgain(_ habit: Habit) {
        guard let index = habits.firstIndex(where: { $0.id == habit.id }) else { return }
        habits[index].isGameOver = false
        habits[index].currentStreak = 0
        persistAfterChange()
    }

    func refreshCalendarState() {
        applyMissedDaysIfNeeded()
        persistAfterChange()
    }

    private func applyMissedDaysIfNeeded() {
        habits = habits.map { habit in
            var updated = habit
            guard !updated.completedToday else { return updated }

            let startOfToday = calendar.startOfDay(for: Date())
            let lastActiveDay = updated.lastCheckInDate.map(calendar.startOfDay(for:)) ?? calendar.startOfDay(for: updated.createdAt)

            guard lastActiveDay < startOfToday else { return updated }
            guard updated.currentStreak > 0 || updated.lastCheckInDate != nil else { return updated }

            updated.currentStreak = 0
            updated.isGameOver = true

            if updated.history.last?.outcome != .missed || !calendar.isDate(updated.history.last?.date ?? .distantPast, inSameDayAs: startOfToday) {
                updated.history.append(.init(id: UUID(), date: startOfToday, outcome: .missed))
            }

            return updated
        }
    }

    private func newlyUnlockedTier(for habit: Habit) -> MedalTier? {
        MedalTier.allCases.first { tier in
            habit.currentStreak == tier.threshold && !habit.medals.contains(where: { $0.tier == tier })
        }
    }

    private func persistAfterChange() {
        do {
            try saveToDisk()
            state = .ready
        } catch {
            state = .failed("Could not save progress. Check free storage and try the action again.")
        }
    }

    private func saveToDisk() throws {
        let directory = storageURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder.tappy.encode(habits)
        try data.write(to: storageURL, options: [.atomic])
    }
}

private extension JSONEncoder {
    static var tappy: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

private extension JSONDecoder {
    static var tappy: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

private extension String {
    var trimmedHabitTitle: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

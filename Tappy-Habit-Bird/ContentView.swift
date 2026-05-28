import SwiftUI

struct ContentView: View {
    @StateObject private var store = HabitStore()
    @Environment(\.scenePhase) private var scenePhase
    @State private var activeOverlay: GameOverlay?
    @State private var celebratingHabitID: Habit.ID?

    var body: some View {
        ZStack {
            PixelBackground()

            content
                .safeAreaPadding(.horizontal, 14)
                .safeAreaPadding(.top, 8)

            cornerButtons
                .safeAreaPadding(.horizontal, 14)
                .safeAreaPadding(.top, 8)

            if let activeOverlay {
                overlayView(activeOverlay)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(4)
            }

            if let medal = store.lastUnlockedMedal {
                MedalUnlockOverlay(habitTitle: medal.habitTitle, tier: medal.tier) {
                    store.lastUnlockedMedal = nil
                }
                .transition(.scale.combined(with: .opacity))
                .zIndex(5)
            }
        }
        .task { await store.load() }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                store.refreshCalendarState()
            }
        }
        .animation(.spring(response: 0.36, dampingFraction: 0.86), value: activeOverlay)
        .animation(.spring(response: 0.25, dampingFraction: 0.72), value: store.lastUnlockedMedal?.tier)
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .loading:
            ProgressView()
                .controlSize(.large)
                .tint(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityLabel("Loading habits")
        case .failed(let message):
            PixelPanel {
                VStack(spacing: 16) {
                    PixelText(text: "SAVE ERROR", size: 18, color: .red)
                    PixelText(text: message, size: 11)
                    PixelGameButton(title: "TRY AGAIN", action: store.retryLoad)
                }
            }
            .frame(maxWidth: 460)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .ready:
            if store.habits.isEmpty {
                EmptyHabitsView {
                    activeOverlay = .newGame
                }
            } else {
                RunwayView(
                    habits: store.habits,
                    celebratingHabitID: celebratingHabitID,
                    onTapHabit: completeHabit,
                    onPlayAgain: store.playAgain
                )
            }
        }
    }

    private var cornerButtons: some View {
        VStack {
            HStack {
                PixelCornerButton(asset: .uiButtonMainNewGame, symbolName: "plus", accessibilityLabel: "Create habit") {
                    activeOverlay = .newGame
                }
                Spacer()
                PixelCornerButton(asset: .uiButtonMainScores, symbolName: "trophy.fill", accessibilityLabel: "Open High Scores") {
                    activeOverlay = .scores
                }
            }
            Spacer()
            HStack {
                PixelCornerButton(asset: .uiButtonMainManual, symbolName: "book.closed.fill", accessibilityLabel: "Open Game Manual") {
                    activeOverlay = .manual
                }
                Spacer()
//                PixelCornerButton(asset: .uiButtonMainRefresh, symbolName: "arrow.clockwise", accessibilityLabel: "Refresh daily status") {
//                    store.refreshCalendarState()
//                }
            }
        }
    }

    @ViewBuilder
    private func overlayView(_ overlay: GameOverlay) -> some View {
        switch overlay {
        case .newGame:
            HabitManagerOverlay(store: store) { activeOverlay = nil }
        case .scores:
            ScoresOverlay(habits: store.habits) { activeOverlay = nil }
        case .manual:
            ManualOverlay { activeOverlay = nil }
        }
    }

    private func completeHabit(_ habit: Habit) {
        withAnimation(.easeOut(duration: 0.2)) {
            celebratingHabitID = habit.id
        }
        store.checkIn(habit)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            celebratingHabitID = nil
        }
    }
}

private enum GameOverlay {
    case newGame
    case scores
    case manual
}

struct RunwayView: View {
    let habits: [Habit]
    let celebratingHabitID: Habit.ID?
    let onTapHabit: (Habit) -> Void
    let onPlayAgain: (Habit) -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 18) {
                Spacer(minLength: 74)
                ForEach(habits) { habit in
                    HabitRunwayCard(
                        habit: habit,
                        isCelebrating: celebratingHabitID == habit.id,
                        onTap: { onTapHabit(habit) },
                        onPlayAgain: { onPlayAgain(habit) }
                    )
                    .containerRelativeFrame(.vertical, count: 2, spacing: 18)
                    .frame(minHeight: 315)
                }
                Spacer(minLength: 92)
            }
        }
        .scrollIndicators(.hidden)
    }
}

struct HabitRunwayCard: View {
    let habit: Habit
    let isCelebrating: Bool
    let onTap: () -> Void
    let onPlayAgain: () -> Void

    private var currentPipeDateText: String {
        dateText(for: habit.lastCheckInDate ?? Date())
    }

    private var landingPipeDateText: String {
        dateText(daysFromToday: 0)
    }

    private var futurePipeDateText: String {
        dateText(daysFromToday: 1)
    }

    private func dateText(daysFromToday: Int) -> String {
        let date = Calendar.current.date(byAdding: .day, value: daysFromToday, to: Date()) ?? Date()
        return dateText(for: date)
    }

    private func dateText(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "dd.MM"
        return formatter.string(from: date)
    }

    var body: some View {
        PixelPanel(background: Color(red: 0.36, green: 0.78, blue: 0.87).opacity(0.88)) {
            ZStack {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 8) {
                            PixelText(text: habit.title.uppercased(), size: 12, alignment: .leading)
                                .lineLimit(2)
                            CategoryBadge(category: habit.category, textColor: .white)
                        }
                        Spacer()
                    }

                    Spacer()

                    HabitTrackScene(
                        habit: habit,
                        isCelebrating: isCelebrating,
                        currentPipeDateText: currentPipeDateText,
                        landingPipeDateText: landingPipeDateText,
                        futurePipeDateText: futurePipeDateText,
                        onTap: onTap
                    )
                    .frame(height: 220)

                    if habit.isGameOver {
                        HStack(spacing: 12) {
                            PixelText(text: "GAME OVER", size: 15, color: .red)
                            PixelGameButton(title: "PLAY AGAIN", color: .red, action: onPlayAgain)
                                .frame(maxWidth: 170)
                        }
                    } else if habit.completedToday {
                        PixelText(text: "CLEARED TODAY. NEXT PIPE TOMORROW", size: 9, color: .yellow)
                    } else {
                        PixelGameButton(title: "TAP", action: onTap)
                            .accessibilityHint("One tap marks this habit as complete for today")
                    }
                }

                if habit.isGameOver {
                    PixelCatalogImage(asset: .overlayGameOverCracks, mode: .cover)
                    .opacity(0.18)
                    .allowsHitTesting(false)
                }
            }
        }
    }
}

struct HabitTrackScene: View {
    let habit: Habit
    let isCelebrating: Bool
    let currentPipeDateText: String
    let landingPipeDateText: String
    let futurePipeDateText: String
    let onTap: () -> Void

    private let trackScale: CGFloat = 0.78
    private let avatarSize: CGFloat = 70
    private var pipeWidth: CGFloat { 104 * trackScale }
    private var pipeHeight: CGFloat { 158 * trackScale }
    private let groundHeight: CGFloat = 18

    private var hasCurrentPipe: Bool {
        habit.currentStreak > 0 && !habit.completedToday
    }

    private var hasLandingPipeUnderHero: Bool {
        habit.completedToday
    }

    private var heroIsOnPipe: Bool {
        habit.currentStreak > 0
    }

    private var landingPipeScore: Int {
        habit.completedToday ? habit.currentStreak : habit.currentStreak + 1
    }

    private var futurePipeScore: Int {
        habit.currentStreak + 1
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let heroX = pipeWidth / 2
            let nextPipeX = min(width * 0.76, width - pipeWidth / 2)
            let offscreenRightX = width + pipeWidth
            let groundY = height - groundHeight
            let pipeCenterY = groundY - pipeHeight / 2
            let pipeTopY = groundY - pipeHeight
            let heroGroundY = groundY - avatarSize / 2
            let heroPipeY = pipeTopY - avatarSize / 2
            let heroLift: CGFloat = isCelebrating ? 26 : 0
            let heroY = (heroIsOnPipe ? heroPipeY : heroGroundY) - heroLift

            ZStack {
                Rectangle()
                    .fill(Color.black.opacity(0.18))
                    .frame(height: groundHeight)
                    .position(x: width / 2, y: groundY + groundHeight / 2)

                if hasCurrentPipe {
                    PixelPipe(dateText: currentPipeDateText, score: habit.currentStreak)
                        .scaleEffect(trackScale)
                        .frame(width: pipeWidth, height: pipeHeight)
                        .position(x: heroX, y: pipeCenterY)
                        .transition(.move(edge: .leading))
                }

                PixelPipe(dateText: landingPipeDateText, score: landingPipeScore)
                    .scaleEffect(trackScale)
                    .frame(width: pipeWidth, height: pipeHeight)
                    .position(x: hasLandingPipeUnderHero ? heroX : nextPipeX, y: pipeCenterY)
                    .zIndex(hasLandingPipeUnderHero ? 1 : 0)

                PixelPipe(dateText: futurePipeDateText, score: futurePipeScore)
                    .scaleEffect(trackScale)
                    .frame(width: pipeWidth, height: pipeHeight)
                    .position(x: habit.completedToday ? nextPipeX : offscreenRightX, y: pipeCenterY)

                Button {
                    guard !habit.completedToday && !habit.isGameOver else { return }
                    onTap()
                } label: {
                    AvatarSprite(avatar: habit.avatar, isGameOver: habit.isGameOver)
                        .frame(width: avatarSize, height: avatarSize)
                        .rotationEffect(.degrees(habit.isGameOver ? -24 : 0))
                        .opacity(1)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(habit.completedToday ? "Habit already cleared today" : "Clear habit \(habit.title)")
                .position(x: heroX, y: heroY)
                .zIndex(2)
            }
            .clipped()
            .animation(.spring(response: 0.48, dampingFraction: 0.78), value: habit.completedToday)
            .animation(.spring(response: 0.48, dampingFraction: 0.78), value: habit.currentStreak)
            .animation(.easeOut(duration: 0.28), value: isCelebrating)
        }
    }
}

struct AvatarSprite: View {
    let avatar: HabitAvatar
    var isGameOver: Bool

    var body: some View {
        PixelCatalogImage(asset: avatar.asset, mode: .contain)
            .background(avatar.color.opacity(avatar.asset.hasImage ? 0 : 1))
            .clipped()
    }
}

struct EmptyHabitsView: View {
    let onStart: () -> Void

    var body: some View {
        VStack {
            Spacer(minLength: 64)
            ZStack(alignment: .bottom) {
                VStack(spacing: 22) {
                    PixelText(text: "NO\nHABITS.", size: 44, color: .yellow)
                        .lineLimit(2)
                        .minimumScaleFactor(0.42)
                        .padding(.horizontal, 18)
                    PixelText(text: "INSERT COIN\nTO START", size: 20, color: .white)
                        .lineLimit(2)
                        .minimumScaleFactor(0.5)
                        .padding(.horizontal, 18)
                }
                .frame(maxWidth: 430, minHeight: 420)
                PixelGameButton(title: "INSERT COIN", action: onStart)
                    .padding(.horizontal, 42)
                    .padding(.bottom, 34)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("No habits. Press Insert Coin to create your first habit.")
            Spacer(minLength: 64)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

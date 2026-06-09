import SwiftUI
import SpriteKit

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
                .zIndex(7)
            }

            PixelTabBar(selection: tabSelection) { tab in
                activeOverlay = tab.overlay
            }
            .safeAreaPadding(.horizontal, 14)
            .safeAreaPadding(.bottom, 8)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .zIndex(6)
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

    private var tabSelection: MainTab {
        activeOverlay?.tab ?? .home
    }

    @ViewBuilder
    private func overlayView(_ overlay: GameOverlay) -> some View {
        switch overlay {
        case .newGame:
            HabitManagerOverlay(store: store) { activeOverlay = nil }
        case .scores:
            ScoresOverlay(habits: store.habits)
        case .manual:
            ManualOverlay()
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

    var tab: MainTab {
        switch self {
        case .newGame: .newGame
        case .scores: .scores
        case .manual: .manual
        }
    }
}

private enum MainTab: CaseIterable, Identifiable {
    case home
    case newGame
    case scores
    case manual

    var id: Self { self }

    var asset: PixelAsset {
        switch self {
        case .home: .uiButtonMainHome
        case .newGame: .uiButtonMainNewGame
        case .scores: .uiButtonMainScores
        case .manual: .uiButtonMainManual
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .home: "Open Home"
        case .newGame: "Create Habit"
        case .scores: "Open High Scores"
        case .manual: "Open Game Manual"
        }
    }

    var overlay: GameOverlay? {
        switch self {
        case .home: nil
        case .newGame: .newGame
        case .scores: .scores
        case .manual: .manual
        }
    }
}

private struct PixelTabBar: View {
    let selection: MainTab
    let onSelect: (MainTab) -> Void

    var body: some View {
        HStack(spacing: 18) {
            ForEach(MainTab.allCases) { tab in
                Button {
                    onSelect(tab)
                } label: {
                    PixelCatalogImage(asset: tab.asset, mode: .fill)
                        .frame(width: 54, height: 54)
                        .overlay {
                            Rectangle()
                                .stroke(tab == selection ? Color.yellow : Color.clear, lineWidth: 4)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.accessibilityLabel)
                .accessibilityAddTraits(tab == selection ? .isSelected : [])
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 10)
        .background {
            PixelCatalogImage(asset: .uiTabBarBackground, mode: .fill)
                .background(Color.black.opacity(PixelAsset.uiTabBarBackground.hasImage ? 0 : 0.72))
        }
        .frame(maxWidth: 420)
    }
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
                    .frame(maxWidth: .infinity)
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
        PixelPanel(
            background: Color(red: 0.36, green: 0.78, blue: 0.87).opacity(0.88),
            horizontalPadding: 0,
            verticalPadding: 0
        ) {
            ZStack(alignment: .topLeading) {
                VStack {
                    Spacer(minLength: 92)
                    HabitTrackScene(
                        habit: habit,
                        isCelebrating: isCelebrating,
                        currentPipeDateText: currentPipeDateText,
                        landingPipeDateText: landingPipeDateText,
                        futurePipeDateText: futurePipeDateText,
                        onTap: onTap
                    )
                    .aspectRatio(16.0 / 9.0, contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    Spacer(minLength: 72)
                }
                .padding(.horizontal, 32)
                .padding(.vertical, 26)
                .opacity(habit.isGameOver ? 0 : 1)
                .zIndex(0)

                if habit.isGameOver {
                    PixelCatalogImage(asset: .overlayGameOverCracks, mode: .cover)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                        .zIndex(1)
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 8) {
                            PixelText(text: habit.title.uppercased(), size: 12, alignment: .leading)
                                .lineLimit(1)
                                .minimumScaleFactor(0.35)
                                .allowsTightening(true)
                            CategoryBadge(category: habit.category, textColor: .white)
                        }
                        Spacer()
                    }

                    Spacer()

                    if habit.isGameOver {
                        HStack(spacing: 12) {
                            PixelText(text: "GAME OVER", size: 15, color: .red)
                            PixelGameButton(title: "PLAY AGAIN", color: .red, action: onPlayAgain)
                                .frame(maxWidth: 170)
                        }
                        .zIndex(1)
                    } else if habit.completedToday {
                        PixelText(text: "CLEARED TODAY. NEXT PIPE TOMORROW", size: 9, color: .yellow)
                    } else {
                        PixelGameButton(title: "TAP", action: onTap)
                            .accessibilityHint("One tap marks this habit as complete for today")
                    }
                }
                .padding(.horizontal, 32)
                .padding(.vertical, 26)
                .zIndex(2)

            }
            .aspectRatio(0.72, contentMode: .fit)
            .frame(maxWidth: .infinity)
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

    @State private var scene = HabitTrackSKScene()

    var body: some View {
        SpriteView(
            scene: scene,
            options: [.allowsTransparency]
        )
        .allowsHitTesting(false)
        .onAppear {
            scene.update(configuration, animated: false)
        }
        .onChange(of: configuration) { oldValue, newValue in
            let shouldAnimate = !oldValue.isCompletedToday
                && newValue.isCompletedToday
                && newValue.currentStreak == oldValue.currentStreak + 1
                && newValue.isCelebrating
            scene.update(newValue, animated: shouldAnimate)
        }
        .clipped()
        .overlay {
            Rectangle()
                .stroke(.black, lineWidth: 3)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            guard !habit.completedToday && !habit.isGameOver else { return }
            onTap()
        }
        .accessibilityLabel(habit.completedToday ? "Habit already cleared today" : "Clear habit \(habit.title)")
    }

    private var configuration: HabitTrackSKScene.Configuration {
        .init(
            avatar: habit.avatar,
            isGameOver: habit.isGameOver,
            isCompletedToday: habit.completedToday,
            isCelebrating: isCelebrating,
            currentStreak: habit.currentStreak,
            currentPipeDateText: currentPipeDateText,
            landingPipeDateText: landingPipeDateText,
            futurePipeDateText: futurePipeDateText
        )
    }
}

final class HabitTrackSKScene: SKScene {
    struct Configuration: Equatable {
        let avatar: HabitAvatar
        let isGameOver: Bool
        let isCompletedToday: Bool
        let isCelebrating: Bool
        let currentStreak: Int
        let currentPipeDateText: String
        let landingPipeDateText: String
        let futurePipeDateText: String
    }

    private var configuration: Configuration?
    private let world = SKNode()

    override init() {
        super.init(size: CGSize(width: 640, height: 360))
        scaleMode = .aspectFit
        backgroundColor = .clear
        anchorPoint = .zero
        addChild(world)
    }

    required init?(coder: NSCoder) {
        nil
    }

    func update(_ configuration: Configuration, animated: Bool) {
        self.configuration = configuration
        buildScene(configuration: configuration, animated: animated)
    }

    private func buildScene(configuration: Configuration, animated: Bool) {
        world.removeAllChildren()

        let pipeWidth = size.width * 0.2
        let pipeSize = CGSize(width: pipeWidth, height: pipeWidth * 1360 / 392)
        let heroSize = CGSize(width: size.width * 0.2, height: size.width * 0.2)
        let previousStreak = max(configuration.currentStreak - (configuration.isCompletedToday ? 1 : 0), 0)
        let heroPipeIndex = configuration.isCompletedToday ? configuration.currentStreak : previousStreak
        let leftHeroX = heroSize.width / 2
        let rightPipeX = size.width - pipeSize.width / 2
        let rightHeroX = rightPipeX - heroSize.width / 2 + pipeSize.width / 2
        let groundTopY = 34 + heroSize.height
        let pipeTopY = size.height * 0.5
        let pipeCenterY = pipeTopY - pipeSize.height / 2
        let heroGroundY = groundTopY - heroSize.height / 2
        let heroPipeY = pipeTopY + heroSize.height / 2
        let heroOnPipe = heroPipeIndex > 0
        let heroY = heroOnPipe ? heroPipeY : heroGroundY
        let shouldAnimateCheckIn = animated && configuration.currentStreak > 0 && !configuration.isGameOver

        if shouldAnimateCheckIn {
            if previousStreak > 0 {
                let previousPipe = makePipe(
                    at: CGPoint(x: leftHeroX, y: pipeCenterY),
                    size: pipeSize,
                    dateText: configuration.currentPipeDateText,
                    score: previousStreak
                )
                world.addChild(previousPipe)
            }

            let landingPipe = makePipe(
                at: CGPoint(x: rightPipeX, y: pipeCenterY),
                size: pipeSize,
                dateText: configuration.landingPipeDateText,
                score: configuration.currentStreak
            )
            world.addChild(landingPipe)

            let startY = previousStreak > 0 ? heroPipeY : heroGroundY
            addAvatar(
                at: CGPoint(x: leftHeroX, y: startY),
                size: heroSize,
                animateTo: CGPoint(x: rightHeroX, y: heroPipeY),
                completion: { [weak self] in
                    self?.buildScene(configuration: configuration, animated: false)
                }
            )
            return
        }

        if heroPipeIndex > 0 {
            world.addChild(makePipe(
                at: CGPoint(x: leftHeroX, y: pipeCenterY),
                size: pipeSize,
                dateText: configuration.currentPipeDateText,
                score: heroPipeIndex
            ))
        }

        world.addChild(makePipe(
            at: CGPoint(x: rightPipeX, y: pipeCenterY),
            size: pipeSize,
            dateText: configuration.isCompletedToday ? configuration.futurePipeDateText : configuration.landingPipeDateText,
            score: heroPipeIndex + 1
        ))

        addAvatar(at: CGPoint(x: leftHeroX, y: heroY), size: heroSize)
    }

    private func makePipe(at point: CGPoint, size: CGSize, dateText: String, score: Int) -> SKNode {
        let container = SKNode()
        container.position = point
        container.zPosition = 1

        let pipeNode = sprite(asset: .gameFieldPipeVertical, fallback: UIColor(red: 0.38, green: 0.67, blue: 0.13, alpha: 1), size: size)
        pipeNode.position = .zero
        pipeNode.zPosition = 1
        container.addChild(pipeNode)

        addLabel(dateText, to: container, at: CGPoint(x: 0, y: size.height * 0.43), fontSize: 15, color: .white, zPosition: 2)
        addLabel("[ \(score) ]", to: container, at: CGPoint(x: 0, y: size.height * 0.21), fontSize: 15, color: .yellow, zPosition: 2)

        return container
    }

    private func addAvatar(at point: CGPoint, size: CGSize, animateTo destination: CGPoint? = nil, completion: (() -> Void)? = nil) {
        guard let configuration else { return }
        let node = sprite(asset: configuration.avatar.asset, fallback: UIColor(configuration.avatar.color), size: size)
        node.position = point
        node.zPosition = 4
        node.zRotation = configuration.isGameOver ? -.pi / 8 : 0
        world.addChild(node)

        if let destination {
            let jump = SKAction.sequence([
                .group([
                    .moveTo(x: destination.x, duration: 0.46),
                    .sequence([
                        .moveTo(y: max(point.y, destination.y) + 38, duration: 0.23),
                        .moveTo(y: destination.y, duration: 0.23)
                    ])
                ])
            ])
            jump.timingMode = .easeOut
            node.run(jump) {
                completion?()
            }
        }
    }

    private func sprite(asset: PixelAsset, fallback: UIColor, size: CGSize) -> SKSpriteNode {
        if asset.hasImage {
            let node = SKSpriteNode(texture: SKTexture(imageNamed: asset.rawValue), size: size)
            node.texture?.filteringMode = .nearest
            return node
        }
        return SKSpriteNode(color: fallback, size: size)
    }

    private func addLabel(_ text: String, to parent: SKNode? = nil, at point: CGPoint, fontSize: CGFloat, color: UIColor, zPosition: CGFloat) {
        let outlineOffsets = [
            CGPoint(x: -1, y: -1),
            CGPoint(x: 0, y: -1),
            CGPoint(x: 1, y: -1),
            CGPoint(x: -1, y: 0),
            CGPoint(x: 1, y: 0),
            CGPoint(x: -1, y: 1),
            CGPoint(x: 0, y: 1),
            CGPoint(x: 1, y: 1)
        ]

        for offset in outlineOffsets {
            let label = labelNode(text, fontSize: fontSize, color: .black)
            label.position = CGPoint(x: point.x + offset.x, y: point.y + offset.y - fontSize / 2)
            label.zPosition = zPosition
            (parent ?? self).addChild(label)
        }

        let label = labelNode(text, fontSize: fontSize, color: color)
        label.position = CGPoint(x: point.x, y: point.y - fontSize / 2)
        label.zPosition = zPosition + 0.1
        (parent ?? self).addChild(label)
    }

    private func labelNode(_ text: String, fontSize: CGFloat, color: UIColor) -> SKLabelNode {
        let label = SKLabelNode(fontNamed: PixelFont.name)
        label.text = text
        label.fontSize = fontSize
        label.fontColor = color
        label.horizontalAlignmentMode = .center
        label.verticalAlignmentMode = .center
        return label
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
            Spacer(minLength: 32)
            ZStack(alignment: .bottom) {
                PixelCatalogImage(asset: .emptyNoHabitsScene, mode: .contain)
                    .aspectRatio(1024.0 / 1808.0, contentMode: .fit)
                    .frame(maxWidth: 430)
                PixelGameButton(title: "INSERT COIN", action: onStart)
                    .frame(maxWidth: 260)
                    .padding(.horizontal, 48)
                    .padding(.bottom, 42)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("No habits. Press Insert Coin to create your first habit.")
            Spacer(minLength: 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

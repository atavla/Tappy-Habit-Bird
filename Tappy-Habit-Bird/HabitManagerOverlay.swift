import SwiftUI

struct HabitManagerOverlay: View {
    @ObservedObject var store: HabitStore
    let onClose: () -> Void

    @State private var title = ""
    @State private var category: HabitCategory = .health
    @State private var avatar: HabitAvatar = .yellowBird
    @State private var editingHabit: Habit?
    @State private var deleteCandidate: Habit?
    @State private var isCategoryDropdownOpen = false
    @FocusState private var titleFocused: Bool

    private var validationMessage: String? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "Enter a quest name." }
        if trimmed.count > 48 { return "Keep the name under 48 characters." }
        return nil
    }

    var body: some View {
        OverlayShell(title: "NEW GAME") {
            ScrollView {
                VStack(spacing: 18) {
                    form
                    starterPack
                    existingHabits
                }
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onTapGesture { titleFocused = false }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button {
                    titleFocused = false
                } label: {
                    PixelText(text: "DONE", size: 10)
                }
            }
        }
        .overlay {
            if let deleteCandidate {
                DeleteHabitConfirmation(
                    habit: deleteCandidate,
                    onCancel: { self.deleteCandidate = nil },
                    onDelete: {
                        store.deleteHabit(deleteCandidate)
                        self.deleteCandidate = nil
                    }
                )
            }
        }
    }

    private var form: some View {
        PixelPanel {
            VStack(alignment: .leading, spacing: 14) {
                PixelText(text: editingHabit == nil ? "CREATE QUEST" : "EDIT QUEST", size: 13, color: .yellow, alignment: .leading)

                VStack(alignment: .leading, spacing: 7) {
                    PixelText(text: "QUEST NAME", size: 9, alignment: .leading)
                    TextField("Read for 15 minutes", text: $title)
                        .textInputAutocapitalization(.sentences)
                        .focused($titleFocused)
                        .font(.custom(PixelFont.name, size: 12, relativeTo: .body))
                        .padding(12)
                        .background(
                            ZStack {
                                Color.white.opacity(PixelAsset.uiInputTextField.hasImage ? 0 : 0.92)
                                PixelCatalogImage(asset: .uiInputTextField, mode: .fill)
                            }
                        )
                        .foregroundStyle(.black)
                        .overlay {
                            if !PixelAsset.uiInputTextField.hasImage || validationMessage != nil {
                                Rectangle().stroke(validationMessage == nil ? .black : .red, lineWidth: 3)
                            }
                        }
                        .onChange(of: title) { _, newValue in
                            if newValue.count > 48 {
                                title = String(newValue.prefix(48))
                            }
                        }
                }

                if let validationMessage {
                    HStack(spacing: 8) {
                        PixelText(text: "!", size: 12, color: .red)
                            .frame(width: 22, height: 22)
                            .background(Color.black.opacity(0.2))
                        PixelText(text: validationMessage.uppercased(), size: 8, color: .red, alignment: .leading)
                    }
                        .accessibilityLabel(validationMessage)
                }

                VStack(alignment: .leading, spacing: 7) {
                    PixelText(text: "CATEGORY", size: 9, alignment: .leading)
                    CategoryDropdown(selection: $category, isOpen: $isCategoryDropdownOpen)
                }

                VStack(alignment: .leading, spacing: 9) {
                    PixelText(text: "AVATAR", size: 9, alignment: .leading)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 78), spacing: 10)], spacing: 10) {
                        ForEach(HabitAvatar.allCases) { option in
                            Button {
                                avatar = option
                            } label: {
                                AvatarSprite(avatar: option, isGameOver: false)
                                    .frame(width: 64, height: 64)
                                    .overlay(Rectangle().stroke(avatar == option ? .yellow : .clear, lineWidth: 5))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Avatar \(option.rawValue)")
                        }
                    }
                }

                HStack(spacing: 12) {
                    PixelGameButton(title: editingHabit == nil ? "INSERT COIN" : "SAVE", action: save)
                        .disabled(validationMessage != nil)
                        .opacity(validationMessage == nil ? 1 : 0.55)

                    if editingHabit != nil {
                        PixelGameButton(title: "CANCEL", color: .gray, asset: .uiButtonDanger) {
                            resetForm()
                        }
                    }
                }
            }
        }
    }

    private var starterPack: some View {
        PixelPanel(background: Color(red: 0.3, green: 0.56, blue: 0.9), asset: .uiPanelBlue) {
            VStack(alignment: .leading, spacing: 12) {
                PixelText(text: "QUICK START", size: 13, color: .yellow, alignment: .leading)
                ForEach(HabitTemplate.starterPack.prefix(20)) { template in
                    Button {
                        title = String(template.title.prefix(48))
                        category = template.category
                        avatar = .yellowBird
                        titleFocused = false
                    } label: {
                        HStack {
                            PixelCatalogImage(asset: template.category.asset, mode: .contain)
                                .frame(width: 24, height: 24)
                            PixelText(text: template.title.uppercased(), size: 8, alignment: .leading)
                                .lineLimit(1)
                                .minimumScaleFactor(0.35)
                                .allowsTightening(true)
                            Spacer()
                            Image(systemName: "plus.square.fill")
                        }
                        .font(.custom(PixelFont.name, size: 8, relativeTo: .caption))
                        .foregroundStyle(.white)
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var existingHabits: some View {
        PixelPanel(background: Color(red: 0.93, green: 0.42, blue: 0.2), asset: .uiPanelOrange) {
            VStack(alignment: .leading, spacing: 12) {
                PixelText(text: "ACTIVE QUESTS", size: 13, color: .yellow, alignment: .leading)
                if store.habits.isEmpty {
                    PixelText(text: "NO HABITS. INSERT COIN TO START", size: 10, alignment: .leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    ForEach(store.habits) { habit in
                        HStack(spacing: 10) {
                            AvatarSprite(avatar: habit.avatar, isGameOver: habit.isGameOver)
                                .frame(width: 44, height: 44)
                            VStack(alignment: .leading, spacing: 5) {
                                PixelText(text: habit.title.uppercased(), size: 10, alignment: .leading)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.35)
                                    .allowsTightening(true)
                                PixelText(text: "\(habit.category.rawValue.uppercased())  BEST \(habit.bestStreak)", size: 7, alignment: .leading)
                            }
                            .foregroundStyle(.white)
                            Spacer()
                            Button {
                                beginEditing(habit)
                            } label: {
                                Image(systemName: "pencil")
                                    .frame(width: 38, height: 38)
                            }
                            .accessibilityLabel("Edit \(habit.title)")
                            Button(role: .destructive) {
                                deleteCandidate = habit
                            } label: {
                                Image(systemName: "trash")
                                    .frame(width: 38, height: 38)
                            }
                            .accessibilityLabel("Delete \(habit.title)")
                        }
                        .padding(.vertical, 7)
                    }
                }
            }
        }
    }

    private func save() {
        guard validationMessage == nil else { return }
        if let editingHabit {
            store.updateHabit(editingHabit, title: title, category: category, avatar: avatar)
            resetForm()
        } else {
            store.createHabit(title: title, category: category, avatar: avatar)
            resetForm()
            onClose()
        }
    }

    private func beginEditing(_ habit: Habit) {
        editingHabit = habit
        title = habit.title
        category = habit.category
        avatar = habit.avatar
        titleFocused = true
    }

    private func resetForm() {
        title = ""
        category = .health
        avatar = .yellowBird
        editingHabit = nil
        titleFocused = false
    }
}

struct DeleteHabitConfirmation: View {
    let habit: Habit
    let onCancel: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Color.black.opacity(0.55)
            .ignoresSafeArea()
            .overlay {
                PixelPanel(background: Color(red: 0.9, green: 0.32, blue: 0.28), asset: .uiPanelOrange) {
                    VStack(spacing: 16) {
                        PixelText(text: "DELETE QUEST?", size: 15, color: .yellow)
                        PixelText(text: habit.title.uppercased(), size: 10)
                        PixelText(text: "STREAK, HISTORY, AND MEDALS WILL BE LOST.", size: 8)
                        HStack(spacing: 12) {
                            PixelGameButton(title: "CANCEL", color: .gray, asset: .uiButtonDanger, action: onCancel)
                            PixelGameButton(title: "DELETE", color: .red, asset: .uiButtonDanger, action: onDelete)
                        }
                    }
                }
                .padding(28)
                .frame(maxWidth: 460)
            }
    }
}

struct CategoryBadge: View {
    let category: HabitCategory
    var textColor: Color = .white

    var body: some View {
        HStack(spacing: 7) {
            PixelCatalogImage(asset: category.asset, mode: .contain)
                .frame(width: 22, height: 22)
            PixelText(text: category.rawValue.uppercased(), size: 8, color: textColor, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
        }
    }
}

struct CategoryDropdown: View {
    @Binding var selection: HabitCategory
    @Binding var isOpen: Bool

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.24, dampingFraction: 0.86)) {
                    isOpen.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    CategoryBadge(category: selection)
                    Spacer()
                    PixelText(text: isOpen ? "UP" : "DOWN", size: 8)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(
                    ZStack {
                        Color.white.opacity(PixelAsset.uiInputTextField.hasImage ? 0 : 0.92)
                        PixelCatalogImage(asset: .uiInputTextField, mode: .fill)
                    }
                )
                .overlay {
                    if !PixelAsset.uiInputTextField.hasImage {
                        Rectangle().stroke(.black, lineWidth: 3)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Selected category \(selection.rawValue)")

            if isOpen {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(HabitCategory.allCases) { category in
                            Button {
                                selection = category
                                withAnimation(.spring(response: 0.22, dampingFraction: 0.9)) {
                                    isOpen = false
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    CategoryBadge(category: category)
                                    Spacer()
                                    if selection == category {
                                        PixelText(text: "OK", size: 8)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(selection == category ? Color.yellow.opacity(0.35) : Color.white.opacity(0.72))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 220)
                .background(Color(red: 0.98, green: 0.78, blue: 0.36))
                .overlay(Rectangle().stroke(.black, lineWidth: 3))
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }
}

struct ScoresOverlay: View {
    let habits: [Habit]

    var body: some View {
        OverlayShell(title: "HIGH SCORES") {
            ScrollView {
                VStack(spacing: 18) {
                    scoreSummary
                    medalCase
                    chart
                }
                .padding(.bottom, 28)
            }
        }
    }

    private var scoreSummary: some View {
        PixelPanel {
            VStack(spacing: 12) {
                PixelText(text: "LEADERBOARD", size: 14, color: .yellow)
                if habits.isEmpty {
                    PixelText(text: "NO SCORES YET", size: 11)
                } else {
                    ForEach(habits.sorted { $0.bestStreak > $1.bestStreak }) { habit in
                        HStack {
                                PixelText(text: habit.title.uppercased(), size: 8, alignment: .leading)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.35)
                                    .allowsTightening(true)
                            Spacer()
                            PixelText(text: "CURRENT \(habit.currentStreak)", size: 7)
                            PixelText(text: "BEST \(habit.bestStreak)", size: 7)
                        }
                        .foregroundStyle(.white)
                        .padding(.vertical, 7)
                    }
                }
            }
        }
    }

    private var medalCase: some View {
        ZStack {
            PixelCatalogImage(asset: .uiPanelAchievementShowcase, mode: .contain)
            VStack(spacing: 8) {
                PixelText(text: "MEDALS", size: 12, color: .yellow)
                HStack(spacing: 10) {
                    ForEach(MedalTier.allCases) { tier in
                        let unlocked = unlockedMedal(for: tier)
                        MedalCard(tier: tier, habitTitle: unlocked?.habitTitle, isUnlocked: unlocked != nil)
                    }
                }
            }
            .padding(.horizontal, 44)
            .padding(.top, 78)
            .padding(.bottom, 22)
        }
        .aspectRatio(1280.0 / 689.0, contentMode: .fit)
        .frame(maxWidth: .infinity)
    }

    private func unlockedMedal(for tier: MedalTier) -> (habitTitle: String, unlockedAt: Date)? {
        habits
            .flatMap { habit in
                habit.medals
                    .filter { $0.tier == tier }
                    .map { (habitTitle: habit.title, unlockedAt: $0.unlockedAt) }
            }
            .sorted { $0.unlockedAt > $1.unlockedAt }
            .first
    }

    private var chart: some View {
        PixelPanel(background: Color(red: 0.18, green: 0.46, blue: 0.28), asset: .uiPanelDark) {
            VStack(alignment: .leading, spacing: 12) {
                PixelText(text: "DAYS PLAYED", size: 14, color: .yellow, alignment: .leading)
                let scores = lastSevenDayScores()
                if scores.allSatisfy({ $0.value == 0 }) {
                    PixelText(text: "TAP A HABIT TO DRAW THE FIRST BAR", size: 10, alignment: .leading)
                } else {
                    DailyScoreChart(scores: scores)
                        .frame(height: 190)
                }
            }
        }
    }

    private func lastSevenDayScores(calendar: Calendar = .current) -> [DailyQuestScore] {
        let startOfToday = calendar.startOfDay(for: Date())
        let dates = (0..<7).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: startOfToday)
        }

        return dates.map { day in
            let nextDay = calendar.date(byAdding: .day, value: 1, to: day) ?? day
            let isFinishedDay = day < startOfToday

            let value = habits.reduce(0) { total, habit in
                guard habit.createdAt < nextDay else { return total }
                let didTap = habit.history.contains { record in
                    record.outcome == .success && record.date >= day && record.date < nextDay
                }
                if didTap { return total + 1 }
                if isFinishedDay { return total - 1 }
                return total
            }

            return DailyQuestScore(date: day, value: value)
        }
    }
}

struct DailyQuestScore: Identifiable {
    let date: Date
    let value: Int

    var id: Date { date }
}

struct DailyScoreChart: View {
    let scores: [DailyQuestScore]

    private var maxMagnitude: Int {
        max(scores.map { abs($0.value) }.max() ?? 0, 1)
    }

    var body: some View {
        GeometryReader { proxy in
            let plotHeight = max(proxy.size.height - 34, 1)
            let halfHeight = plotHeight / 2

            HStack(alignment: .top, spacing: 8) {
                VStack {
                    PixelText(text: "\(maxMagnitude)", size: 7, color: .yellow)
                    Spacer()
                    PixelText(text: "0", size: 7)
                    Spacer()
                    PixelText(text: "-\(maxMagnitude)", size: 7, color: .red)
                }
                .frame(width: 34, height: plotHeight)

                VStack(spacing: 6) {
                    ZStack(alignment: .topLeading) {
                        Rectangle()
                            .fill(Color.white.opacity(0.16))
                            .frame(height: 3)
                            .offset(y: halfHeight)

                        HStack(alignment: .top, spacing: 8) {
                            ForEach(scores) { score in
                                DailyScoreBar(score: score, maxMagnitude: maxMagnitude, halfHeight: halfHeight)
                            }
                        }
                    }
                    .frame(height: plotHeight)
                    .frame(maxWidth: .infinity)

                    HStack(spacing: 8) {
                        ForEach(scores) { score in
                            PixelText(text: score.date.mmddString, size: 6)
                                .lineLimit(1)
                                .minimumScaleFactor(0.45)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Last seven days quest score chart")
    }
}

struct DailyScoreBar: View {
    let score: DailyQuestScore
    let maxMagnitude: Int
    let halfHeight: CGFloat

    private var barHeight: CGFloat {
        let normalized = CGFloat(abs(score.value)) / CGFloat(max(maxMagnitude, 1))
        return max(score.value == 0 ? 0 : 8, normalized * halfHeight)
    }

    private var barColor: Color {
        if score.value > 0 { return .green }
        if score.value < 0 { return .red }
        return .gray
    }

    var body: some View {
        ZStack(alignment: .top) {
            if score.value > 0 {
                Rectangle()
                    .fill(barColor)
                    .border(.black, width: 2)
                    .frame(height: barHeight)
                    .offset(y: halfHeight - barHeight)
            } else if score.value < 0 {
                Rectangle()
                    .fill(barColor)
                    .border(.black, width: 2)
                    .frame(height: barHeight)
                    .offset(y: halfHeight)
            } else {
                Rectangle()
                    .fill(Color.white.opacity(0.35))
                    .frame(height: 3)
                    .offset(y: halfHeight)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityLabel("\(score.date.mmddString): \(score.value)")
    }
}

private extension Date {
    var mmddString: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MM.dd"
        return formatter.string(from: self)
    }
}

struct MedalCard: View {
    let tier: MedalTier
    let habitTitle: String?
    let isUnlocked: Bool

    var body: some View {
        VStack(spacing: 8) {
            PixelCatalogImage(asset: tier.asset, mode: .contain)
                .frame(width: 34, height: 34)
                .saturation(isUnlocked ? 1 : 0)
                .brightness(isUnlocked ? 0 : -0.18)
                .opacity(isUnlocked ? 1 : 0.42)
            PixelText(text: tier.rawValue, size: 6, color: .white)
            PixelText(text: isUnlocked ? (habitTitle ?? "").uppercased() : "\(tier.threshold) DAYS", size: 5, color: .white)
                .lineLimit(1)
                .minimumScaleFactor(0.35)
                .allowsTightening(true)
        }
        .frame(maxWidth: .infinity)
        .accessibilityLabel(isUnlocked ? "\(tier.rawValue) medal unlocked" : "\(tier.rawValue) medal locked until \(tier.threshold) days")
    }
}

struct ManualOverlay: View {
    var body: some View {
        OverlayShell(title: "GAME MANUAL") {
            ScrollView {
                ZStack {
                    PixelCatalogImage(asset: .overlayManualScroll, mode: .cover)
                    VStack(alignment: .leading, spacing: 16) {
                        ManualRule(asset: .manualRuleTapFlight, title: "ONE TAP = FLIGHT", description: "Press TAP once a day to confirm the habit and clear today's pipe.")
                        ManualRule(asset: .manualRuleMissCrash, title: "MISS = CRASH", description: "A day without a tap burns the current streak the next time the app checks in.")
                        ManualRule(asset: .manualRuleBestScore, title: "BEST SAVES", description: "Your best score stays on the board even after GAME OVER.")
                        ManualRule(asset: .manualRuleMedals, title: "MEDALS", description: "Reach 7, 21, 50, and 100 days to unlock pixel medals.")
                        ManualRule(asset: .manualRulePlayAgain, title: "PLAY AGAIN", description: "After a crash, restart from zero and keep flying.")
                    }
                    .padding(.horizontal, 66)
                    .padding(.vertical, 72)
                }
                .frame(maxWidth: 560)
                .padding(.bottom, 28)
            }
        }
    }
}

struct ManualRule: View {
    let asset: PixelAsset
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            PixelCatalogImage(asset: asset, mode: .contain)
                .frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 7) {
                Text(title)
                    .font(.custom(PixelFont.name, size: 11, relativeTo: .headline))
                    .foregroundStyle(.black)
                Text(description)
                    .font(.custom(PixelFont.name, size: 9, relativeTo: .body))
                    .foregroundStyle(.black.opacity(0.78))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct MedalUnlockOverlay: View {
    let habitTitle: String
    let tier: MedalTier
    let onClose: () -> Void

    var body: some View {
        Color.black.opacity(0.38)
            .ignoresSafeArea()
            .overlay {
                PixelPanel(background: tier.color.opacity(0.92), asset: .uiPanelDark) {
                    VStack(spacing: 16) {
                        PixelCatalogImage(asset: tier.asset, mode: .contain)
                            .frame(width: 76, height: 76)
                        PixelText(text: "\(tier.rawValue) MEDAL UNLOCKED!", size: 15, color: .yellow)
                        PixelText(text: habitTitle.uppercased(), size: 10)
                        PixelGameButton(title: "OK", action: onClose)
                    }
                }
                .padding(28)
                .frame(maxWidth: 430)
            }
    }
}

struct OverlayShell<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            Color.black.opacity(0.56)
                .ignoresSafeArea()
            PixelBackground()
                .opacity(0.6)
                .blur(radius: 1)
            VStack(spacing: 14) {
                PixelText(text: title, size: 17, color: .yellow, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                content
            }
            .padding(.horizontal, 18)
            .safeAreaPadding(.top, 12)
            .safeAreaPadding(.bottom, 88)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

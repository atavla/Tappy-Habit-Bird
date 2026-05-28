import Foundation
import SwiftUI

enum HabitCategory: String, CaseIterable, Codable, Identifiable {
    case health = "Health"
    case activity = "Activity"
    case growth = "Growth"
    case sleep = "Sleep"
    case nutrition = "Nutrition"
    case mentality = "Mindset"
    case focus = "Focus"
    case learning = "Learning"
    case home = "Home"
    case sport = "Sport"
    case productivity = "Productivity"
    case social = "Social"
    case finance = "Finance"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .health: "cross.case.fill"
        case .activity: "figure.walk"
        case .growth: "book.fill"
        case .sleep: "moon.stars.fill"
        case .nutrition: "carrot.fill"
        case .mentality: "brain.head.profile"
        case .focus: "iphone.slash"
        case .learning: "graduationcap.fill"
        case .home: "house.fill"
        case .sport: "dumbbell.fill"
        case .productivity: "checklist.checked"
        case .social: "hands.clap.fill"
        case .finance: "creditcard.fill"
        }
    }

    var tint: Color {
        switch self {
        case .health: .red
        case .activity: .green
        case .growth: .indigo
        case .sleep: .purple
        case .nutrition: .orange
        case .mentality: .mint
        case .focus: .cyan
        case .learning: .blue
        case .home: .brown
        case .sport: .pink
        case .productivity: .yellow
        case .social: .teal
        case .finance: .secondary
        }
    }
}

enum HabitAvatar: String, CaseIterable, Codable, Identifiable {
    case yellowBird = "Yellow Bird"
    case blueFish = "Blue Fish"
    case redDragon = "Red Dragon"
    case pixelRobot = "Pixel Robot"
    case greenGnome = "Green Gnome"
    case samuraiCat = "Samurai Cat"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .yellowBird: "bird.fill"
        case .blueFish: "fish.fill"
        case .redDragon: "flame.fill"
        case .pixelRobot: "cpu.fill"
        case .greenGnome: "leaf.fill"
        case .samuraiCat: "cat.fill"
        }
    }

    var color: Color {
        switch self {
        case .yellowBird: .yellow
        case .blueFish: .cyan
        case .redDragon: .red
        case .pixelRobot: .gray
        case .greenGnome: .green
        case .samuraiCat: .orange
        }
    }
}

enum MedalTier: String, CaseIterable, Codable, Identifiable {
    case bronze = "BRONZE"
    case silver = "SILVER"
    case gold = "GOLD"
    case platinum = "PLATINUM"

    var id: String { rawValue }

    var threshold: Int {
        switch self {
        case .bronze: 7
        case .silver: 21
        case .gold: 50
        case .platinum: 100
        }
    }

    var symbol: String {
        switch self {
        case .bronze: "3.circle.fill"
        case .silver: "2.circle.fill"
        case .gold: "1.circle.fill"
        case .platinum: "diamond.fill"
        }
    }

    var color: Color {
        switch self {
        case .bronze: .brown
        case .silver: .gray
        case .gold: .yellow
        case .platinum: .cyan
        }
    }
}

struct HabitMedal: Identifiable, Codable, Equatable {
    let id: UUID
    let tier: MedalTier
    let unlockedAt: Date
}

struct HabitDayRecord: Identifiable, Codable, Equatable {
    enum Outcome: String, Codable {
        case success
        case missed
    }

    let id: UUID
    let date: Date
    let outcome: Outcome
}

struct Habit: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var category: HabitCategory
    var avatar: HabitAvatar
    var createdAt: Date
    var currentStreak: Int
    var bestStreak: Int
    var lastCheckInDate: Date?
    var isGameOver: Bool
    var medals: [HabitMedal]
    var history: [HabitDayRecord]

    var completedToday: Bool {
        guard let lastCheckInDate else { return false }
        return Calendar.current.isDateInToday(lastCheckInDate)
    }

    static func new(title: String, category: HabitCategory, avatar: HabitAvatar) -> Habit {
        Habit(
            id: UUID(),
            title: title,
            category: category,
            avatar: avatar,
            createdAt: Date(),
            currentStreak: 0,
            bestStreak: 0,
            lastCheckInDate: nil,
            isGameOver: false,
            medals: [],
            history: []
        )
    }
}

struct HabitTemplate: Identifiable {
    let id = UUID()
    let title: String
    let category: HabitCategory

    static let starterPack: [HabitTemplate] = [
        .init(title: "Drink water in the morning", category: .health),
        .init(title: "Walk 10,000 steps", category: .activity),
        .init(title: "Read for 15 minutes", category: .growth),
        .init(title: "Sleep before 11:30 PM", category: .sleep),
        .init(title: "No sugar today", category: .nutrition),
        .init(title: "Meditate for 5 minutes", category: .mentality),
        .init(title: "Do morning exercise", category: .activity),
        .init(title: "No social apps after wake", category: .focus),
        .init(title: "Learn 5 new words", category: .learning),
        .init(title: "Eat vegetables", category: .nutrition),
        .init(title: "Clean for 10 minutes", category: .home),
        .init(title: "Make the bed", category: .home),
        .init(title: "Do 30 push-ups", category: .sport),
        .init(title: "Plan tomorrow", category: .productivity),
        .init(title: "Take a 15-min walk", category: .health),
        .init(title: "Take vitamins", category: .health),
        .init(title: "Drink 2 liters of water", category: .health),
        .init(title: "Do a kind deed", category: .social),
        .init(title: "Take a contrast shower", category: .health),
        .init(title: "Track daily expenses", category: .finance)
    ]
}

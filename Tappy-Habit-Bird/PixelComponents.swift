import SwiftUI
import UIKit
import CoreText

enum PixelImageFillMode {
    case cover
    case contain
    case fill
}

enum PixelAsset: String {
    case uiButtonCorner = "ui_button_corner"
    case uiButtonMainHome = "ui_button_main_home"
    case uiButtonMainNewGame = "ui_button_main_new_game"
    case uiButtonMainScores = "ui_button_main_scores"
    case uiButtonMainManual = "ui_button_main_manual"
    case uiButtonMainRefresh = "ui_button_main_refresh"
    case uiButtonPrimary = "ui_button_primary"
    case uiButtonDanger = "ui_button_danger"
    case uiTabBarBackground = "ui_tab_bar_background"
    case uiPanelParchment = "ui_panel_parchment"
    case uiPanelBlue = "ui_panel_blue"
    case uiPanelOrange = "ui_panel_orange"
    case uiPanelDark = "ui_panel_dark"
    case uiPanelAchievementShowcase = "ui_panel_achievement_showcase"
    case uiInputTextField = "ui_input_text_field"
    case gameFieldDayBackground = "game_field_day_background"
    case gameFieldCloud = "game_field_cloud"
    case gameFieldCitySilhouette = "game_field_city_silhouette"
    case gameFieldGroundTile = "game_field_ground_tile"
    case gameFieldPipeGreen = "game_field_pipe_green"
    case gameFieldPipeTop = "game_field_pipe_top"
    case gameFieldPipeBottom = "game_field_pipe_bottom"
    case gameFieldPipeVertical = "game_field_pipe_vertical"
    case characterYellowBirdIdle = "character_yellow_bird_idle"
    case characterBlueFishIdle = "character_blue_fish_idle"
    case characterRedDragonIdle = "character_red_dragon_idle"
    case characterPixelRobotIdle = "character_pixel_robot_idle"
    case characterGreenGnomeIdle = "character_green_gnome_idle"
    case characterSamuraiCatIdle = "character_samurai_cat_idle"
    case medalBronze = "medal_bronze"
    case medalSilver = "medal_silver"
    case medalGold = "medal_gold"
    case medalPlatinum = "medal_platinum"
    case overlayGameOverCracks = "overlay_game_over_cracks"
    case overlayManualScroll = "overlay_manual_scroll"
    case emptyNoHabitsScene = "empty_no_habits_scene"
    case manualRuleTapFlight = "manual_rule_tap_flight"
    case manualRuleMissCrash = "manual_rule_miss_crash"
    case manualRuleBestScore = "manual_rule_best_score"
    case manualRuleMedals = "manual_rule_medals"
    case manualRulePlayAgain = "manual_rule_play_again"
    case categoryHealth = "category_health"
    case categoryActivity = "category_activity"
    case categoryGrowth = "category_growth"
    case categorySleep = "category_sleep"
    case categoryNutrition = "category_nutrition"
    case categoryMindset = "category_mindset"
    case categoryFocus = "category_focus"
    case categoryLearning = "category_learning"
    case categoryHome = "category_home"
    case categorySport = "category_sport"
    case categoryProductivity = "category_productivity"
    case categorySocial = "category_social"
    case categoryFinance = "category_finance"

    var image: UIImage? {
        UIImage(named: rawValue)
    }

    var hasImage: Bool {
        image != nil
    }
}

enum PixelFont {
    static let name = "PressStart2P-Regular"
    static let fileName = "PressStart2P-Regular"
    static let fileExtension = "ttf"

    static func register() {
        guard let url = Bundle.main.url(forResource: fileName, withExtension: fileExtension) else {
            return
        }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

struct PixelCatalogImage: View {
    let asset: PixelAsset
    var mode: PixelImageFillMode = .cover

    var body: some View {
        Group {
            if let image = asset.image {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .modifier(PixelImageModeModifier(mode: mode))
            } else {
                PixelAssetPlaceholder(assetName: asset.rawValue)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

struct PixelAssetPlaceholder: View {
    let assetName: String

    var body: some View {
        ZStack {
            Rectangle()
                .fill(Color.black.opacity(0.06))
            Rectangle()
                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                .foregroundStyle(Color.black.opacity(0.55))
            Text(assetName)
                .font(.custom(PixelFont.name, size: 13, relativeTo: .caption))
                .foregroundStyle(Color.black.opacity(0.78))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.25)
                .allowsTightening(true)
                .padding(6)
        }
    }
}

struct PixelArtResource {
    let name: String
    let extensionName: String = "png"
    let subdirectory: String? = nil

    static let emptyNoHabits = PixelArtResource(name: "ui_empty_no_habits_scene")
    static let manualScrollFrame = PixelArtResource(name: "ui_manual_scroll_frame")
}

struct PixelArtImage: View {
    let resource: PixelArtResource
    let mode: PixelImageFillMode

    var body: some View {
        Group {
            if let uiImage {
                Image(uiImage: uiImage)
                    .interpolation(.none)
                    .resizable()
                    .modifier(PixelImageModeModifier(mode: mode))
            } else {
                PixelAssetPlaceholder(assetName: resource.name)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private var uiImage: UIImage? {
        guard let url = Bundle.main.url(forResource: resource.name, withExtension: resource.extensionName, subdirectory: resource.subdirectory) else {
            return nil
        }
        return UIImage(contentsOfFile: url.path)
    }
}

private struct PixelImageModeModifier: ViewModifier {
    let mode: PixelImageFillMode

    func body(content: Content) -> some View {
        switch mode {
        case .cover:
            content.scaledToFill()
        case .contain:
            content.scaledToFit()
        case .fill:
            content
        }
    }
}

struct PixelText: View {
    let text: String
    var size: CGFloat = 14
    var color: Color = .white
    var alignment: TextAlignment = .center

    var body: some View {
        ZStack {
            ForEach(outlineOffsets, id: \.self) { offset in
                textLayer
                    .foregroundStyle(.black)
                    .offset(x: offset.width, y: offset.height)
            }
            textLayer
                .foregroundStyle(color)
        }
        .minimumScaleFactor(0.72)
    }

    private var textLayer: some View {
        Text(text)
            .font(.custom(PixelFont.name, size: size, relativeTo: .body))
            .multilineTextAlignment(alignment)
            .lineSpacing(5)
    }

    private var outlineOffsets: [CGSize] {
        [
            CGSize(width: -1, height: -1),
            CGSize(width: 0, height: -1),
            CGSize(width: 1, height: -1),
            CGSize(width: -1, height: 0),
            CGSize(width: 1, height: 0),
            CGSize(width: -1, height: 1),
            CGSize(width: 0, height: 1),
            CGSize(width: 1, height: 1)
        ]
    }
}

struct PixelPanel<Content: View>: View {
    var background: Color = Color(red: 0.98, green: 0.78, blue: 0.36)
    var asset: PixelAsset = .uiPanelParchment
    var horizontalPadding: CGFloat = 32
    var verticalPadding: CGFloat = 26
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background(
                PixelCatalogImage(asset: asset, mode: .fill)
                    .background(background.opacity(asset.hasImage ? 0 : 1))
            )
    }
}

struct PixelGameButton: View {
    let title: String
    var color: Color = Color(red: 1, green: 0.55, blue: 0)
    var asset: PixelAsset = .uiButtonPrimary
    let action: () -> Void

    @State private var pressed = false

    var body: some View {
        Button {
            withAnimation(.easeOut(duration: 0.08)) { pressed = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                pressed = false
                action()
            }
        } label: {
            PixelText(text: title, size: 13)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    ZStack {
                        PixelCatalogImage(asset: asset, mode: .fill)
                            .background(color.opacity(asset.hasImage ? 0 : 1))
                    }
                )
                .offset(y: pressed ? 2 : 0)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct PixelCornerButton: View {
    let asset: PixelAsset
    let symbolName: String
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                PixelCatalogImage(asset: asset, mode: .fill)
                    .background(Color(red: 0.98, green: 0.78, blue: 0.27).opacity(asset.hasImage ? 0 : 1))
            }
            .frame(width: 54, height: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

struct PixelBackground: View {
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                PixelCatalogImage(asset: .gameFieldDayBackground, mode: .cover)
                    .background(
                        LinearGradient(
                            colors: [
                                Color(red: 0.38, green: 0.78, blue: 0.84),
                                Color(red: 0.44, green: 0.84, blue: 0.94),
                                Color(red: 0.56, green: 0.91, blue: 0.95)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .opacity(PixelAsset.gameFieldDayBackground.hasImage ? 0 : 1)
                    )
                if !PixelAsset.gameFieldDayBackground.hasImage {
                    cloud(at: CGPoint(x: proxy.size.width * 0.18, y: 90), scale: 1.1)
                    cloud(at: CGPoint(x: proxy.size.width * 0.78, y: 165), scale: 0.75)
                    cloud(at: CGPoint(x: proxy.size.width * 0.32, y: proxy.size.height * 0.52), scale: 0.6)
                    city(width: proxy.size.width).frame(maxHeight: .infinity, alignment: .bottom)
                    ground
                }
            }
            .ignoresSafeArea()
        }
    }

    private func cloud(at point: CGPoint, scale: CGFloat) -> some View {
        PixelCatalogImage(asset: .gameFieldCloud, mode: .contain)
            .frame(width: 128, height: 54)
        .scaleEffect(scale)
        .position(point)
    }

    private func city(width: CGFloat) -> some View {
        PixelCatalogImage(asset: .gameFieldCitySilhouette, mode: .cover)
            .frame(height: 135)
        .padding(.horizontal, 10)
        .padding(.bottom, 82)
    }

    private var ground: some View {
        VStack(spacing: 0) {
            Spacer()
            PixelCatalogImage(asset: .gameFieldGroundTile, mode: .fill)
                .frame(height: 26)
                .background(Color(red: 0.44, green: 0.76, blue: 0.16).opacity(PixelAsset.gameFieldGroundTile.hasImage ? 0 : 1))
            PixelCatalogImage(asset: .gameFieldGroundTile, mode: .fill)
                .frame(height: 58)
                .background(Color(red: 0.9, green: 0.69, blue: 0.32).opacity(PixelAsset.gameFieldGroundTile.hasImage ? 0 : 1))
        }
    }
}

struct PixelDirtPattern: View {
    var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                for index in 0..<42 {
                    let x = CGFloat((index * 37) % Int(max(size.width, 1)))
                    let y = CGFloat((index * 19) % Int(max(size.height, 1)))
                    context.fill(Path(CGRect(x: x, y: y, width: 7, height: 7)), with: .color(Color(red: 0.65, green: 0.43, blue: 0.12)))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

struct PixelPipe: View {
    let dateText: String
    let score: Int

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                PixelCatalogImage(asset: .gameFieldPipeTop, mode: .fill)
                    .background(Color(red: 0.45, green: 0.75, blue: 0.18).opacity(PixelAsset.gameFieldPipeTop.hasImage ? 0 : 1))
                PixelText(text: dateText, size: 18, color: .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .padding(.horizontal, 6)
            }
            .frame(width: 104, height: 40)
            ZStack {
                PixelCatalogImage(asset: .gameFieldPipeBottom, mode: .fill)
                    .background(Color(red: 0.38, green: 0.67, blue: 0.13).opacity(PixelAsset.gameFieldPipeBottom.hasImage ? 0 : 1))
                PixelText(text: "[ \(score) ]", size: 18, color: .yellow)
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .padding(.horizontal, 6)
            }
            .frame(width: 78, height: 118)
        }
        .accessibilityHidden(true)
    }
}

extension HabitAvatar {
    var asset: PixelAsset {
        switch self {
        case .yellowBird: .characterYellowBirdIdle
        case .blueFish: .characterBlueFishIdle
        case .redDragon: .characterRedDragonIdle
        case .pixelRobot: .characterPixelRobotIdle
        case .greenGnome: .characterGreenGnomeIdle
        case .samuraiCat: .characterSamuraiCatIdle
        }
    }
}

extension HabitCategory {
    var asset: PixelAsset {
        switch self {
        case .health: .categoryHealth
        case .activity: .categoryActivity
        case .growth: .categoryGrowth
        case .sleep: .categorySleep
        case .nutrition: .categoryNutrition
        case .mentality: .categoryMindset
        case .focus: .categoryFocus
        case .learning: .categoryLearning
        case .home: .categoryHome
        case .sport: .categorySport
        case .productivity: .categoryProductivity
        case .social: .categorySocial
        case .finance: .categoryFinance
        }
    }
}

extension MedalTier {
    var asset: PixelAsset {
        switch self {
        case .bronze: .medalBronze
        case .silver: .medalSilver
        case .gold: .medalGold
        case .platinum: .medalPlatinum
        }
    }
}

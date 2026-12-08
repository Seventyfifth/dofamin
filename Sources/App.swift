import SwiftUI
import UIKit
import AudioToolbox

@main
struct DofaminApp: App {
    @StateObject private var game = Game()
    var body: some Scene {
        WindowGroup {
            RootView(game: game)
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .preferredColorScheme(.light)
        }
    }
}

// MARK: - Haptics & sound

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func medium() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func thud() { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
}

enum Sound {
    static var on: Bool {
        get { !UserDefaults.standard.bool(forKey: "muted") }
        set { UserDefaults.standard.set(!newValue, forKey: "muted") }
    }
    static func tap() { if on { AudioServicesPlaySystemSound(1104) } }
    static func win() { if on { AudioServicesPlaySystemSound(1016) } }
    static func lose() { if on { AudioServicesPlaySystemSound(1053) } }
}

// MARK: - Style helpers

extension Font {
    static func heavy(_ size: CGFloat) -> Font { .system(size: size, weight: .black, design: .rounded) }
    static func bold(_ size: CGFloat) -> Font { .system(size: size, weight: .bold, design: .rounded) }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

struct Shake: GeometryEffect {
    var amount: CGFloat = 14
    var shakes: CGFloat = 4
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(animatableData * .pi * shakes), y: 0))
    }
}

func after(_ seconds: Double, _ work: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
}

import SwiftUI
import Combine

enum Phase: Equatable {
    case menu, intro, playing, result(Bool), speedUp, over
}

enum Micro: CaseIterable {
    case keys, tabs, stove, tiktok, alarm, coffee, thought, pill, phone, mom, focus, priority

    var title: String {
        switch self {
        case .keys: return "НАЙДИ\nКЛЮЧИ!"
        case .tabs: return "ЗАКРОЙ\nВКЛАДКИ!"
        case .stove: return "ВЫКЛЮЧИ\nПЛИТУ!"
        case .tiktok: return "НЕ\nОТКРЫВАЙ!"
        case .alarm: return "ПРОСНИСЬ!"
        case .coffee: return "ДОПЕЙ\nКОФЕ!"
        case .thought: return "ПОЙМАЙ\nМЫСЛЬ!"
        case .pill: return "ВЫПЕЙ\nТАБЛЕТКУ!"
        case .phone: return "ПОЛОЖИ\nТЕЛЕФОН!"
        case .mom: return "ОТВЕТЬ\nМАМЕ!"
        case .focus: return "НЕ\nОТВЛЕКАЙСЯ!"
        case .priority: return "ЧТО\nВАЖНЕЕ?"
        }
    }

    var hint: String {
        switch self {
        case .keys: return "ты опять опаздываешь"
        case .tabs: return "их было три. как?"
        case .stove: return "ты точно выключил?"
        case .tiktok: return "не трогай экран вообще"
        case .alarm: return "это уже пятый будильник"
        case .coffee: return "зажми кружку. он остыл 4 часа назад"
        case .thought: return "она была важная"
        case .pill: return "перетащи в рот"
        case .phone: return "смахни его подальше"
        case .mom: return "сообщению три недели"
        case .focus: return "зажми кружок и держи"
        case .priority: return "только честно"
        }
    }

    var color: Color {
        switch self {
        case .keys: return Color(hex: 0xFFD23F)
        case .tabs: return Color(hex: 0x4D7CFE)
        case .stove: return Color(hex: 0xFF7A2F)
        case .tiktok: return Color(hex: 0x141414)
        case .alarm: return Color(hex: 0xFF3B5C)
        case .coffee: return Color(hex: 0xD9B48F)
        case .thought: return Color(hex: 0xB98CFF)
        case .pill: return Color(hex: 0x3DDBB7)
        case .phone: return Color(hex: 0xFF9EC4)
        case .mom: return Color(hex: 0x8BE38B)
        case .focus: return Color(hex: 0xF4F1EA)
        case .priority: return Color(hex: 0x2D2A32)
        }
    }

    var dark: Bool { self == .tiktok || self == .priority || self == .tabs }

    var winsOnTimeout: Bool { self == .tiktok }

    var baseDuration: Double {
        switch self {
        case .keys: return 5
        case .tabs: return 4.6
        case .stove: return 4
        case .tiktok: return 3.6
        case .alarm: return 5.5
        case .coffee: return 4.6
        case .thought: return 4.6
        case .pill: return 4.4
        case .phone: return 3.6
        case .mom: return 5
        case .focus: return 4
        case .priority: return 4
        }
    }
}

/// Separate clock so only the fuse redraws 60 times a second.
final class Clock: ObservableObject {
    @Published var left: Double = 1
}

final class Game: ObservableObject {
    @Published var phase: Phase = .menu
    @Published var lives = 4
    @Published var score = 0
    @Published var streak = 0
    @Published var round = 0
    @Published var current: Micro = .keys
    @Published var roundID = UUID()
    @Published var best: Int = UserDefaults.standard.integer(forKey: "best")
    @Published var newBest = false
    @Published var soundOn: Bool = Sound.on {
        didSet { Sound.on = soundOn }
    }

    let clock = Clock()
    var passOnTimeout = false

    private var bag: [Micro] = []
    private var timer: AnyCancellable?
    private var started = Date()
    private var duration: Double = 5
    private var session = 0

    static let maxSpeed = 2.3

    var speed: Double { min(1 + Double(round / 4) * 0.13, Game.maxSpeed) }
    var hyperfocus: Bool { streak >= 5 }

    func start() {
        session += 1
        lives = 4
        score = 0
        streak = 0
        round = 0
        newBest = false
        bag = []
        next()
    }

    func quit() {
        session += 1
        timer?.cancel()
        phase = .menu
    }

    private func later(_ s: Double, _ work: @escaping () -> Void) {
        let token = session
        after(s) { [weak self] in
            guard let self = self, self.session == token else { return }
            work()
        }
    }

    private func next() {
        if bag.isEmpty {
            bag = Micro.allCases.shuffled()
            if bag.first == current, bag.count > 1 { bag.swapAt(0, 1) }
        }
        current = bag.removeFirst()
        roundID = UUID()
        clock.left = 1
        phase = .intro
        Haptics.medium()
        later(1.05 / sqrt(speed)) { self.begin() }
    }

    private func begin() {
        passOnTimeout = current.winsOnTimeout
        duration = current.baseDuration / pow(speed, 0.85)
        started = Date()
        phase = .playing
        timer?.cancel()
        timer = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tick() }
    }

    private func tick() {
        guard phase == .playing else { return }
        let t = Date().timeIntervalSince(started)
        clock.left = max(0, 1 - t / duration)
        if t >= duration { finish(passOnTimeout) }
    }

    func win() { finish(true) }
    func lose() { finish(false) }

    private func finish(_ ok: Bool) {
        guard phase == .playing else { return }
        timer?.cancel()
        let oldSpeed = speed
        if ok {
            streak += 1
            score += hyperfocus ? 2 : 1
            Haptics.success()
            Sound.win()
        } else {
            streak = 0
            lives -= 1
            Haptics.error()
            Sound.lose()
        }
        round += 1
        phase = .result(ok)
        later(0.75) {
            if self.lives <= 0 {
                self.gameOver()
            } else if self.speed > oldSpeed {
                self.phase = .speedUp
                Haptics.thud()
                self.later(1.1) { self.next() }
            } else {
                self.next()
            }
        }
    }

    private func gameOver() {
        if score > best {
            best = score
            newBest = true
            UserDefaults.standard.set(score, forKey: "best")
        }
        phase = .over
    }

    var rank: String {
        switch score {
        case 0..<4: return "Ты вообще начинал?"
        case 4..<10: return "Открыл 12 вкладок и забыл зачем"
        case 10..<18: return "Почти разобрал почту"
        case 18..<28: return "Сделал дела до дедлайна. Ну почти"
        case 28..<40: return "Дофаминовый воин"
        default: return "Бог гиперфокуса"
        }
    }
}

/// What every microgame gets from the stage.
struct Ctx {
    let speed: Double
    let active: Bool
    let win: () -> Void
    let lose: () -> Void
    let setPass: (Bool) -> Void
}

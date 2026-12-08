import SwiftUI

struct RootView: View {
    @ObservedObject var game: Game
    var body: some View {
        ZStack {
            switch game.phase {
            case .menu:
                MenuView(game: game).transition(.opacity)
            case .over:
                OverView(game: game).transition(.move(edge: .bottom))
            default:
                StageView(game: game).transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: game.phase == .menu)
        .animation(.easeOut(duration: 0.25), value: game.phase == .over)
    }
}

// MARK: - Menu

struct StripesBackground: View {
    @State private var move = false
    var body: some View {
        GeometryReader { geo in
            let colors = Micro.allCases.map { $0.color }
            let w: CGFloat = 70
            HStack(spacing: 0) {
                ForEach(0..<(colors.count * 3), id: \.self) { i in
                    colors[i % colors.count].frame(width: w)
                }
            }
            .frame(height: geo.size.height * 2)
            .rotationEffect(.degrees(-24))
            .offset(x: move ? -w * CGFloat(colors.count) : 0, y: -geo.size.height * 0.5)
            .animation(.linear(duration: 18).repeatForever(autoreverses: false), value: move)
        }
        .ignoresSafeArea()
        .onAppear { move = true }
    }
}

struct MenuView: View {
    @ObservedObject var game: Game
    @State private var bob = false

    var body: some View {
        ZStack {
            StripesBackground()
            VStack(spacing: 18) {
                Spacer()
                Text("🧠")
                    .font(.system(size: 96))
                    .rotationEffect(.degrees(bob ? 8 : -8))
                    .offset(y: bob ? -10 : 6)
                    .animation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true), value: bob)
                    .onAppear { bob = true }

                VStack(spacing: 10) {
                    Text("ДОФАМИН")
                        .font(.heavy(52))
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    Text("12 микро-игр по 4 секунды.\nХватит даже твоего внимания.")
                        .font(.bold(17))
                        .multilineTextAlignment(.center)
                        .opacity(0.75)
                    if game.best > 0 {
                        Text("рекорд: \(game.best)")
                            .font(.heavy(20))
                            .padding(.horizontal, 14).padding(.vertical, 6)
                            .background(Capsule().fill(Color(hex: 0xFFD23F)))
                            .padding(.top, 4)
                    }
                }
                .foregroundColor(.black)
                .padding(.vertical, 26).padding(.horizontal, 22)
                .frame(maxWidth: 360)
                .background(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.9), radius: 0, x: 6, y: 8)
                )
                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(Color.black, lineWidth: 4))
                .padding(.horizontal, 24)

                Spacer()

                Button {
                    Haptics.thud()
                    game.start()
                } label: {
                    Text("ИГРАТЬ")
                        .font(.heavy(34))
                        .foregroundColor(.white)
                        .frame(maxWidth: 320)
                        .padding(.vertical, 22)
                        .background(Capsule().fill(Color.black))
                }
                .buttonStyle(PressStyle())
                .padding(.horizontal, 24)

                Button {
                    game.soundOn.toggle()
                    Haptics.tap()
                } label: {
                    Text(game.soundOn ? "🔊 звук вкл" : "🔇 звук выкл")
                        .font(.bold(16))
                        .foregroundColor(.black)
                        .padding(.horizontal, 16).padding(.vertical, 8)
                        .background(Capsule().fill(Color.white.opacity(0.85)))
                }
                .padding(.bottom, 24)
            }
        }
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Stage

struct StageView: View {
    @ObservedObject var game: Game
    @State private var shake: CGFloat = 0

    private var ink: Color { game.current.dark ? .white : .black }

    private var resultValue: Bool? {
        if case .result(let ok) = game.phase { return ok }
        return nil
    }

    private var ctx: Ctx {
        let g = game
        return Ctx(speed: g.speed,
                   active: g.phase == .playing,
                   win: { g.win() },
                   lose: { g.lose() },
                   setPass: { g.passOnTimeout = $0 })
    }

    var body: some View {
        ZStack {
            game.current.color.ignoresSafeArea()

            VStack(spacing: 0) {
                HUD(game: game, ink: ink)
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                MicroView(micro: game.current, ctx: ctx)
                    .id(game.roundID)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                Fuse(clock: game.clock, ink: ink, burning: game.phase == .playing)
                    .frame(height: 26)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)
            }
            .modifier(Shake(animatableData: shake))

            if game.hyperfocus {
                HyperBorder().allowsHitTesting(false)
            }

            if game.phase == .intro {
                IntroOverlay(micro: game.current)
                    .transition(.asymmetric(insertion: .scale(scale: 0.3).combined(with: .opacity),
                                            removal: .scale(scale: 1.6).combined(with: .opacity)))
            }
            if let ok = resultValue {
                ResultOverlay(ok: ok, hyper: game.hyperfocus)
                    .transition(.opacity)
            }
            if game.phase == .speedUp {
                SpeedOverlay(speed: game.speed)
                    .transition(.scale(scale: 2).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.68), value: game.phase)
        .onChange(of: game.phase) { p in
            if p == .result(false) {
                withAnimation(.linear(duration: 0.45)) { shake += 1 }
            }
        }
    }
}

struct HUD: View {
    @ObservedObject var game: Game
    let ink: Color
    var body: some View {
        HStack(spacing: 10) {
            Button {
                game.quit()
            } label: {
                Text("✕")
                    .font(.heavy(20))
                    .foregroundColor(ink)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(ink.opacity(0.14)))
            }
            HStack(spacing: 2) {
                ForEach(0..<4, id: \.self) { i in
                    Text("🧠")
                        .font(.system(size: 24))
                        .saturation(i < game.lives ? 1 : 0)
                        .opacity(i < game.lives ? 1 : 0.3)
                        .scaleEffect(i < game.lives ? 1 : 0.8)
                }
            }
            Spacer(minLength: 4)
            if game.hyperfocus {
                Text("ГИПЕРФОКУС ×2")
                    .font(.heavy(13))
                    .foregroundColor(.black)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Capsule().fill(Color.white))
                    .transition(.scale)
            }
            Text("\(game.score)")
                .font(.heavy(34))
                .foregroundColor(ink)
                .monospacedDigit()
                .frame(minWidth: 44, alignment: .trailing)
        }
        .animation(.spring(), value: game.hyperfocus)
    }
}

struct Fuse: View {
    @ObservedObject var clock: Clock
    let ink: Color
    let burning: Bool
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let x = max(0, w * clock.left)
            ZStack(alignment: .leading) {
                Capsule().fill(ink.opacity(0.18)).frame(height: 10)
                Capsule().fill(ink).frame(width: max(10, x), height: 10)
                if burning {
                    Text("🔥")
                        .font(.system(size: 24))
                        .offset(x: max(0, x - 14))
                }
            }
            .frame(height: geo.size.height)
        }
    }
}

struct IntroOverlay: View {
    let micro: Micro
    var body: some View {
        ZStack {
            micro.color.opacity(0.93).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(micro.title)
                    .font(.heavy(60))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.4)
                    .rotationEffect(.degrees(-4))
                Text(micro.hint)
                    .font(.bold(19))
                    .multilineTextAlignment(.center)
                    .opacity(0.8)
            }
            .foregroundColor(micro.dark ? .white : .black)
            .padding(.horizontal, 24)
        }
        .contentShape(Rectangle())
    }
}

struct ResultOverlay: View {
    let ok: Bool
    let hyper: Bool
    private static let good = ["ЕСТЬ!", "ИЗИ", "ГЕНИЙ", "ВАУ", "+ДОФАМИН", "ВОТ ЭТО ДА"]
    private static let bad = ["ОЙ", "НУ БЛИН", "ОТВЛЁКСЯ", "ЗАБЫЛ", "ПОТОМ"]
    @State private var word = ""

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            if ok { Burst() }
            Text(word)
                .font(.heavy(64))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .foregroundColor(.black)
                .padding(.horizontal, 26).padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(ok ? Color(hex: 0xFFE14D) : Color.white)
                )
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.black, lineWidth: 5))
                .rotationEffect(.degrees(ok ? -6 : 5))
                .padding(.horizontal, 20)
        }
        .contentShape(Rectangle())
        .onAppear { word = (ok ? Self.good : Self.bad).randomElement() ?? "" }
    }
}

struct Burst: View {
    @State private var go = false
    private let parts: [(String, Double, CGFloat)] = (0..<18).map { i in
        (["⭐️", "✨", "💥", "🎉", "💛"].randomElement()!, Double(i) / 18 * 2 * .pi + Double.random(in: -0.2...0.2), CGFloat.random(in: 120...230))
    }
    var body: some View {
        ZStack {
            ForEach(0..<parts.count, id: \.self) { i in
                let p = parts[i]
                Text(p.0)
                    .font(.system(size: 30))
                    .offset(x: go ? CGFloat(cos(p.1)) * p.2 : 0, y: go ? CGFloat(sin(p.1)) * p.2 : 0)
                    .opacity(go ? 0 : 1)
                    .scaleEffect(go ? 1.3 : 0.4)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.7)) { go = true }
        }
    }
}

struct SpeedOverlay: View {
    let speed: Double
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 10) {
                Text("⚡️").font(.system(size: 80))
                Text("БЫСТРЕЕ!")
                    .font(.heavy(64))
                    .minimumScaleFactor(0.5)
                    .foregroundColor(Color(hex: 0xFFD23F))
                Text(String(format: "×%.1f", speed))
                    .font(.heavy(28))
                    .foregroundColor(.white)
            }
        }
        .contentShape(Rectangle())
    }
}

struct HyperBorder: View {
    @State private var spin = false
    var body: some View {
        RoundedRectangle(cornerRadius: 44, style: .continuous)
            .strokeBorder(
                AngularGradient(colors: [.yellow, .pink, .purple, .cyan, .green, .yellow],
                                center: .center,
                                angle: .degrees(spin ? 360 : 0)),
                lineWidth: 9)
            .ignoresSafeArea()
            .onAppear {
                withAnimation(.linear(duration: 1.6).repeatForever(autoreverses: false)) { spin = true }
            }
    }
}

// MARK: - Game over

struct OverView: View {
    @ObservedObject var game: Game
    var body: some View {
        ZStack {
            Color(hex: 0x141414).ignoresSafeArea()
            VStack(spacing: 14) {
                Spacer()
                Text("ДОФАМИН\nКОНЧИЛСЯ")
                    .font(.heavy(44))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white)
                Text("\(game.score)")
                    .font(.heavy(130))
                    .foregroundColor(Color(hex: 0xFFD23F))
                    .monospacedDigit()
                Text(game.rank)
                    .font(.bold(22))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white)
                    .padding(.horizontal, 30)
                Text(game.newBest ? "🏆 новый рекорд!" : "рекорд: \(game.best)")
                    .font(.heavy(18))
                    .foregroundColor(.black)
                    .padding(.horizontal, 14).padding(.vertical, 7)
                    .background(Capsule().fill(game.newBest ? Color(hex: 0x3DDBB7) : Color.white))
                Spacer()
                Button {
                    Haptics.thud()
                    game.start()
                } label: {
                    Text("ЕЩЁ РАЗ")
                        .font(.heavy(34))
                        .foregroundColor(.black)
                        .frame(maxWidth: 320)
                        .padding(.vertical, 22)
                        .background(Capsule().fill(Color(hex: 0xFFD23F)))
                }
                .buttonStyle(PressStyle())
                .padding(.horizontal, 24)
                Button("в меню") { game.quit() }
                    .font(.bold(17))
                    .foregroundColor(.white.opacity(0.7))
                    .padding(.bottom, 24)
            }
        }
    }
}

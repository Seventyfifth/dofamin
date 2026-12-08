import SwiftUI

func tri(_ v: Double, _ length: Double) -> Double {
    let l = max(1, length)
    let m = abs(v).truncatingRemainder(dividingBy: 2 * l)
    return m < l ? m : 2 * l - m
}

struct MicroView: View {
    let micro: Micro
    let ctx: Ctx
    var body: some View {
        switch micro {
        case .keys: KeysGame(ctx: ctx)
        case .tabs: TabsGame(ctx: ctx)
        case .stove: StoveGame(ctx: ctx)
        case .tiktok: TiktokGame(ctx: ctx)
        case .alarm: AlarmGame(ctx: ctx)
        case .coffee: CoffeeGame(ctx: ctx)
        case .thought: ThoughtGame(ctx: ctx)
        case .pill: PillGame(ctx: ctx)
        case .phone: PhoneGame(ctx: ctx)
        case .mom: MomGame(ctx: ctx)
        case .focus: FocusGame(ctx: ctx)
        case .priority: PriorityGame(ctx: ctx)
        }
    }
}

// MARK: - 1. Keys

struct KeysGame: View {
    let ctx: Ctx
    struct Item: Identifiable {
        let id: Int
        let emoji: String
        let x: CGFloat
        let y: CGFloat
        let rot: Double
    }
    static let junk = ["🧦", "📦", "🍕", "📚", "🧃", "🎧", "🪴", "🧸", "🧾", "🪥", "🥡", "👟", "🧢", "📎", "🕶️", "🔌", "🍌", "🧤", "📮", "🪫"]

    @State private var items: [Item] = []
    @State private var gone: Set<Int> = []
    @State private var found = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(items) { it in
                    Text(it.emoji)
                        .font(.system(size: 50))
                        .rotationEffect(.degrees(found && it.id == 0 ? 0 : it.rot))
                        .scaleEffect(gone.contains(it.id) ? 0.1 : (found && it.id == 0 ? 1.8 : 1))
                        .opacity(gone.contains(it.id) ? 0 : 1)
                        .frame(width: 68, height: 68)
                        .contentShape(Rectangle())
                        .onTapGesture { tap(it) }
                        .position(x: it.x * geo.size.width, y: it.y * geo.size.height)
                }
            }
        }
        .padding(.horizontal, 10)
        .onAppear(perform: setup)
    }

    private func setup() {
        let cols = 4
        let rows = 6
        let count = min(9 + Int((ctx.speed - 1) * 9), cols * rows - 1)
        var cells = Array(0..<(cols * rows)).shuffled()
        var out: [Item] = []
        for i in 0...count {
            let c = cells.removeFirst()
            let col = c % cols
            let row = c / cols
            let x = (CGFloat(col) + 0.5 + CGFloat.random(in: -0.2...0.2)) / CGFloat(cols)
            let y = (CGFloat(row) + 0.5 + CGFloat.random(in: -0.2...0.2)) / CGFloat(rows)
            let emoji = i == 0 ? "🔑" : (KeysGame.junk.randomElement() ?? "🧦")
            out.append(Item(id: i, emoji: emoji, x: x, y: y, rot: Double.random(in: -35...35)))
        }
        items = Array(out.reversed())
    }

    private func tap(_ it: Item) {
        if it.id == 0 {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) { found = true }
            ctx.win()
        } else {
            _ = withAnimation(.easeOut(duration: 0.2)) { gone.insert(it.id) }
            Haptics.tap()
            Sound.tap()
        }
    }
}

// MARK: - 2. Tabs

struct TabsGame: View {
    let ctx: Ctx
    struct Tab: Identifiable {
        let id: Int
        let icon: String
        let title: String
    }
    static let pool: [(String, String)] = [
        ("🔍", "СДВГ у взрослых тест"),
        ("📺", "видео с котами (14)"),
        ("📖", "Википедия: Византия"),
        ("🛒", "органайзер для органайзеров"),
        ("🍝", "рецепт, который не приготовлю"),
        ("❓", "почему я такой"),
        ("📧", "Входящие (2 381)"),
        ("🎸", "укулеле за 7 дней"),
        ("🏠", "ремонт ванной своими руками"),
        ("🏃", "бегать с понедельника"),
        ("🧠", "дофамин: как работает"),
        ("✈️", "билеты в Японию (просто глянуть)")
    ]

    @State private var tabs: [Tab] = []

    var body: some View {
        VStack(spacing: 14) {
            Text("вкладок: \(tabs.count)")
                .font(.heavy(28))
                .monospacedDigit()
            ZStack {
                ForEach(tabs) { tab in
                    let idx = tabs.firstIndex(where: { $0.id == tab.id }) ?? 0
                    let depth = tabs.count - 1 - idx
                    TabCard(tab: tab)
                        .offset(y: CGFloat(-min(depth, 6)) * 18)
                        .scaleEffect(1 - CGFloat(min(depth, 6)) * 0.04)
                        .opacity(depth > 6 ? 0 : 1)
                        .zIndex(Double(idx))
                        .transition(.asymmetric(insertion: .identity,
                                                removal: .move(edge: .trailing).combined(with: .opacity)))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture { close() }
            Text("тапай по вкладкам")
                .font(.bold(17))
                .opacity(0.75)
                .padding(.bottom, 6)
        }
        .foregroundColor(.white)
        .onAppear {
            let n = min(4 + Int((ctx.speed - 1) * 4), TabsGame.pool.count)
            tabs = TabsGame.pool.shuffled().prefix(n).enumerated().map { Tab(id: $0.offset, icon: $0.element.0, title: $0.element.1) }
        }
    }

    private func close() {
        guard !tabs.isEmpty else { return }
        _ = withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) { tabs.removeLast() }
        Haptics.tap()
        Sound.tap()
        if tabs.isEmpty { ctx.win() }
    }
}

struct TabCard: View {
    let tab: TabsGame.Tab
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(tab.icon).font(.system(size: 18))
                Text(tab.title)
                    .font(.bold(15))
                    .lineLimit(1)
                    .foregroundColor(.black)
                Spacer(minLength: 4)
                Text("✕")
                    .font(.heavy(17))
                    .foregroundColor(.black.opacity(0.6))
            }
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background(Color(hex: 0xE6E9F0))
            VStack(alignment: .leading, spacing: 9) {
                RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.14)).frame(height: 14)
                RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.08)).frame(width: 190, height: 12)
                RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.08)).frame(width: 130, height: 12)
                RoundedRectangle(cornerRadius: 10).fill(Color(hex: 0xFFD23F).opacity(0.6)).frame(height: 60)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.black, lineWidth: 3))
        .frame(maxWidth: 330)
        .padding(.horizontal, 24)
    }
}

// MARK: - 3. Stove

struct StoveGame: View {
    let ctx: Ctx
    @State private var on: Set<Int> = []
    @State private var flicker = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 22), GridItem(.flexible(), spacing: 22)], spacing: 22) {
                ForEach(0..<4, id: \.self) { i in burner(i) }
            }
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color(hex: 0x2B2B2B)))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.black, lineWidth: 4))
            HStack(spacing: 28) {
                ForEach(0..<4, id: \.self) { i in
                    Circle()
                        .fill(on.contains(i) ? Color(hex: 0xFF3B1F) : Color(hex: 0xEEEEEE))
                        .frame(width: 30, height: 30)
                        .overlay(Circle().stroke(Color.black, lineWidth: 3))
                }
            }
            Text("тапай по огню")
                .font(.bold(17))
                .foregroundColor(.black.opacity(0.7))
            Spacer()
        }
        .padding(.horizontal, 26)
        .onAppear {
            let n = ctx.speed < 1.35 ? 1 : (ctx.speed < 1.9 ? 2 : 3)
            on = Set(Array(0..<4).shuffled().prefix(n))
            withAnimation(.easeInOut(duration: 0.16).repeatForever(autoreverses: true)) { flicker = true }
        }
    }

    private func burner(_ i: Int) -> some View {
        let isOn = on.contains(i)
        let ringColor = isOn ? Color(hex: 0xFF5A1F) : Color(hex: 0x555555)
        return ZStack {
            Circle().fill(Color(hex: 0x111111))
            Circle().stroke(ringColor, lineWidth: 6).padding(12)
            Circle().stroke(ringColor, lineWidth: 6).padding(32)
            if isOn {
                Text("🔥")
                    .font(.system(size: 62))
                    .scaleEffect(flicker ? 1.12 : 0.9)
                    .offset(y: flicker ? -5 : 2)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .contentShape(Circle())
        .onTapGesture {
            if on.contains(i) {
                on.remove(i)
                Haptics.medium()
                Sound.tap()
                if on.isEmpty { ctx.win() }
            } else {
                Haptics.tap()
            }
        }
    }
}

// MARK: - 4. Don't open (don't touch)

struct TiktokGame: View {
    let ctx: Ctx
    struct Note: Identifiable {
        let id: Int
        let icon: String
        let app: String
        let text: String
    }
    static let pool: [(String, String, String)] = [
        ("🎵", "TikTok", "тебе точно понравится это видео 👀"),
        ("📸", "Instagram", "кое-кто выложил сторис"),
        ("🛒", "Маркетплейс", "скидка 80% на то, что тебе не нужно"),
        ("▶️", "YouTube", "новое: 3 часа про Византию"),
        ("💬", "Чат «Друзья»", "142 новых сообщения"),
        ("🎮", "Steam", "распродажа! игра из вишлиста −90%"),
        ("🔥", "Reddit", "тред, который ты захочешь прочитать"),
        ("📦", "Доставка", "оцените курьера ⭐️⭐️⭐️⭐️⭐️")
    ]

    @State private var notes: [Note] = []

    var body: some View {
        VStack(spacing: 10) {
            Text("03:12")
                .font(.system(size: 78, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
            Text("среда · спать пора было 3 часа назад")
                .font(.bold(15))
                .foregroundColor(.white.opacity(0.55))
                .padding(.bottom, 8)
            ForEach(notes) { n in
                NoteCard(note: n)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { _ in
            if ctx.active { ctx.lose() }
        })
        .onAppear {
            let list = TiktokGame.pool.shuffled()
            let gap = 0.55 / sqrt(ctx.speed)
            for i in 0..<6 {
                let p = list[i]
                after(0.9 + gap * Double(i)) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) {
                        notes.insert(Note(id: i, icon: p.0, app: p.1, text: p.2), at: 0)
                        if notes.count > 4 { notes.removeLast() }
                    }
                    Haptics.medium()
                }
            }
        }
    }
}

struct NoteCard: View {
    let note: TiktokGame.Note
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(note.icon)
                .font(.system(size: 24))
                .frame(width: 42, height: 42)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.black.opacity(0.08)))
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(note.app).font(.bold(15))
                    Spacer()
                    Text("сейчас").font(.system(size: 13)).opacity(0.5)
                }
                Text(note.text)
                    .font(.system(size: 15))
                    .lineLimit(2)
            }
        }
        .foregroundColor(.black)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white.opacity(0.93)))
    }
}

// MARK: - 5. Alarm

struct AlarmGame: View {
    let ctx: Ctx
    @State private var need = 8
    @State private var count = 0
    @State private var ring = false

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            ZStack {
                Circle().stroke(Color.black.opacity(0.15), lineWidth: 16)
                Circle()
                    .trim(from: 0, to: CGFloat(count) / CGFloat(max(need, 1)))
                    .stroke(Color.black, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(count >= need ? "😳" : "⏰")
                    .font(.system(size: 120))
                    .rotationEffect(.degrees(count >= need ? 0 : (ring ? 14 : -14)))
            }
            .frame(width: 250, height: 250)
            Text("\(max(0, need - count))")
                .font(.heavy(60))
                .monospacedDigit()
            Text("тапай куда угодно, быстро")
                .font(.bold(17))
                .opacity(0.7)
            Spacer()
        }
        .foregroundColor(.black)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { tap() }
        .onAppear {
            need = 8 + Int((ctx.speed - 1) * 3)
            withAnimation(.easeInOut(duration: 0.07).repeatForever(autoreverses: true)) { ring = true }
        }
    }

    private func tap() {
        guard count < need else { return }
        withAnimation(.spring(response: 0.2)) { count += 1 }
        Haptics.medium()
        Sound.tap()
        if count >= need { ctx.win() }
    }
}

// MARK: - 6. Coffee (hold)

struct CoffeeGame: View {
    let ctx: Ctx
    @State private var level: CGFloat = 1
    @State private var holding = false
    @State private var done = false
    @State private var frames = 0
    private let tick = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Text(holding ? "глык… глык…" : "❄️ он холодный")
                .font(.heavy(28))
            Mug(level: level)
                .frame(width: 210, height: 210)
                .rotationEffect(.degrees(holding ? -16 : 0))
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: holding)
            Text("\(Int((level * 100).rounded()))%")
                .font(.heavy(44))
                .monospacedDigit()
            Text("зажми и не отпускай")
                .font(.bold(17))
                .opacity(0.7)
            Spacer()
        }
        .foregroundColor(.black)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in
                if !holding {
                    holding = true
                    Haptics.tap()
                }
            }
            .onEnded { _ in holding = false })
        .onReceive(tick) { _ in
            guard holding, ctx.active, !done else { return }
            frames += 1
            level = max(0, level - CGFloat(0.62 * pow(ctx.speed, 0.85) / 60.0))
            if frames % 8 == 0 { Haptics.tap() }
            if level <= 0 {
                done = true
                ctx.win()
            }
        }
    }
}

struct Mug: View {
    let level: CGFloat
    var body: some View {
        GeometryReader { g in
            let w = g.size.width * 0.74
            let h = g.size.height
            ZStack {
                Circle()
                    .stroke(Color.black, lineWidth: 14)
                    .frame(width: h * 0.42, height: h * 0.42)
                    .position(x: w + 4, y: h * 0.45)
                ZStack(alignment: .bottom) {
                    Color.white
                    Color(hex: 0x5A3416).frame(height: max(0, (h - 18) * level))
                }
                .frame(width: w, height: h)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.black, lineWidth: 7))
                .position(x: w / 2, y: h / 2)
            }
        }
    }
}

// MARK: - 7. Catch the thought

struct ThoughtGame: View {
    let ctx: Ctx
    static let thoughts = ["купить молоко", "записаться к врачу", "где паспорт?", "идея на миллион", "что я хотел сказать", "оплатить интернет", "позвонить бабушке"]
    @State private var text = "купить молоко"
    @State private var t0 = Date()
    @State private var ox = Double.random(in: 0...1000)
    @State private var oy = Double.random(in: 0...1000)

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation) { tl in
                let t = tl.date.timeIntervalSince(t0)
                let v = 240 * ctx.speed
                let bw: Double = 220
                let bh: Double = 64
                let x = tri(ox + t * v, Double(geo.size.width) - bw) + bw / 2
                let y = tri(oy + t * v * 0.83, Double(geo.size.height) - bh) + bh / 2
                Text("💭 " + text)
                    .font(.bold(19))
                    .foregroundColor(.black)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(width: bw, height: bh)
                    .background(Capsule().fill(Color.white))
                    .overlay(Capsule().stroke(Color.black, lineWidth: 4))
                    .contentShape(Capsule())
                    .onTapGesture { ctx.win() }
                    .position(x: x, y: y)
            }
        }
        .onAppear {
            text = ThoughtGame.thoughts.randomElement() ?? text
            t0 = Date()
        }
    }
}

// MARK: - 8. Pill (drag to mouth)

struct PillGame: View {
    let ctx: Ctx
    @State private var drag: CGSize = .zero
    @State private var mouthX: CGFloat = 0.5
    @State private var done = false

    var body: some View {
        GeometryReader { geo in
            let mouth = CGPoint(x: geo.size.width * mouthX, y: geo.size.height * 0.24)
            let start = CGPoint(x: geo.size.width * 0.5, y: geo.size.height * 0.8)
            ZStack {
                Text(done ? "😌" : "😮")
                    .font(.system(size: 130))
                    .position(mouth)
                Text("тащи ↑")
                    .font(.bold(17))
                    .foregroundColor(.black.opacity(0.6))
                    .position(x: start.x, y: start.y + 80)
                    .opacity(done ? 0 : 1)
                Text("💊")
                    .font(.system(size: 80))
                    .frame(width: 130, height: 130)
                    .contentShape(Rectangle())
                    .scaleEffect(done ? 0.2 : 1)
                    .opacity(done ? 0 : 1)
                    .gesture(DragGesture(coordinateSpace: .global)
                        .onChanged { v in
                            if !done { drag = v.translation }
                        }
                        .onEnded { v in
                            guard !done else { return }
                            let px = start.x + v.translation.width
                            let py = start.y + v.translation.height
                            if hypot(px - mouth.x, py - mouth.y) < 95 {
                                withAnimation(.easeIn(duration: 0.15)) {
                                    drag = CGSize(width: mouth.x - start.x, height: mouth.y - start.y)
                                    done = true
                                }
                                ctx.win()
                            } else {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { drag = .zero }
                                Haptics.tap()
                            }
                        })
                    .position(x: start.x + drag.width, y: start.y + drag.height)
            }
        }
        .onAppear { mouthX = CGFloat.random(in: 0.28...0.72) }
    }
}

// MARK: - 9. Put the phone down (swipe away)

struct PhoneGame: View {
    let ctx: Ctx
    @State private var drag: CGSize = .zero
    @State private var gone = false

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            PhoneArt()
                .frame(width: 170, height: 330)
                .rotationEffect(.degrees(Double(drag.width / 10)))
                .offset(drag)
                .gesture(DragGesture(coordinateSpace: .global)
                    .onChanged { v in
                        if !gone { drag = v.translation }
                    }
                    .onEnded { v in
                        guard !gone else { return }
                        let d = hypot(v.translation.width, v.translation.height)
                        let pw = v.predictedEndTranslation.width
                        let ph = v.predictedEndTranslation.height
                        let pd = hypot(pw, ph)
                        if d > 120 || pd > 320 {
                            gone = true
                            let len = max(pd, 1)
                            withAnimation(.easeIn(duration: 0.28)) {
                                drag = CGSize(width: pw / len * 1400, height: ph / len * 1400)
                            }
                            ctx.win()
                        } else {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { drag = .zero }
                        }
                    })
            Text("смахни в любую сторону")
                .font(.bold(17))
                .foregroundColor(.black.opacity(0.7))
                .opacity(gone ? 0 : 1)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct PhoneArt: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 34, style: .continuous).fill(Color.black)
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0xFF3B5C), Color(hex: 0x7A3BFF)], startPoint: .top, endPoint: .bottom))
                .padding(9)
            VStack(spacing: 10) {
                Capsule().fill(Color.black).frame(width: 60, height: 18).padding(.top, 14)
                Spacer()
                Text("▶︎").font(.heavy(54)).foregroundColor(.white)
                Text("ещё одно\nвидео…").font(.heavy(20)).foregroundColor(.white).multilineTextAlignment(.center)
                Spacer()
                HStack {
                    Text("❤️ 1,2M").font(.bold(14))
                    Spacer()
                    Text("💬 8K").font(.bold(14))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
    }
}

// MARK: - 10. Reply to mom (the send button runs away)

struct MomGame: View {
    let ctx: Ctx
    @State private var dodges = 1
    @State private var btn: CGPoint? = nil
    @State private var sent = false

    var body: some View {
        GeometryReader { geo in
            let home = CGPoint(x: geo.size.width - 50, y: geo.size.height - 44)
            ZStack(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Мама 💐")
                        .font(.heavy(26))
                    bubble("Ты поела? 🥺", mine: false)
                    bubble("Позвони, как будет минутка ❤️", mine: false)
                    Text("3 недели назад")
                        .font(.bold(13))
                        .opacity(0.55)
                    if sent {
                        HStack {
                            Spacer()
                            bubble("да, всё ок! люблю ❤️", mine: true)
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    Spacer()
                    HStack {
                        Text(sent ? "" : "да, всё ок! люблю ❤️")
                            .font(.system(size: 17))
                            .foregroundColor(.black)
                            .padding(.horizontal, 16)
                            .frame(height: 50)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Capsule().fill(Color.white))
                            .overlay(Capsule().stroke(Color.black, lineWidth: 3))
                        Spacer(minLength: 70)
                    }
                }
                .foregroundColor(.black)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                Text(dodges < 1 && btn != nil ? "😬" : "↑")
                    .font(.heavy(30))
                    .foregroundColor(.white)
                    .frame(width: 62, height: 62)
                    .background(Circle().fill(Color(hex: 0x2F6BFF)))
                    .overlay(Circle().stroke(Color.black, lineWidth: 3))
                    .contentShape(Circle())
                    .onTapGesture {
                        guard !sent else { return }
                        if dodges > 0 {
                            dodges -= 1
                            let w = geo.size.width
                            let h = geo.size.height
                            withAnimation(.spring(response: 0.22, dampingFraction: 0.6)) {
                                btn = CGPoint(x: CGFloat.random(in: 50...max(51, w - 50)),
                                              y: CGFloat.random(in: 140...max(141, h - 120)))
                            }
                            Haptics.tap()
                        } else {
                            withAnimation(.spring()) { sent = true }
                            ctx.win()
                        }
                    }
                    .position(btn ?? home)
            }
        }
        .onAppear { dodges = ctx.speed < 1.5 ? 1 : 2 }
    }

    private func bubble(_ s: String, mine: Bool) -> some View {
        Text(s)
            .font(.system(size: 18, weight: .medium, design: .rounded))
            .foregroundColor(mine ? .white : .black)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(mine ? Color(hex: 0x2F6BFF) : Color.white))
    }
}

// MARK: - 11. Focus (hold while things fly by)

struct FocusGame: View {
    let ctx: Ctx
    struct Flyer {
        let emoji: String
        let y: Double
        let speed: Double
        let phase: Double
    }
    static let stuff = ["🦋", "🐿️", "📣", "🍩", "✨", "🛸", "🐶", "💸", "🎈", "🐝"]

    @State private var holding = false
    @State private var pulse = false
    @State private var t0 = Date()
    @State private var flyers: [Flyer] = []

    var body: some View {
        GeometryReader { geo in
            let W = Double(geo.size.width)
            let H = Double(geo.size.height)
            ZStack {
                TimelineView(.animation) { tl in
                    let t = tl.date.timeIntervalSince(t0)
                    ZStack {
                        ForEach(0..<flyers.count, id: \.self) { i in
                            let f = flyers[i]
                            let span = W + 120
                            let raw = (f.phase + t * f.speed).truncatingRemainder(dividingBy: span) - 60
                            let x = i % 2 == 0 ? raw : W - raw
                            Text(f.emoji)
                                .font(.system(size: 46))
                                .position(x: x, y: f.y * H + sin(t * 3 + f.phase) * 22)
                        }
                    }
                }
                .allowsHitTesting(false)

                ZStack {
                    Circle()
                        .fill(Color.black.opacity(0.08))
                        .frame(width: 230, height: 230)
                        .scaleEffect(pulse ? 1.12 : 0.9)
                    Circle()
                        .fill(holding ? Color(hex: 0x3DDBB7) : Color.black)
                        .frame(width: 160, height: 160)
                        .overlay(Circle().stroke(Color.black, lineWidth: 5))
                    Text(holding ? "ДЕРЖИ" : "ЖМИ\nИ ДЕРЖИ")
                        .font(.heavy(24))
                        .multilineTextAlignment(.center)
                        .foregroundColor(holding ? .black : .white)
                }
                .contentShape(Circle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !holding {
                            holding = true
                            ctx.setPass(true)
                            Haptics.medium()
                        }
                    }
                    .onEnded { _ in
                        holding = false
                        ctx.setPass(false)
                        if ctx.active { ctx.lose() }
                    })
                .position(x: W / 2, y: H / 2)
            }
        }
        .onAppear {
            let n = 4 + Int((ctx.speed - 1) * 4)
            flyers = (0..<n).map { i in
                let band = Double(i % 2 == 0 ? 0.18 : 0.82)
                return Flyer(emoji: FocusGame.stuff.randomElement() ?? "🦋",
                             y: band + Double.random(in: -0.1...0.1),
                             speed: Double.random(in: 140...260) * ctx.speed,
                             phase: Double.random(in: 0...600))
            }
            t0 = Date()
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

// MARK: - 12. What matters more

struct PriorityGame: View {
    let ctx: Ctx
    static let pairs: [(String, String)] = [
        ("Оплатить квартиру", "Узнать, сколько спят коалы"),
        ("Сдать проект завтра", "Переставить мебель в 3 ночи"),
        ("Выпить таблетки", "Купить пятый ежедневник"),
        ("Поесть", "Досмотреть чужой ремонт на YouTube"),
        ("Ответить начальнику", "Выучить японский за вечер"),
        ("Поспать", "Ещё одну серию"),
        ("Записаться к врачу", "Перекраситься в синий"),
        ("Вынести мусор", "Почитать про чёрные дыры"),
        ("Продлить паспорт", "Начать подкаст"),
        ("Позвонить в банк", "Разобрать все провода в ящике")
    ]

    @State private var top = ""
    @State private var bottom = ""
    @State private var correctTop = true
    @State private var picked: Int? = nil

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            card(top, 0)
            Text("или")
                .font(.heavy(24))
                .foregroundColor(.white.opacity(0.7))
            card(bottom, 1)
            Spacer()
        }
        .padding(.horizontal, 22)
        .onAppear {
            let p = PriorityGame.pairs.randomElement() ?? PriorityGame.pairs[0]
            correctTop = Bool.random()
            top = correctTop ? p.0 : p.1
            bottom = correctTop ? p.1 : p.0
        }
    }

    private func card(_ text: String, _ i: Int) -> some View {
        let isCorrect = (i == 0) == correctTop
        let fill: Color = picked == i ? (isCorrect ? Color(hex: 0x3DDBB7) : Color(hex: 0xFF3B5C)) : Color.white
        return Text(text)
            .font(.heavy(26))
            .multilineTextAlignment(.center)
            .foregroundColor(.black)
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 140)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Color.black, lineWidth: 4))
            .scaleEffect(picked == i ? 1.05 : 1)
            .contentShape(Rectangle())
            .onTapGesture {
                guard picked == nil else { return }
                withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { picked = i }
                if isCorrect { ctx.win() } else { ctx.lose() }
            }
    }
}

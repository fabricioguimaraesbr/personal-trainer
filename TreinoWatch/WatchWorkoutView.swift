import SwiftUI
import Combine
import WatchKit

struct WatchWorkoutView: View {
    @Environment(WatchStore.self) private var store
    @Environment(WorkoutManager.self) private var workout
    @Environment(ActiveWorkout.self) private var active
    let engine: WorkoutEngine
    let onSummary: (WorkoutSession) -> Void

    @State private var page = 1
    @State private var now = Date()
    @State private var lastBeep = -1
    @State private var lastWorkBeep = -1
    private let tick = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()

    var body: some View {
        let e = engine
        TabView(selection: $page) {
            ControlsPage(engine: e, now: now, onFinish: finish).tag(0)
            ZStack {
                if e.allDone { AllDonePage(engine: e) { finish(save: true) } }
                else { SetPage(engine: e) }
                if e.restEnd != nil { RestPage(engine: e, now: now).transition(.opacity) }
                if e.workStart != nil { WorkPage(engine: e, now: now).transition(.opacity) }
            }
            .tag(1)
            ListPage(engine: e) { page = 1 }.tag(2)
        }
        .tabViewStyle(.page)
        .background(CrystalBackground())
        .animation(.easeInOut(duration: 0.25), value: e.restEnd == nil)
        .animation(.easeInOut(duration: 0.25), value: e.workStart == nil)
        .onReceive(tick) { t in
            now = t
            // Série por tempo: avisa nos 3 últimos segundos e, na meta, registra e começa o descanso.
            if let s = e.workStart {
                let left = e.workTarget - e.workElapsed(at: t)
                if left <= 3 && left > 0 && left != lastWorkBeep { lastWorkBeep = left; Haptics.countdown() }
                if left <= 0 {
                    lastWorkBeep = -1
                    e.stopWork(at: s.addingTimeInterval(TimeInterval(e.workTarget)))
                    Haptics.restOver()
                    page = 1
                }
                return
            }
            guard e.restEnd != nil else { lastBeep = -1; return }
            let left = e.restRemaining(at: t)
            // Últimos 3 segundos: toque forte a cada segundo.
            if left <= 3 && left > 0 && left != lastBeep {
                lastBeep = left
                Haptics.countdown()
            }
            if left == 0 {
                e.skipRest()
                Haptics.restOver()
                page = 1
            }
        }
    }

    private func finish(save: Bool) {
        let e = engine
        let keep = save && e.totalSetsDone > 0
        active.finish(saved: keep)
        Task {
            let (hr, kcal) = await workout.end(save: keep)
            await MainActor.run {
                guard keep else { return }
                let s = e.session(source: "Apple Watch", avgHeartRate: hr, calories: kcal)
                store.record(s)
                WKInterfaceDevice.current().play(.success)
                onSummary(s)
            }
        }
    }
}

/// Vibrações fortes do fim do descanso (as mais intensas do watchOS, repetidas).
enum Haptics {
    static func countdown() {
        let d = WKInterfaceDevice.current()
        d.play(.notification)
    }
    static func restOver() {
        let d = WKInterfaceDevice.current()
        d.play(.notification)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { d.play(.failure) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) { d.play(.notification) }
    }
}

// MARK: - Série atual

private enum CrownField { case weight, reps }

struct SetPage: View {
    @Environment(WorkoutManager.self) private var workout
    let engine: WorkoutEngine
    @FocusState private var focus: CrownField?
    @State private var editRest = false

    var body: some View {
        let timed = engine.isTimed
        let weight = Binding(get: { engine.weight }, set: { engine.weight = max(0, $0.rounded()) })
        let reps = Binding(get: { Double(engine.reps) }, set: { engine.reps = max(timed ? 5 : 0, Int($0.rounded())) })
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Série \(engine.setNumber)/\(engine.current.sets)").font(.caption2.weight(.semibold)).foregroundStyle(Theme.lilac)
                // Toque para mudar o descanso deste exercício.
                Button { editRest = true } label: {
                    Label(Fmt.clock(engine.current.restSeconds), systemImage: "timer")
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Capsule().fill(.white.opacity(0.15)))
                }
                .buttonStyle(.plain)
                Spacer()
                if workout.heartRate > 0 { HeartBadge(bpm: workout.heartRate, size: 20) }
            }
            Text(engine.name).font(.system(.footnote, weight: .bold)).lineLimit(2).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 6) {
                field(title: "kg", value: Fmt.kg(engine.weight), field: .weight)
                    .focusable(true)
                    .focused($focus, equals: .weight)
                    .digitalCrownRotation(weight, from: 0, through: 500, by: 1, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
                    .onTapGesture { focus = .weight }
                field(title: timed ? "seg" : "reps", value: "\(engine.reps)", field: .reps)
                    .focusable(true)
                    .focused($focus, equals: .reps)
                    .digitalCrownRotation(reps, from: 0, through: timed ? 600 : 100, by: timed ? 5 : 1, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
                    .onTapGesture { focus = .reps }
            }

            if let l = engine.lastForThisSet {
                Text(engine.isProgression && !timed ? "↑ subir carga · antes \(Fmt.kg(l.weight))×\(l.reps)" : "antes: " + Fmt.set(l, timed: timed))
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(engine.isProgression ? Theme.up : Theme.soft)
            } else {
                Text("meta \(engine.current.target(timed: timed))").font(.system(size: 11)).foregroundStyle(.secondary)
            }

            Button {
                if timed {
                    engine.startWork()
                    WKInterfaceDevice.current().play(.start)
                } else {
                    engine.completeSet()
                    WKInterfaceDevice.current().play(.success)
                }
                focus = .weight
            } label: {
                if timed { Label("Iniciar", systemImage: "play.fill") } else { Label("Feito", systemImage: "checkmark") }
            }
            .buttonStyle(CrystalButtonStyle(height: 40))
        }
        .padding(.horizontal, 4)
        .onAppear { focus = .weight }
        .sheet(isPresented: $editRest) { RestEditSheet(engine: engine) }
    }

    private func field(title: String, value: String, field: CrownField) -> some View {
        VStack(spacing: 0) {
            Text(value).font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit())
                .minimumScaleFactor(0.6).lineLimit(1)
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .crystal(14)
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(focus == field ? Theme.lilac : .clear, lineWidth: 2))
    }
}

// MARK: - Descanso

struct RestPage: View {
    let engine: WorkoutEngine
    let now: Date
    var body: some View {
        let left = engine.restRemaining(at: now)
        let frac = engine.restTotal > 0 ? Double(left) / Double(engine.restTotal) : 0
        VStack(spacing: 6) {
            // O número é dimensionado pelo tamanho do anel, então sempre cabe dentro dele.
            GeometryReader { g in
                let d = min(g.size.width, g.size.height)
                let line = max(6, d * 0.07)
                ZStack {
                    Circle().stroke(Theme.lilac.opacity(0.25), lineWidth: line)
                    Circle().trim(from: 0, to: frac).stroke(Theme.accentGradient, style: StrokeStyle(lineWidth: line, lineCap: .round))
                        .shadow(color: Theme.violet.opacity(0.8), radius: 6)
                        .rotationEffect(.degrees(-90)).animation(.linear(duration: 0.5), value: frac)
                    VStack(spacing: 0) {
                        Text(Fmt.clock(left))
                            .font(.system(size: d * 0.27, weight: .bold, design: .rounded).monospacedDigit())
                            .lineLimit(1).minimumScaleFactor(0.5)
                        Text("descanso").font(.system(size: max(10, d * 0.1))).foregroundStyle(.secondary)
                    }
                    .frame(width: d * 0.68)
                }
                .frame(width: d, height: d)
                .position(x: g.size.width / 2, y: g.size.height / 2)
            }
            .padding(.top, 4)
            Text("A seguir: \(engine.name)").font(.system(size: 11)).lineLimit(1).foregroundStyle(.secondary)
            HStack {
                Button("−15") { engine.addRest(-15) }
                Button("+15") { engine.addRest(15) }
                Button("Pular") { engine.skipRest() }.tint(Theme.violet)
            }
            .font(.footnote.weight(.semibold))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CrystalBackground())
    }
}

// MARK: - Série por tempo

/// Contagem da série por tempo (prancha…): anel verde até a meta; ao final o descanso começa sozinho.
struct WorkPage: View {
    let engine: WorkoutEngine
    let now: Date
    var body: some View {
        let done = engine.workElapsed(at: now), target = engine.workTarget
        let frac = min(1, Double(done) / Double(max(1, target)))
        VStack(spacing: 6) {
            GeometryReader { g in
                let d = min(g.size.width, g.size.height)
                let line = max(6, d * 0.07)
                ZStack {
                    Circle().stroke(Theme.done.opacity(0.25), lineWidth: line)
                    Circle().trim(from: 0, to: frac).stroke(Theme.done, style: StrokeStyle(lineWidth: line, lineCap: .round))
                        .shadow(color: Theme.done.opacity(0.8), radius: 6)
                        .rotationEffect(.degrees(-90)).animation(.linear(duration: 0.25), value: frac)
                    VStack(spacing: 0) {
                        Text(Fmt.clock(done))
                            .font(.system(size: d * 0.27, weight: .bold, design: .rounded).monospacedDigit())
                            .lineLimit(1).minimumScaleFactor(0.5)
                        Text("meta \(Fmt.clock(target))").font(.system(size: max(10, d * 0.1))).foregroundStyle(.secondary)
                    }
                    .frame(width: d * 0.68)
                }
                .frame(width: d, height: d)
                .position(x: g.size.width / 2, y: g.size.height / 2)
            }
            .padding(.top, 4)
            Text(engine.name).font(.system(size: 11)).lineLimit(1).foregroundStyle(.secondary)
            HStack {
                Button("Cancelar") { engine.cancelWork() }
                Button("Parar") { engine.stopWork(); WKInterfaceDevice.current().play(.stop) }.tint(Theme.done)
            }
            .font(.footnote.weight(.semibold))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CrystalBackground())
    }
}

/// Muda o descanso do exercício atual (vale para as próximas séries e vai para o iPhone).
struct RestEditSheet: View {
    let engine: WorkoutEngine
    @State private var value: Double
    @Environment(\.dismiss) private var dismiss

    init(engine: WorkoutEngine) {
        self.engine = engine
        _value = State(initialValue: Double(engine.current.restSeconds))
    }

    var body: some View {
        VStack(spacing: 8) {
            Text("Descanso").font(.caption2.weight(.semibold)).foregroundStyle(Theme.lilac)
            Text(Fmt.clock(Int(value)))
                .font(.system(size: 40, weight: .bold, design: .rounded).monospacedDigit())
                .focusable(true)
                .digitalCrownRotation($value, from: 15, through: 600, by: 15, sensitivity: .low,
                                      isContinuous: false, isHapticFeedbackEnabled: true)
            HStack {
                Button("−15") { value = max(15, value - 15) }
                Button("+15") { value = min(600, value + 15) }
            }
            .font(.footnote.weight(.semibold))
            Button("OK") { dismiss() }.tint(Theme.violet)
        }
        .onChange(of: value) { _, v in engine.setRest(Int(v.rounded())) }
    }
}

// MARK: - Controles (esquerda)

struct ControlsPage: View {
    @Environment(WorkoutManager.self) private var workout
    let engine: WorkoutEngine
    let now: Date
    let onFinish: (Bool) -> Void
    @State private var confirmDiscard = false

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Text(Fmt.clock(Int(now.timeIntervalSince(engine.start))))
                    .font(.system(size: 28, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(Theme.lilac)
                HStack(alignment: .center) {
                    HeartBadge(bpm: workout.heartRate, size: 30)
                    Spacer()
                    Label("\(Int(workout.calories))", systemImage: "flame.fill").foregroundStyle(Theme.lilac)
                        .font(.caption.monospacedDigit())
                }
                Text("\(engine.totalSetsDone) de \(engine.totalSetsPlanned) séries").font(.caption2).foregroundStyle(.secondary)
                Button { onFinish(true) } label: { Label("Encerrar e salvar", systemImage: "checkmark.circle.fill") }.tint(Theme.violet)
                Button { engine.undoLastSet() } label: { Label("Desfazer série", systemImage: "arrow.uturn.backward") }
                    .disabled(engine.totalSetsDone == 0)
                Button(role: .destructive) { confirmDiscard = true } label: { Label("Descartar", systemImage: "xmark") }
            }
        }
        .confirmationDialog("Descartar este treino?", isPresented: $confirmDiscard) {
            Button("Descartar", role: .destructive) { onFinish(false) }
        }
    }
}

// MARK: - Lista de exercícios (direita)

struct ListPage: View {
    let engine: WorkoutEngine
    let onPick: () -> Void
    var body: some View {
        List {
            ForEach(Array(engine.routine.items.enumerated()), id: \.element.id) { i, item in
                let done = engine.logs[i].sets.count >= item.sets
                Button {
                    engine.go(to: i); onPick()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(engine.exercises[item.exerciseID]?.name ?? item.exerciseID).font(.footnote).lineLimit(2)
                            Text("\(engine.logs[i].sets.count)/\(item.sets) séries")
                                .font(.caption2.weight(done ? .bold : .regular))
                                .foregroundStyle(done ? Theme.done : Theme.soft)
                        }
                        Spacer()
                        if done {
                            Image(systemName: "checkmark.circle.fill").font(.title3).foregroundStyle(Theme.done)
                                .shadow(color: Theme.done.opacity(0.9), radius: 5)
                        } else if i == engine.index {
                            Image(systemName: "play.fill").font(.caption2).foregroundStyle(Theme.lilac)
                        }
                    }
                }
                .listRowBackground(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(done ? Theme.done.opacity(0.18) : Color.white.opacity(0.10))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(done ? Theme.done.opacity(0.95) : .clear, lineWidth: 1.5))
                        .shadow(color: done ? Theme.done.opacity(0.7) : .clear, radius: 7)
                )
            }
        }
    }
}

/// Batimentos em destaque: número grande, coração pulsando no ritmo.
struct HeartBadge: View {
    let bpm: Double
    let size: CGFloat
    @State private var beat = false
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Image(systemName: "heart.fill")
                .font(.system(size: size * 0.7, weight: .bold))
                .scaleEffect(beat ? 1.15 : 0.9)
                .shadow(color: Theme.heart.opacity(0.8), radius: 4)
            Text(bpm > 0 ? "\(Int(bpm))" : "--")
                .font(.system(size: size, weight: .bold, design: .rounded).monospacedDigit())
        }
        .foregroundStyle(Theme.heart)
        .onAppear { beat = true }
        .animation(bpm > 0 ? .easeInOut(duration: 30 / max(bpm, 40)).repeatForever(autoreverses: true) : .default, value: beat)
    }
}

// MARK: - Fim

struct AllDonePage: View {
    let engine: WorkoutEngine
    let onSave: () -> Void
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "trophy.fill").font(.title).foregroundStyle(.yellow)
            Text("Tudo feito!").font(.headline)
            Text("\(engine.totalSetsDone) séries").font(.caption).foregroundStyle(.secondary)
            Button("Salvar treino", action: onSave).buttonStyle(CrystalButtonStyle(height: 40))
            Button("Série extra") { engine.addSetToCurrent() }.font(.footnote)
        }
    }
}

struct SummaryView: View {
    let session: WorkoutSession
    let onClose: () -> Void
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Label("Treino salvo", systemImage: "checkmark.seal.fill").font(.headline).foregroundStyle(Theme.up)
                Text(session.routineName).font(.footnote).foregroundStyle(.secondary)
                row("Duração", Fmt.duration(session.duration))
                row("Séries", "\(session.totalSets)")
                row("Volume", "\(Int(session.volume)) kg")
                if let hr = session.avgHeartRate { row("FC média", "\(Int(hr)) bpm") }
                if let c = session.calories { row("Calorias", "\(Int(c)) kcal") }
                Text("Vai para o iPhone assim que ele estiver por perto.").font(.caption2).foregroundStyle(.secondary)
                Button("OK", action: onClose).tint(Theme.violet).padding(.top, 4)
            }
        }
    }
    private func row(_ l: String, _ v: String) -> some View {
        HStack { Text(l).foregroundStyle(.secondary); Spacer(); Text(v).monospacedDigit() }.font(.footnote)
    }
}

import SwiftUI
import Combine
import WatchKit

struct WatchWorkoutView: View {
    @Environment(WatchStore.self) private var store
    @Environment(WorkoutManager.self) private var workout
    @Environment(\.dismiss) private var dismiss
    let routine: Routine

    @State private var engine: WorkoutEngine?
    @State private var page = 1
    @State private var now = Date()
    @State private var lastBeep = -1
    @State private var summary: WorkoutSession?
    private let tick = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if let s = summary {
                SummaryView(session: s) { dismiss() }
            } else if let e = engine {
                TabView(selection: $page) {
                    ControlsPage(engine: e, now: now, onFinish: finish).tag(0)
                    ZStack {
                        if e.allDone { AllDonePage(engine: e) { finish(save: true) } }
                        else { SetPage(engine: e) }
                        if e.restEnd != nil { RestPage(engine: e, now: now).transition(.opacity) }
                    }
                    .tag(1)
                    ListPage(engine: e) { page = 1 }.tag(2)
                }
                .tabViewStyle(.page)
                .background(CrystalBackground())
                .animation(.easeInOut(duration: 0.25), value: e.restEnd == nil)
            } else {
                ProgressView()
            }
        }
        .onAppear {
            guard engine == nil else { return }
            engine = WorkoutEngine(routine: routine, exercises: store.exercises, lastSets: store.lastSets)
            Task { await workout.start() }
        }
        .onReceive(tick) { t in
            now = t
            guard let e = engine, e.restEnd != nil else { lastBeep = -1; return }
            let left = e.restRemaining(at: t)
            if left <= 3 && left > 0 && left != lastBeep { WKInterfaceDevice.current().play(.click); lastBeep = left }
            if left == 0 {
                e.skipRest()
                WKInterfaceDevice.current().play(.stop)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { WKInterfaceDevice.current().play(.notification) }
                page = 1
            }
        }
    }

    private func finish(save: Bool) {
        guard let e = engine else { dismiss(); return }
        Task {
            let (hr, kcal) = await workout.end(save: save && e.totalSetsDone > 0)
            await MainActor.run {
                if save && e.totalSetsDone > 0 {
                    let s = e.session(source: "Apple Watch", avgHeartRate: hr, calories: kcal)
                    store.record(s)
                    WKInterfaceDevice.current().play(.success)
                    summary = s
                } else {
                    dismiss()
                }
            }
        }
    }
}

// MARK: - Série atual

private enum CrownField { case weight, reps }

struct SetPage: View {
    @Environment(WorkoutManager.self) private var workout
    let engine: WorkoutEngine
    @FocusState private var focus: CrownField?

    var body: some View {
        let weight = Binding(get: { engine.weight }, set: { engine.weight = max(0, $0.rounded()) })
        let reps = Binding(get: { Double(engine.reps) }, set: { engine.reps = max(0, Int($0.rounded())) })
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Série \(engine.setNumber)/\(engine.current.sets)").font(.caption2.weight(.semibold)).foregroundStyle(Theme.lilac)
                Spacer()
                if workout.heartRate > 0 {
                    Label("\(Int(workout.heartRate))", systemImage: "heart.fill").font(.caption2.monospacedDigit()).foregroundStyle(Theme.heart)
                }
            }
            Text(engine.name).font(.system(.footnote, weight: .bold)).lineLimit(2).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 6) {
                field(title: "kg", value: Fmt.kg(engine.weight), field: .weight)
                    .focusable(true)
                    .focused($focus, equals: .weight)
                    .digitalCrownRotation(weight, from: 0, through: 500, by: 1, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
                    .onTapGesture { focus = .weight }
                field(title: "reps", value: "\(engine.reps)", field: .reps)
                    .focusable(true)
                    .focused($focus, equals: .reps)
                    .digitalCrownRotation(reps, from: 0, through: 100, by: 1, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
                    .onTapGesture { focus = .reps }
            }

            if let l = engine.lastForThisSet {
                Text(engine.isProgression ? "↑ subir carga · antes \(Fmt.kg(l.weight))×\(l.reps)" : "antes: \(Fmt.kg(l.weight)) kg × \(l.reps)")
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(engine.isProgression ? Theme.up : Theme.soft)
            } else {
                Text("meta \(engine.current.repsLabel) reps").font(.system(size: 11)).foregroundStyle(.secondary)
            }

            Button {
                engine.completeSet()
                WKInterfaceDevice.current().play(.success)
                focus = .weight
            } label: {
                Label("Feito", systemImage: "checkmark")
            }
            .buttonStyle(CrystalButtonStyle(height: 40))
        }
        .padding(.horizontal, 4)
        .onAppear { focus = .weight }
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
            ZStack {
                Circle().stroke(Theme.lilac.opacity(0.25), lineWidth: 8)
                Circle().trim(from: 0, to: frac).stroke(Theme.accentGradient, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .shadow(color: Theme.violet.opacity(0.8), radius: 6)
                    .rotationEffect(.degrees(-90)).animation(.linear(duration: 0.5), value: frac)
                VStack(spacing: 0) {
                    Text(Fmt.clock(left)).font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                    Text("descanso").font(.caption2).foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 18)
            Text("A seguir: \(engine.name)").font(.system(size: 11)).lineLimit(1).foregroundStyle(.secondary)
            HStack {
                Button("+15s") { engine.addRest(15) }
                Button("Pular") { engine.skipRest() }.tint(Theme.violet)
            }
            .font(.footnote.weight(.semibold))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(CrystalBackground())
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
                HStack {
                    Label("\(workout.heartRate > 0 ? "\(Int(workout.heartRate))" : "--")", systemImage: "heart.fill").foregroundStyle(Theme.heart)
                    Spacer()
                    Label("\(Int(workout.calories))", systemImage: "flame.fill").foregroundStyle(Theme.lilac)
                }
                .font(.caption.monospacedDigit())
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
                Button {
                    engine.go(to: i); onPick()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(engine.exercises[item.exerciseID]?.name ?? item.exerciseID).font(.footnote).lineLimit(2)
                            Text("\(engine.logs[i].sets.count)/\(item.sets) séries").font(.caption2)
                                .foregroundStyle(engine.logs[i].sets.count >= item.sets ? Theme.up : Theme.soft)
                        }
                        Spacer()
                        if i == engine.index { Image(systemName: "play.fill").font(.caption2).foregroundStyle(Theme.lilac) }
                    }
                }
            }
        }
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

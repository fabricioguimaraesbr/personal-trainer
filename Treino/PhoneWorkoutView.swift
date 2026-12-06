import SwiftUI
import Combine

/// Treino em andamento no iPhone (para quando não estiver com o relógio).
struct PhoneWorkoutView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let routine: Routine

    @State private var engine: WorkoutEngine?
    @State private var now = Date()
    @State private var confirmEnd = false
    @State private var showList = false
    private let tick = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            Group {
                if let e = engine { content(e) } else { ProgressView() }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Encerrar") { confirmEnd = true } }
                ToolbarItem(placement: .principal) {
                    if let e = engine {
                        VStack(spacing: 0) {
                            Text(routine.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                            Text(Fmt.clock(Int(now.timeIntervalSince(e.start)))).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                }
                ToolbarItem(placement: .primaryAction) { Button { showList = true } label: { Image(systemName: "list.number") } }
            }
            .confirmationDialog("Encerrar treino?", isPresented: $confirmEnd, titleVisibility: .visible) {
                Button("Salvar e encerrar") { finish(save: true) }
                Button("Descartar treino", role: .destructive) { finish(save: false) }
                Button("Continuar treinando", role: .cancel) {}
            }
            .sheet(isPresented: $showList) { if let e = engine { ExerciseJumpList(engine: e) } }
        }
        .onAppear {
            if engine == nil {
                engine = WorkoutEngine(routine: routine, exercises: store.exercises, lastSets: store.lastSetsMap(for: [routine]))
                RestNotifier.requestPermission()
                UIApplication.shared.isIdleTimerDisabled = true
            }
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false; RestNotifier.cancel() }
        .onReceive(tick) { t in
            now = t
            if let e = engine, let end = e.restEnd, t >= end {
                e.skipRest()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
    }

    @ViewBuilder
    private func content(_ e: WorkoutEngine) -> some View {
        if e.allDone {
            DoneView(engine: e) { finish(save: true) }
        } else {
            ZStack {
                ScrollView {
                    VStack(spacing: 18) {
                        ProgressView(value: e.progress).tint(.orange)
                        header(e)
                        inputs(e)
                        setsDone(e)
                    }
                    .padding()
                }
                .safeAreaInset(edge: .bottom) {
                    Button {
                        let started = e.completeSet()
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        if started { RestNotifier.schedule(in: e.restRemaining(), next: "Próximo: \(e.name)") }
                    } label: {
                        Label("Concluir série \(e.setNumber)", systemImage: "checkmark").font(.title3.weight(.bold))
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large).padding()
                    .background(.bar)
                }
                if e.restEnd != nil { RestOverlay(engine: e, now: now) }
            }
        }
    }

    private func header(_ e: WorkoutEngine) -> some View {
        VStack(spacing: 6) {
            Label(e.currentExercise?.group.name ?? "", systemImage: e.currentExercise?.group.symbol ?? "dumbbell")
                .font(.caption.weight(.semibold)).foregroundStyle(.orange)
            Text(e.name).font(.title2.weight(.bold)).multilineTextAlignment(.center)
            Text("Série \(e.setNumber) de \(e.current.sets) · meta \(e.current.repsLabel) reps")
                .font(.subheadline).foregroundStyle(.secondary)
            if !e.last.isEmpty {
                Text("Última vez: " + e.last.map { "\(Fmt.kg($0.weight))×\($0.reps)" }.joined(separator: "  "))
                    .font(.footnote.monospacedDigit()).foregroundStyle(.secondary)
            }
            if e.isProgression {
                Label("Você bateu a meta da última vez: subir a carga", systemImage: "arrow.up.circle.fill")
                    .font(.footnote.weight(.semibold)).foregroundStyle(.green)
            }
        }
    }

    private func inputs(_ e: WorkoutEngine) -> some View {
        HStack(spacing: 12) {
            ValueCard(title: "Carga (kg)", value: Fmt.kg(e.weight),
                      minus: [("−2,5", -2.5), ("−1", -1)], plus: [("+1", 1), ("+2,5", 2.5)]) { d in
                e.weight = max(0, e.weight + d)
            }
            ValueCard(title: "Repetições", value: "\(e.reps)", minus: [("−1", -1)], plus: [("+1", 1)]) { d in
                e.reps = max(0, e.reps + Int(d))
            }
            .frame(maxWidth: 140)
        }
    }

    private func setsDone(_ e: WorkoutEngine) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if !e.doneSets.isEmpty {
                ForEach(Array(e.doneSets.enumerated()), id: \.offset) { i, s in
                    HStack {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        Text("Série \(i + 1)")
                        Spacer()
                        Text("\(Fmt.kg(s.weight)) kg × \(s.reps)").monospacedDigit()
                    }
                    .font(.subheadline)
                }
                HStack {
                    Button("Desfazer última") { e.undoLastSet() }
                    Spacer()
                    if e.exerciseDone { Button("Série extra") { e.addSetToCurrent() } }
                }
                .font(.footnote)
            }
            if let tip = e.currentExercise?.tip, !tip.isEmpty {
                Label(tip, systemImage: "lightbulb").font(.footnote).foregroundStyle(.secondary).padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
    }

    private func finish(save: Bool) {
        RestNotifier.cancel()
        if save, let e = engine { store.add(session: e.session(source: "iPhone")) }
        dismiss()
    }
}

struct ValueCard: View {
    let title: String
    let value: String
    let minus: [(String, Double)]
    let plus: [(String, Double)]
    let change: (Double) -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Text(value).font(.system(size: 46, weight: .bold, design: .rounded).monospacedDigit())
                .contentTransition(.numericText()).animation(.snappy, value: value)
            HStack(spacing: 6) {
                ForEach(Array((minus + plus).enumerated()), id: \.offset) { _, b in step(b) }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(.secondarySystemBackground)))
    }

    private func step(_ b: (String, Double)) -> some View {
        Button(b.0) { change(b.1); UISelectionFeedbackGenerator().selectionChanged() }
            .font(.footnote.weight(.semibold)).buttonStyle(.bordered).buttonBorderShape(.capsule)
    }
}

struct RestOverlay: View {
    let engine: WorkoutEngine
    let now: Date
    var body: some View {
        let left = engine.restRemaining(at: now)
        let frac = engine.restTotal > 0 ? Double(left) / Double(engine.restTotal) : 0
        VStack(spacing: 24) {
            Text("Descanso").font(.headline).foregroundStyle(.secondary)
            ZStack {
                Circle().stroke(.orange.opacity(0.2), lineWidth: 14)
                Circle().trim(from: 0, to: frac).stroke(.orange, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90)).animation(.linear(duration: 0.5), value: frac)
                Text(Fmt.clock(left)).font(.system(size: 60, weight: .bold, design: .rounded).monospacedDigit())
            }
            .frame(width: 230, height: 230)
            Text("A seguir: \(engine.name) · série \(engine.setNumber)").font(.subheadline).multilineTextAlignment(.center)
            HStack(spacing: 14) {
                Button("+15 s") { engine.addRest(15); RestNotifier.schedule(in: engine.restRemaining(), next: "Próximo: \(engine.name)") }
                    .buttonStyle(.bordered)
                Button("Pular") { engine.skipRest(); RestNotifier.cancel() }.buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ultraThinMaterial)
        .transition(.opacity)
    }
}

struct ExerciseJumpList: View {
    let engine: WorkoutEngine
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(engine.routine.items.enumerated()), id: \.element.id) { i, item in
                    Button {
                        engine.go(to: i); dismiss()
                    } label: {
                        HStack {
                            Text(engine.exercises[item.exerciseID]?.name ?? item.exerciseID).foregroundStyle(.primary)
                            Spacer()
                            Text("\(engine.logs[i].sets.count)/\(item.sets)").monospacedDigit()
                                .foregroundStyle(engine.logs[i].sets.count >= item.sets ? .green : .secondary)
                            if i == engine.index { Image(systemName: "arrowtriangle.left.fill").foregroundStyle(.orange) }
                        }
                    }
                }
            }
            .navigationTitle("Exercícios do treino")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Fechar") { dismiss() } }
        }
        .presentationDetents([.medium, .large])
    }
}

struct DoneView: View {
    let engine: WorkoutEngine
    let onSave: () -> Void
    var body: some View {
        let s = engine.session(source: "iPhone")
        VStack(spacing: 20) {
            Image(systemName: "trophy.fill").font(.system(size: 64)).foregroundStyle(.yellow)
            Text("Treino completo!").font(.largeTitle.bold())
            HStack(spacing: 24) {
                stat("\(s.totalSets)", "séries")
                stat(Fmt.duration(s.duration), "duração")
                stat("\(Int(s.volume)) kg", "volume")
            }
            Button(action: onSave) { Text("Salvar treino").frame(maxWidth: .infinity).font(.headline) }
                .buttonStyle(.borderedProminent).controlSize(.large).padding(.horizontal)
            Button("Fazer mais uma série") { engine.addSetToCurrent() }
        }
        .padding()
    }
    private func stat(_ v: String, _ l: String) -> some View {
        VStack { Text(v).font(.title2.bold().monospacedDigit()); Text(l).font(.caption).foregroundStyle(.secondary) }
    }
}

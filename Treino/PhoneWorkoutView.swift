import SwiftUI
import Combine

/// Treino em andamento no iPhone, no visual Cristal (blocos de vidro).
struct PhoneWorkoutView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var active = ActiveWorkout.shared

    private var engine: WorkoutEngine? { active.engine }
    @State private var now = Date()
    @State private var confirmEnd = false
    @State private var showList = false
    @State private var showDetail: Exercise?
    @State private var adding = false
    private let tick = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ZStack {
                CrystalBackground()
                if let e = engine { content(e) } else { ProgressView() }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { confirmEnd = true } label: { Image(systemName: "xmark") }.accessibilityLabel("Encerrar")
                }
                ToolbarItem(placement: .principal) {
                    if let e = engine {
                        VStack(spacing: 0) {
                            Text(e.routine.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                            Text("\(Fmt.clock(Int(now.timeIntervalSince(e.start)))) · \(e.totalSetsDone) de \(e.totalSetsPlanned) séries")
                                .font(.caption.monospacedDigit()).foregroundStyle(Theme.soft)
                        }
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button { showList = true } label: { Label("Exercícios do treino", systemImage: "list.number") }
                        Button { adding = true } label: { Label("Adicionar exercício", systemImage: "plus") }
                    } label: { Image(systemName: "ellipsis") }
                }
            }
            .confirmationDialog("Encerrar treino?", isPresented: $confirmEnd, titleVisibility: .visible) {
                Button("Salvar e encerrar") { finish(save: true, updateRoutine: false) }
                if engine?.routineChanged == true, let id = engine?.routine.id, store.routines.contains(where: { $0.id == id }) {
                    Button("Salvar e atualizar o treino") { finish(save: true, updateRoutine: true) }
                }
                Button("Descartar treino", role: .destructive) { finish(save: false, updateRoutine: false) }
                Button("Continuar treinando", role: .cancel) {}
            }
            .sheet(isPresented: $showList) { if let e = engine { ExerciseJumpList(engine: e) } }
            .sheet(item: $showDetail) { ex in NavigationStack { ExerciseDetail(exercise: ex) } }
            .sheet(isPresented: $adding) {
                ExercisePicker { ids in
                    guard let e = engine else { return }
                    let lib = store.exercises
                    let items = ids.map { PlannedExercise.make($0, lib[$0]) }
                    var extra: [String: Exercise] = [:]
                    var last: [String: [LoggedSet]] = [:]
                    for id in ids {
                        extra[id] = lib[id]
                        let l = store.lastSets(id)
                        if !l.isEmpty { last[id] = l }
                    }
                    e.add(items, exercises: extra, lastSets: last)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            RestNotifier.requestPermission()
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onChange(of: engine?.restEnd) { _, end in
            // Vale também para descanso iniciado no relógio.
            if let end, let e = engine { RestNotifier.schedule(in: Int(end.timeIntervalSinceNow.rounded(.up)), next: "Próximo: \(e.name)") }
            else { RestNotifier.cancel() }
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false; RestNotifier.cancel() }
        .onReceive(tick) { t in
            now = t
            if let e = engine, let end = e.restEnd, t >= end {
                e.skipRest()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
            // Série por tempo: ao bater a meta, registra e já começa o descanso.
            if let e = engine, let s = e.workStart, t.timeIntervalSince(s) >= Double(e.workTarget) {
                e.stopWork(at: s.addingTimeInterval(TimeInterval(e.workTarget)))
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
    }

    @ViewBuilder
    private func content(_ e: WorkoutEngine) -> some View {
        if e.allDone {
            DoneView(engine: e) { finish(save: true, updateRoutine: false) }
        } else {
            ZStack {
                ScrollView {
                    VStack(spacing: 10) {
                        header(e)
                        HStack(spacing: 10) {
                            valueTile("Carga", value: Fmt.kg(e.weight), unit: "kg",
                                      note: e.isProgression ? "↑ subir carga" : lastNote(e),
                                      noteColor: e.isProgression ? Theme.up : Theme.soft,
                                      steps: [("−2,5", -2.5), ("−1", -1), ("+1", 1), ("+2,5", 2.5)]) { e.weight = max(0, e.weight + $0) }
                            if e.isTimed {
                                valueTile("Tempo", value: "\(e.reps)", unit: "s", note: "meta \(e.current.target(timed: true))", noteColor: Theme.soft,
                                          steps: [("−15", -15), ("−5", -5), ("+5", 5), ("+15", 15)]) { e.reps = max(5, e.reps + Int($0)) }
                            } else {
                                valueTile("Reps", value: "\(e.reps)", unit: nil, note: "meta \(e.current.repsLabel)", noteColor: Theme.soft,
                                          steps: [("−", -1), ("+", 1)]) { e.reps = max(0, e.reps + Int($0)) }
                            }
                        }
                        HStack(spacing: 10) {
                            restTile(e)
                            VStack(alignment: .leading, spacing: 4) {
                                TileLabel("Tempo")
                                Text(Fmt.clock(Int(now.timeIntervalSince(e.start))))
                                    .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                            }
                            .frame(maxWidth: .infinity, alignment: .leading).padding(14).crystal(22)
                        }
                        evolutionTile(e)
                        setsDone(e)
                    }
                    .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 100)
                }
                .safeAreaInset(edge: .bottom) {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        if e.isTimed { e.startWork(); return }
                        let started = e.completeSet()
                        if started { RestNotifier.schedule(in: e.restRemaining(), next: "Próximo: \(e.name)") }
                    } label: {
                        if e.isTimed { Label("Iniciar série \(e.setNumber) · \(Fmt.clock(e.workTarget))", systemImage: "play.fill") }
                        else { Text("Concluir série \(e.setNumber)") }
                    }
                    .buttonStyle(CrystalButtonStyle())
                    .padding(.horizontal, 16).padding(.bottom, 8)
                }
                if e.restEnd != nil { RestOverlay(engine: e, now: now).transition(.opacity) }
                if e.workStart != nil { WorkOverlay(engine: e, now: now).transition(.opacity) }
            }
            .animation(.easeInOut(duration: 0.25), value: e.restEnd == nil)
            .animation(.easeInOut(duration: 0.25), value: e.workStart == nil)
        }
    }

    private func lastNote(_ e: WorkoutEngine) -> String {
        if let l = e.lastForThisSet { return "antes " + Fmt.set(l, timed: e.isTimed) }
        return "primeira vez"
    }

    private func header(_ e: WorkoutEngine) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                if let g = e.currentExercise?.group { GroupChip(group: g) }
                ForEach(Array(e.currentExercise?.secondary.prefix(2) ?? []), id: \.self) { GroupChip(group: $0, primary: false) }
                Spacer()
                if let ex = e.currentExercise {
                    Button { showDetail = ex } label: {
                        Label("Como fazer", systemImage: "play.circle").font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.plain).foregroundStyle(Theme.soft)
                }
            }
            Text(e.name).font(.system(size: 24, weight: .bold, design: .rounded)).fixedSize(horizontal: false, vertical: true)
            Text("Série \(e.setNumber) de \(e.current.sets) · meta \(e.current.target(timed: e.isTimed))").font(.subheadline).foregroundStyle(Theme.soft)
            ProgressView(value: e.progress).tint(Theme.lilac)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).crystal(24)
    }

    private func valueTile(_ title: String, value: String, unit: String?, note: String, noteColor: Color,
                           steps: [(String, Double)], change: @escaping (Double) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            TileLabel(title)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value).font(.system(size: 50, weight: .bold, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText()).animation(.snappy, value: value)
                if let unit { Text(unit).font(.subheadline).foregroundStyle(Theme.soft) }
            }
            .minimumScaleFactor(0.6).lineLimit(1)
            Text(note).font(.caption.weight(.medium)).foregroundStyle(noteColor)
            HStack(spacing: 4) {
                ForEach(Array(steps.enumerated()), id: \.offset) { _, b in
                    Button(b.0) { change(b.1); UISelectionFeedbackGenerator().selectionChanged() }
                        .font(.caption.weight(.bold)).frame(maxWidth: .infinity, minHeight: 34)
                        .background(Capsule().fill(.white.opacity(0.14)))
                        .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14).crystal(24)
    }

    private func restTile(_ e: WorkoutEngine) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            TileLabel("Descanso")
            HStack {
                Button { e.setRest(e.current.restSeconds - 15) } label: { Image(systemName: "minus").frame(width: 30, height: 30) }
                    .accessibilityLabel("Menos 15 segundos")
                Text(Fmt.clock(e.current.restSeconds)).font(.system(size: 24, weight: .bold, design: .rounded).monospacedDigit())
                    .frame(maxWidth: .infinity)
                Button { e.setRest(e.current.restSeconds + 15) } label: { Image(systemName: "plus").frame(width: 30, height: 30) }
                    .accessibilityLabel("Mais 15 segundos")
            }
            .buttonStyle(.plain).font(.caption.weight(.bold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14).crystal(22)
    }

    private func evolutionTile(_ e: WorkoutEngine) -> some View {
        let hist = store.history(e.current.exerciseID).suffix(8).map { $0.best.weight }
        return Button { if let ex = e.currentExercise { showDetail = ex } } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack { TileLabel("Evolução da carga"); Spacer(); Text("ver gráfico ›").font(.caption).foregroundStyle(Theme.soft) }
                if hist.count >= 2 {
                    Sparkline(values: Array(hist)).frame(height: 54)
                } else {
                    Text("O gráfico aparece a partir do segundo treino com este exercício.")
                        .font(.caption).foregroundStyle(Theme.soft).multilineTextAlignment(.leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14).crystal(22)
        }
        .buttonStyle(.plain)
    }

    private func setsDone(_ e: WorkoutEngine) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if e.doneSets.isEmpty {
                if let tip = e.currentExercise?.tip, !tip.isEmpty {
                    Label(tip, systemImage: "lightbulb").font(.footnote).foregroundStyle(Theme.soft)
                }
            } else {
                ForEach(Array(e.doneSets.enumerated()), id: \.offset) { i, s in
                    HStack {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.up)
                        Text("Série \(i + 1)")
                        Spacer()
                        Text(Fmt.set(s, timed: e.isTimed)).monospacedDigit()
                    }
                    .font(.subheadline)
                }
                HStack {
                    Button("Desfazer última") { e.undoLastSet() }
                    Spacer()
                    if e.exerciseDone { Button("Série extra") { e.addSetToCurrent() } }
                }
                .font(.footnote.weight(.semibold)).foregroundStyle(Theme.lilac)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14).crystal(22)
    }

    private func finish(save: Bool, updateRoutine: Bool) {
        RestNotifier.cancel()
        let keep = save && (engine?.totalSetsDone ?? 0) > 0
        if keep, let e = engine {
            store.add(session: e.session(source: "iPhone"))
            if updateRoutine { store.upsert(e.routine) }
        }
        active.finish(saved: keep)
        dismiss()
    }
}

/// Linha simples de evolução (sem eixos), usada dentro dos blocos.
struct Sparkline: View {
    let values: [Double]
    var body: some View {
        GeometryReader { geo in
            let lo = values.min() ?? 0
            let hi = max(values.max() ?? 1, lo + 1)
            let pts: [CGPoint] = values.indices.map { i in
                CGPoint(x: geo.size.width * CGFloat(i) / CGFloat(max(values.count - 1, 1)),
                        y: geo.size.height * (1 - CGFloat((values[i] - lo) / (hi - lo))) * 0.85 + 4)
            }
            ZStack {
                Path { p in p.addLines(pts) }
                    .stroke(Theme.soft, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                if let last = pts.last { Circle().fill(.white).frame(width: 9, height: 9).position(last) }
            }
        }
        .accessibilityLabel("Evolução da carga")
    }
}

struct RestOverlay: View {
    let engine: WorkoutEngine
    let now: Date
    var body: some View {
        let left = engine.restRemaining(at: now)
        let frac = engine.restTotal > 0 ? Double(left) / Double(engine.restTotal) : 0
        ZStack {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
            VStack(spacing: 24) {
                TileLabel("Descanso")
                ZStack {
                    Circle().stroke(Theme.lilac.opacity(0.2), lineWidth: 14)
                    Circle().trim(from: 0, to: frac)
                        .stroke(Theme.accentGradient, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90)).animation(.linear(duration: 0.5), value: frac)
                        .shadow(color: Theme.violet.opacity(0.7), radius: 12)
                    Text(Fmt.clock(left)).font(.system(size: 64, weight: .bold, design: .rounded).monospacedDigit())
                }
                .frame(width: 240, height: 240)
                Text("A seguir: \(engine.name) · série \(engine.setNumber)").font(.subheadline).multilineTextAlignment(.center)
                    .foregroundStyle(Theme.soft)
                HStack(spacing: 12) {
                    Button("−15 s") { engine.addRest(-15); RestNotifier.schedule(in: engine.restRemaining(), next: "Próximo: \(engine.name)") }
                        .font(.headline).frame(width: 90, height: 48).crystal(24)
                    Button("+15 s") { engine.addRest(15); RestNotifier.schedule(in: engine.restRemaining(), next: "Próximo: \(engine.name)") }
                        .font(.headline).frame(width: 90, height: 48).crystal(24)
                    Button("Pular") { engine.skipRest(); RestNotifier.cancel() }
                        .buttonStyle(CrystalButtonStyle(height: 48)).frame(width: 110)
                }
                .buttonStyle(.plain)
            }
            .padding(30)
        }
    }
}

/// Série por tempo rodando (prancha…): conta até a meta e, ao final, o descanso começa sozinho.
struct WorkOverlay: View {
    let engine: WorkoutEngine
    let now: Date
    var body: some View {
        let done = engine.workElapsed(at: now), target = engine.workTarget
        let frac = min(1, Double(done) / Double(max(1, target)))
        ZStack {
            Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
            VStack(spacing: 24) {
                TileLabel("Em execução")
                Text(engine.name).font(.title3.weight(.bold)).multilineTextAlignment(.center)
                ZStack {
                    Circle().stroke(Theme.done.opacity(0.2), lineWidth: 14)
                    Circle().trim(from: 0, to: frac)
                        .stroke(Theme.done, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90)).animation(.linear(duration: 0.5), value: frac)
                        .shadow(color: Theme.done.opacity(0.7), radius: 12)
                    VStack(spacing: 2) {
                        Text(Fmt.clock(done)).font(.system(size: 64, weight: .bold, design: .rounded).monospacedDigit())
                        Text("meta \(Fmt.clock(target))").font(.subheadline).foregroundStyle(Theme.soft)
                    }
                }
                .frame(width: 240, height: 240)
                Text("Série \(engine.setNumber) de \(engine.current.sets)").font(.subheadline).foregroundStyle(Theme.soft)
                HStack(spacing: 12) {
                    Button("Cancelar") { engine.cancelWork() }
                        .font(.headline).frame(width: 110, height: 48).crystal(24)
                    Button("Parar e salvar") { engine.stopWork() }
                        .buttonStyle(CrystalButtonStyle(height: 48)).frame(width: 160)
                }
                .buttonStyle(.plain)
            }
            .padding(30)
        }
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
                                .foregroundStyle(engine.logs[i].sets.count >= item.sets ? Theme.up : .secondary)
                            if i == engine.index { Image(systemName: "arrowtriangle.left.fill").foregroundStyle(Theme.lilac) }
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.08))
                }
            }
            .crystalList()
            .navigationTitle("Exercícios do treino")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Fechar") { dismiss() } }
        }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
    }
}

struct DoneView: View {
    @Environment(AppStore.self) private var store
    let engine: WorkoutEngine
    let onSave: () -> Void
    var body: some View {
        let s = engine.session(source: "iPhone")
        let map = MuscleMapView.intensity(for: [s], lib: store.exercises)
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "trophy.fill").font(.system(size: 54)).foregroundStyle(.yellow).padding(.top, 10)
                Text("Treino completo!").font(.system(size: 32, weight: .bold, design: .rounded))
                HStack(spacing: 10) {
                    stat("\(s.totalSets)", "séries")
                    stat(Fmt.duration(s.duration), "duração")
                    stat("\(Int(s.volume)) kg", "volume")
                }
                VStack(alignment: .leading, spacing: 14) {
                    TileLabel("Músculos mais ativados")
                    MuscleMapView(intensity: map)
                    MuscleBars(intensity: map)
                }
                .padding(16).crystal(24)
                Button(action: onSave) { Text("Salvar treino") }.buttonStyle(CrystalButtonStyle())
                Button("Fazer mais uma série") { engine.addSetToCurrent() }.foregroundStyle(Theme.lilac)
            }
            .padding(16)
        }
    }
    private func stat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 2) {
            Text(v).font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit())
            Text(l).font(.caption).foregroundStyle(Theme.soft)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 12).crystal(18)
    }
}

import SwiftUI

struct RoutinesView: View {
    @Environment(AppStore.self) private var store
    @State private var editing: Routine?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    WeekStrip()
                }
                .listRowBackground(Color.clear)
                Section("Meus treinos") {
                    if store.routines.isEmpty {
                        Text("Nenhum treino ainda. Crie um no + ou adicione um pronto abaixo.").foregroundStyle(.secondary)
                    }
                    ForEach(store.routines) { r in
                        NavigationLink(value: r.id) { RoutineRow(routine: r) }
                            .swipeActions(edge: .leading) {
                                Button { store.startWorkout(r) } label: { Label("Começar", systemImage: "play.fill") }.tint(.green)
                            }
                    }
                    .onDelete { idx in idx.map { store.routines[$0] }.forEach(store.delete(routine:)) }
                    .onMove(perform: store.moveRoutines)
                    .listRowBackground(Color.white.opacity(0.07))
                }
                Section {
                    ForEach(MuscleGroup.allCases) { g in
                        NavigationLink { TemplatePreview(routine: ExerciseLibrary.dedicated(g)) } label: {
                            Label(g.name, systemImage: g.symbol)
                        }
                    }
                    .listRowBackground(Color.white.opacity(0.07))
                } header: { Text("Treino dedicado por grupo") } footer: { Text("Montados com os exercícios mais eficientes de cada grupo.") }
                Section("Divisões prontas") {
                    ForEach(ExerciseLibrary.templates) { t in
                        NavigationLink { TemplatePreview(routine: t) } label: { RoutineRow(routine: t) }
                    }
                    .listRowBackground(Color.white.opacity(0.07))
                }
            }
            .crystalList()
            .navigationTitle("Treinos")
            .navigationDestination(for: UUID.self) { id in RoutineDetailView(routineID: id) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { editing = Routine(name: "") } label: { Image(systemName: "plus") }
                }
            }
            .sheet(item: $editing) { r in RoutineEditor(routine: r) }
        }
    }
}

struct WeekStrip: View {
    @Environment(AppStore.self) private var store
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(store.sessionsThisWeek)").font(.system(size: 34, weight: .bold, design: .rounded))
                Text("treinos em 7 dias").font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            if let last = store.sortedSessions.first {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Último").font(.caption).foregroundStyle(.secondary)
                    Text(last.routineName).font(.subheadline.weight(.semibold)).lineLimit(1)
                    Text(last.start, format: .relative(presentation: .named)).font(.caption).foregroundStyle(.secondary)
                }
            } else {
                Text("Seu primeiro treino aparece aqui.").font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .crystal(24)
    }
}

struct RoutineRow: View {
    @Environment(AppStore.self) private var store
    let routine: Routine
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(routine.name.isEmpty ? "Sem nome" : routine.name).font(.headline)
            Text(routine.groups(in: store.exercises).map(\.name).joined(separator: " · "))
                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            Text("\(routine.items.count) exercícios · \(routine.items.reduce(0) { $0 + $1.sets }) séries")
                .font(.caption2).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Detalhe

struct RoutineDetailView: View {
    @Environment(AppStore.self) private var store
    let routineID: UUID
    @State private var editing: Routine?
    @State private var detail: Exercise?

    var routine: Routine? { store.routines.first { $0.id == routineID } }

    var body: some View {
        if let r = routine {
            List {
                if !r.note.isEmpty { Text(r.note).foregroundStyle(.secondary) }
                ForEach(r.items) { item in
                    Button { detail = store.exercises[item.exerciseID] } label: { PlannedRow(item: item) }
                        .buttonStyle(.plain)
                }
                .listRowBackground(Color.white.opacity(0.07))
            }
            .crystalList()
            .sheet(item: $detail) { ex in NavigationStack { ExerciseDetail(exercise: ex) } }
            .navigationTitle(r.name)
            .toolbar { Button("Editar") { editing = r } }
            .safeAreaInset(edge: .bottom) {
                Button { store.startWorkout(r) } label: { Label("Começar treino", systemImage: "play.fill") }
                .buttonStyle(CrystalButtonStyle()).padding()
                .disabled(r.items.isEmpty)
            }
            .sheet(item: $editing) { r in RoutineEditor(routine: r) }
        } else {
            ContentUnavailableView("Treino removido", systemImage: "trash")
        }
    }
}

struct PlannedRow: View {
    @Environment(AppStore.self) private var store
    let item: PlannedExercise
    var body: some View {
        let e = store.exercises[item.exerciseID]
        let last = store.lastSets(item.exerciseID)
        HStack(spacing: 12) {
            Image(systemName: e?.group.symbol ?? "dumbbell").frame(width: 28).foregroundStyle(Theme.lilac)
            VStack(alignment: .leading, spacing: 3) {
                Text(e?.name ?? item.exerciseID).font(.body.weight(.medium))
                Text("\(item.sets) × \(item.target(timed: store.exercises[item.exerciseID]?.isTimed == true)) · descanso \(Fmt.clock(item.restSeconds))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let top = last.map(\.weight).max() {
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(Fmt.kg(top)) kg").font(.subheadline.weight(.semibold).monospacedDigit())
                    Text("última").font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - Modelo pronto

struct TemplatePreview: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let routine: Routine
    @State private var added = false

    var body: some View {
        List {
            if !routine.note.isEmpty { Text(routine.note).foregroundStyle(.secondary) }
            ForEach(routine.items) { item in
                VStack(alignment: .leading, spacing: 4) {
                    PlannedRow(item: item)
                    if let tip = store.exercises[item.exerciseID]?.tip, !tip.isEmpty {
                        Text(tip).font(.caption).foregroundStyle(.secondary).padding(.leading, 40)
                    }
                }
                .listRowBackground(Color.white.opacity(0.07))
            }
        }
        .crystalList()
        .navigationTitle(routine.name)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            HStack {
                Button {
                    var copy = routine; copy.id = UUID(); store.upsert(copy); added = true
                } label: { Label(added ? "Adicionado" : "Adicionar aos meus", systemImage: added ? "checkmark" : "plus").frame(maxWidth: .infinity) }
                    .buttonStyle(.bordered).disabled(added)
                Button { store.startWorkout(routine) } label: { Label("Começar", systemImage: "play.fill") }
                    .buttonStyle(CrystalButtonStyle(height: 50))
            }
            .controlSize(.large).padding()
        }
    }
}

// MARK: - Editor

struct RoutineEditor: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var routine: Routine
    @State private var picking = false
    @State private var bulkRest = 90

    var body: some View {
        NavigationStack {
            List {
                Section { TextField("Nome do treino (ex.: Peito e tríceps)", text: $routine.name) }
                    .listRowBackground(Color.white.opacity(0.07))
                Section {
                    Stepper("Descanso de todos: \(Fmt.clock(bulkRest))", value: $bulkRest, in: 15...600, step: 15)
                    Button("Aplicar a todos os exercícios") {
                        for i in routine.items.indices { routine.items[i].restSeconds = bulkRest }
                    }
                    .disabled(routine.items.isEmpty)
                } header: { Text("Descanso") } footer: { Text("Ou ajuste o descanso de cada exercício tocando nele.") }
                .listRowBackground(Color.white.opacity(0.07))
                Section {
                    ForEach($routine.items) { $item in
                        NavigationLink { PlannedItemEditor(item: $item) } label: { PlannedRow(item: item) }
                    }
                    .onDelete { routine.items.remove(atOffsets: $0) }
                    .onMove { routine.items.move(fromOffsets: $0, toOffset: $1) }
                    .listRowBackground(Color.white.opacity(0.07))
                    Button { picking = true } label: { Label("Adicionar exercícios", systemImage: "plus.circle.fill") }
                        .listRowBackground(Color.white.opacity(0.07))
                } header: { Text("Exercícios") } footer: { Text("Toque num exercício para ajustar séries, repetições e descanso. Arraste para reordenar.") }
            }
            .crystalList()
            .navigationTitle(routine.name.isEmpty ? "Novo treino" : "Editar treino")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        if routine.name.trimmingCharacters(in: .whitespaces).isEmpty {
                            routine.name = routine.groups(in: store.exercises).map(\.name).joined(separator: " e ")
                        }
                        store.upsert(routine); dismiss()
                    }
                    .disabled(routine.items.isEmpty)
                }
            }
            .sheet(isPresented: $picking) {
                ExercisePicker { ids in
                    let lib = store.exercises
                    routine.items += ids.map { id in
                        let e = lib[id]
                        return PlannedExercise.make(id, e)
                    }
                }
            }
        }
    }
}

struct PlannedItemEditor: View {
    @Environment(AppStore.self) private var store
    @Binding var item: PlannedExercise
    var body: some View {
        Form {
            Section(store.exercises[item.exerciseID]?.name ?? "") {
                Stepper("Séries: \(item.sets)", value: $item.sets, in: 1...10)
                if store.exercises[item.exerciseID]?.isTimed == true {
                    Stepper("Tempo mín.: \(Fmt.clock(item.repsMin))", value: $item.repsMin, in: 5...600, step: 5)
                        .onChange(of: item.repsMin) { _, v in if item.repsMax < v { item.repsMax = v } }
                    Stepper("Tempo máx.: \(Fmt.clock(item.repsMax))", value: $item.repsMax, in: 5...600, step: 5)
                        .onChange(of: item.repsMax) { _, v in if item.repsMin > v { item.repsMin = v } }
                } else {
                    Stepper("Repetições mín.: \(item.repsMin)", value: $item.repsMin, in: 1...50)
                        .onChange(of: item.repsMin) { _, v in if item.repsMax < v { item.repsMax = v } }
                    Stepper("Repetições máx.: \(item.repsMax)", value: $item.repsMax, in: 1...50)
                        .onChange(of: item.repsMax) { _, v in if item.repsMin > v { item.repsMin = v } }
                }
                Stepper("Descanso: \(Fmt.clock(item.restSeconds))", value: $item.restSeconds, in: 15...600, step: 15)
            }
            if let tip = store.exercises[item.exerciseID]?.tip, !tip.isEmpty {
                Section("Dica") { Text(tip) }
            }
        }
        .navigationTitle("Ajustes")
    }
}

struct ExercisePicker: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var onPick: ([String]) -> Void
    @State private var selected: [String] = []
    @State private var query = ""
    @State private var creating = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(MuscleGroup.allCases) { g in
                    let items = store.allExercises.filter { $0.group == g && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)) }
                        .sorted { ($0.topPick ? 0 : 1, $0.name) < ($1.topPick ? 0 : 1, $1.name) }
                    if !items.isEmpty {
                        Section(g.name) {
                            ForEach(items) { e in
                                Button { toggle(e.id) } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            HStack(spacing: 4) {
                                                Text(e.name).foregroundStyle(.primary)
                                                if e.topPick { Image(systemName: "star.fill").font(.caption2).foregroundStyle(.yellow) }
                                            }
                                            Text(e.equipment).font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        if let i = selected.firstIndex(of: e.id) {
                                            Text("\(i + 1)").font(.caption.bold()).foregroundStyle(.white)
                                                .frame(width: 24, height: 24).background(Circle().fill(Theme.violet))
                                        }
                                    }
                                }
                            }
                            .listRowBackground(Color.white.opacity(0.07))
                        }
                    }
                }
            }
            .crystalList()
            .searchable(text: $query, prompt: "Buscar exercício")
            .navigationTitle("Exercícios")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Adicionar\(selected.isEmpty ? "" : " (\(selected.count))")") { onPick(selected); dismiss() }.disabled(selected.isEmpty)
                }
                ToolbarItem(placement: .bottomBar) { Button("Criar exercício próprio") { creating = true } }
            }
            .sheet(isPresented: $creating) { NewExerciseForm { e in selected.append(e.id) } }
        }
    }

    private func toggle(_ id: String) {
        if let i = selected.firstIndex(of: id) { selected.remove(at: i) } else { selected.append(id) }
    }
}

struct NewExerciseForm: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var onCreate: (Exercise) -> Void
    @State private var name = ""
    @State private var group: MuscleGroup = .peito
    @State private var equipment = ""
    @State private var timed = false

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nome", text: $name)
                Picker("Grupo muscular", selection: $group) { ForEach(MuscleGroup.allCases) { Text($0.name).tag($0) } }
                TextField("Equipamento (opcional)", text: $equipment)
                Toggle("Feito por tempo (segundos)", isOn: $timed)
            }
            .navigationTitle("Novo exercício")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Criar") { onCreate(store.addCustom(name: name, group: group, equipment: equipment, timed: timed)); dismiss() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

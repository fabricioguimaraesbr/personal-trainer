import SwiftUI
import Charts

struct LibraryView: View {
    @Environment(AppStore.self) private var store
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(MuscleGroup.allCases) { g in
                    let items = store.allExercises
                        .filter { $0.group == g && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)) }
                        .sorted { ($0.topPick ? 0 : 1, $0.name) < ($1.topPick ? 0 : 1, $1.name) }
                    if !items.isEmpty {
                        Section {
                            ForEach(items) { e in
                                NavigationLink { ExerciseDetail(exercise: e) } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(e.name)
                                            Text(e.equipment).font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        if e.topPick { Image(systemName: "star.fill").font(.caption).foregroundStyle(.yellow) }
                                        if let top = store.lastSets(e.id).map(\.weight).max() {
                                            Text("\(Fmt.kg(top)) kg").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                            .listRowBackground(Color.white.opacity(0.07))
                        } header: { Label(g.name, systemImage: g.symbol) }
                    }
                }
            }
            .crystalList()
            .searchable(text: $query, prompt: "Buscar exercício")
            .navigationTitle("Exercícios")
        }
    }
}

struct ExerciseDetail: View {
    @Environment(AppStore.self) private var store
    let exercise: Exercise

    var body: some View {
        let hist = store.history(exercise.id)
        List {
            Section {
                LabeledContent("Grupo", value: exercise.group.name)
                if !exercise.secondary.isEmpty {
                    LabeledContent("Também trabalha", value: exercise.secondary.map(\.name).joined(separator: ", "))
                }
                LabeledContent("Equipamento", value: exercise.equipment)
                if exercise.topPick { Label("Entre os mais eficientes do grupo", systemImage: "star.fill").foregroundStyle(.yellow) }
            }
            .listRowBackground(Color.white.opacity(0.07))
            if let guide = ExerciseGuides.guide(for: exercise.id) {
                Section {
                    ForEach(Array(guide.steps.enumerated()), id: \.offset) { i, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(i + 1)").font(.caption.bold()).frame(width: 24, height: 24)
                                .background(Circle().fill(Theme.accentGradient))
                            Text(step).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Label { Text(guide.mistake) } icon: { Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow) }
                        .font(.subheadline)
                    if let url = ExerciseGuides.videoURL(for: exercise.name) {
                        Link(destination: url) { Label("Ver vídeos da execução", systemImage: "play.rectangle.fill") }
                    }
                } header: { Text("Como fazer") } footer: {
                    if !exercise.tip.isEmpty { Text("Dica: " + exercise.tip) }
                }
                .listRowBackground(Color.white.opacity(0.07))
            } else if !exercise.tip.isEmpty {
                Section("Execução") { Text(exercise.tip) }
                    .listRowBackground(Color.white.opacity(0.07))
            }

            if hist.isEmpty {
                Section("Evolução") { Text("Ainda sem registros. Faça um treino com este exercício para ver o gráfico.").foregroundStyle(.secondary) }
                    .listRowBackground(Color.white.opacity(0.07))
            } else {
                Section {
                    Chart {
                        ForEach(Array(hist.enumerated()), id: \.offset) { _, h in
                            LineMark(x: .value("Data", h.date), y: .value("Carga", h.best.weight))
                                .foregroundStyle(Theme.lilac).interpolationMethod(.monotone).lineStyle(StrokeStyle(lineWidth: 3))
                            AreaMark(x: .value("Data", h.date), y: .value("Carga", h.best.weight))
                                .foregroundStyle(LinearGradient(colors: [Theme.violet.opacity(0.45), .clear], startPoint: .top, endPoint: .bottom))
                                .interpolationMethod(.monotone)
                            PointMark(x: .value("Data", h.date), y: .value("Carga", h.best.weight)).foregroundStyle(.white)
                        }
                    }
                    .chartYAxisLabel("kg")
                    .frame(height: 200)
                    let pr = hist.map { $0.best }.max { exercise.isTimed ? $0.reps < $1.reps : $0.weight < $1.weight }
                    let est = hist.map { $0.best.estimated1RM }.max() ?? 0
                    HStack {
                        stat(pr.map { Fmt.set($0, timed: exercise.isTimed) } ?? "—", "recorde")
                        Spacer()
                        stat("\(Fmt.kg(est.rounded())) kg", "1RM estimado")
                        Spacer()
                        stat("\(hist.count)", "treinos")
                    }
                } header: { Text("Evolução da carga") }
                .listRowBackground(Color.white.opacity(0.07))

                Section("Registros") {
                    ForEach(Array(hist.reversed().enumerated()), id: \.offset) { _, h in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(h.date, format: .dateTime.day().month(.abbreviated).year()).font(.subheadline.weight(.semibold))
                            Text(h.sets.map { Fmt.set($0, timed: exercise.isTimed) }.joined(separator: "   "))
                                .font(.footnote.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                }
                .listRowBackground(Color.white.opacity(0.07))
            }
        }
        .crystalList()
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func stat(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading) {
            Text(v).font(.subheadline.weight(.bold).monospacedDigit())
            Text(l).font(.caption2).foregroundStyle(.secondary)
        }
    }
}

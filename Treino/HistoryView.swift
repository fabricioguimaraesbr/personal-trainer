import SwiftUI
import Charts

struct HistoryView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        NavigationStack {
            List {
                Section {
                    let weekly = store.weeklySets().filter { $0.sets > 0 }
                    if weekly.isEmpty {
                        Text("Sem treinos nos últimos 7 dias.").foregroundStyle(.secondary)
                    } else {
                        WeeklyBars(rows: weekly.map { ($0.group.name, $0.sets) })
                    }
                } header: { Text("Séries por grupo · últimos 7 dias") } footer: {
                    Text("A linha marca 10 séries semanais, uma referência comum para hipertrofia.")
                }
                .listRowBackground(Color.white.opacity(0.07))

                let weekMap = MuscleMapView.intensity(for: store.sessions.filter { $0.start >= Calendar.current.date(byAdding: .day, value: -7, to: Date())! }, lib: store.exercises)
                if !weekMap.isEmpty {
                    Section("Músculos da semana") { MuscleMapView(intensity: weekMap).padding(.vertical, 8) }
                        .listRowBackground(Color.white.opacity(0.07))
                }
                Section("Treinos") {
                    if store.sessions.isEmpty { Text("Nenhum treino registrado ainda.").foregroundStyle(.secondary) }
                    ForEach(store.sortedSessions) { s in
                        NavigationLink { SessionDetail(session: s) } label: { SessionRow(session: s) }
                    }
                    .onDelete { idx in idx.map { store.sortedSessions[$0] }.forEach(store.delete(session:)) }
                    .listRowBackground(Color.white.opacity(0.07))
                }
            }
            .crystalList()
            .navigationTitle("Histórico")
        }
    }
}

struct SessionRow: View {
    let session: WorkoutSession
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(session.routineName).font(.headline).lineLimit(1)
                Spacer()
                Image(systemName: session.source == "Apple Watch" ? "applewatch" : "iphone").foregroundStyle(.secondary)
            }
            Text(session.start, format: .dateTime.weekday(.wide).day().month(.abbreviated).hour().minute())
                .font(.caption).foregroundStyle(.secondary)
            Text("\(session.totalSets) séries · \(Fmt.duration(session.duration)) · \(Int(session.volume)) kg de volume")
                .font(.caption2).foregroundStyle(.tertiary)
        }
    }
}

struct SessionDetail: View {
    @Environment(AppStore.self) private var store
    let session: WorkoutSession
    var body: some View {
        List {
            Section {
                LabeledContent("Duração", value: Fmt.duration(session.duration))
                LabeledContent("Séries", value: "\(session.totalSets)")
                LabeledContent("Volume", value: "\(Int(session.volume)) kg")
                if let hr = session.avgHeartRate { LabeledContent("Frequência média", value: "\(Int(hr)) bpm") }
                if let c = session.calories { LabeledContent("Calorias ativas", value: "\(Int(c)) kcal") }
                LabeledContent("Registrado no", value: session.source)
            }
            .listRowBackground(Color.white.opacity(0.07))
            Section("Músculos mais ativados") {
                let map = MuscleMapView.intensity(for: [session], lib: store.exercises)
                MuscleMapView(intensity: map).padding(.vertical, 8)
                MuscleBars(intensity: map)
            }
            .listRowBackground(Color.white.opacity(0.07))
            ForEach(session.exercises) { log in
                Section(store.exercises[log.exerciseID]?.name ?? log.exerciseID) {
                    ForEach(Array(log.sets.enumerated()), id: \.offset) { i, s in
                        HStack {
                            Text("Série \(i + 1)").foregroundStyle(.secondary)
                            Spacer()
                            Text(Fmt.set(s, timed: store.exercises[log.exerciseID]?.isTimed == true)).monospacedDigit()
                        }
                    }
                }
                .listRowBackground(Color.white.opacity(0.07))
            }
        }
        .crystalList()
        .navigationTitle(session.routineName)
        .navigationBarTitleDisplayMode(.inline)
    }
}


/// Barras horizontais de séries por grupo: nome em cima, barra escura com brilho na borda e marca de 10 séries.
struct WeeklyBars: View {
    let rows: [(String, Int)]
    private let target = 10

    var body: some View {
        let top = max(rows.map { $0.1 }.max() ?? 1, target + 2)
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(row.0).font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("\(row.1) séries").font(.subheadline.monospacedDigit()).foregroundStyle(Theme.soft)
                    }
                    GeometryReader { geo in
                        let w = geo.size.width
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.06))
                            Capsule()
                                .fill(LinearGradient(colors: [Theme.violet.opacity(0.55), Color(red: 0.35, green: 0.18, blue: 0.75).opacity(0.75)],
                                                     startPoint: .leading, endPoint: .trailing))
                                .overlay(Capsule().strokeBorder(Theme.lilac.opacity(0.9), lineWidth: 1))
                                .shadow(color: Theme.violet.opacity(0.8), radius: 6)
                                .frame(width: max(12, w * CGFloat(row.1) / CGFloat(top)))
                            Rectangle().fill(Color.white.opacity(0.55))
                                .frame(width: 1.5, height: 18)
                                .offset(x: w * CGFloat(target) / CGFloat(top))
                        }
                    }
                    .frame(height: 12)
                }
            }
        }
        .padding(.vertical, 6)
    }
}

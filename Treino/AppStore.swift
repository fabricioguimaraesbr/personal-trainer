import Foundation
import Observation

/// Dados do iPhone (fonte principal). Salva em JSON e manda um resumo para o relógio a cada mudança.
@Observable
final class AppStore {
    private struct DataFile: Codable {
        var routines: [Routine]
        var sessions: [WorkoutSession]
        var custom: [Exercise]
    }

    var routines: [Routine] = []
    var sessions: [WorkoutSession] = []
    var custom: [Exercise] = []

    private let fileName = "treino.json"

    init() {
        if let f = JSONFile.load(DataFile.self, fileName) {
            routines = f.routines; sessions = f.sessions; custom = f.custom
            // Prancha e outros por tempo salvos antes valiam "reps": passa para segundos.
            let lib = exercises
            for r in routines.indices {
                for i in routines[r].items.indices where lib[routines[r].items[i].exerciseID]?.isTimed == true && routines[r].items[i].repsMax < 20 {
                    routines[r].items[i].repsMin = 30; routines[r].items[i].repsMax = 60
                }
            }
        } else {
            routines = Array(ExerciseLibrary.templates.prefix(3)).map { var r = $0; r.id = UUID(); return r }
        }
        Sync.shared.payloadProvider = { [weak self] in self?.payload() ?? WatchPayload(routines: [], exercises: [], lastSets: [:]) }
        Sync.shared.onSession = { [weak self] s in self?.add(session: s) }

        let live = ActiveWorkout.shared
        live.exercisesProvider = { [weak self] in self?.exercises ?? ExerciseLibrary.byID }
        live.lastSetsProvider = { [weak self] r in self?.lastSetsMap(for: [r]) ?? [:] }
        live.onRemoteEnd = { [weak self] l in
            // Encerrado no relógio: guarda já; frequência e calorias chegam logo depois e completam o registro.
            guard l.saved else { return }
            self?.add(session: WorkoutSession(id: l.id, routineID: l.routine.id, routineName: l.routine.name, start: l.start,
                                              end: Date(), exercises: l.logs.filter { !$0.sets.isEmpty }, source: "Apple Watch"))
        }
        live.restore()
    }

    /// Começa um treino aqui e abre o mesmo treino no relógio.
    func startWorkout(_ r: Routine) {
        ActiveWorkout.shared.begin(r)
        WatchLauncher.launch()
    }

    // MARK: leitura

    var exercises: [String: Exercise] {
        var d = ExerciseLibrary.byID
        for e in custom { d[e.id] = e }
        return d
    }
    var allExercises: [Exercise] { ExerciseLibrary.all + custom }

    var sortedSessions: [WorkoutSession] { sessions.sorted { $0.start > $1.start } }

    func lastSets(_ exerciseID: String) -> [LoggedSet] {
        for s in sortedSessions {
            if let log = s.exercises.first(where: { $0.exerciseID == exerciseID && !$0.sets.isEmpty }) { return log.sets }
        }
        return []
    }

    func lastSetsMap(for routines: [Routine]) -> [String: [LoggedSet]] {
        var map: [String: [LoggedSet]] = [:]
        for id in Set(routines.flatMap { $0.items.map(\.exerciseID) }) {
            let l = lastSets(id)
            if !l.isEmpty { map[id] = l }
        }
        return map
    }

    /// Melhor série de cada treino em que o exercício apareceu (para o gráfico).
    func history(_ exerciseID: String) -> [(date: Date, best: LoggedSet, sets: [LoggedSet])] {
        sessions.sorted { $0.start < $1.start }.compactMap { s in
            guard let log = s.exercises.first(where: { $0.exerciseID == exerciseID }),
                  let best = log.sets.max(by: { $0.estimated1RM < $1.estimated1RM }) else { return nil }
            return (s.start, best, log.sets)
        }
    }

    /// Séries por grupo muscular nos últimos 7 dias (conta o grupo principal de cada exercício).
    func weeklySets() -> [(group: MuscleGroup, sets: Int)] {
        let since = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        var count: [MuscleGroup: Int] = [:]
        let lib = exercises
        for s in sessions where s.start >= since {
            for log in s.exercises { if let g = lib[log.exerciseID]?.group { count[g, default: 0] += log.sets.count } }
        }
        return MuscleGroup.allCases.map { ($0, count[$0] ?? 0) }
    }

    var sessionsThisWeek: Int {
        let since = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        return sessions.filter { $0.start >= since }.count
    }

    func payload() -> WatchPayload {
        let lib = exercises
        let used = Set(routines.flatMap { $0.items.map(\.exerciseID) })
        return WatchPayload(routines: routines, exercises: used.compactMap { lib[$0] }, lastSets: lastSetsMap(for: routines))
    }

    // MARK: escrita

    func save() {
        JSONFile.save(DataFile(routines: routines, sessions: sessions, custom: custom), fileName)
        Sync.shared.push(payload())
    }

    func upsert(_ r: Routine) {
        if let i = routines.firstIndex(where: { $0.id == r.id }) { routines[i] = r } else { routines.append(r) }
        save()
    }
    func delete(routine r: Routine) { routines.removeAll { $0.id == r.id }; save() }
    func moveRoutines(from: IndexSet, to: Int) { routines.move(fromOffsets: from, toOffset: to); save() }

    func add(session s: WorkoutSession) {
        guard !s.exercises.isEmpty else { return }
        if let i = sessions.firstIndex(where: { $0.id == s.id }) {
            // Mesmo treino registrado nos dois aparelhos: completa com os dados do relógio.
            if sessions[i].avgHeartRate == nil { sessions[i].avgHeartRate = s.avgHeartRate }
            if sessions[i].calories == nil { sessions[i].calories = s.calories }
            if s.source.contains("Watch") && !sessions[i].source.contains("Watch") { sessions[i].source = "iPhone + Apple Watch" }
            save()
            return
        }
        sessions.append(s)
        save()
    }
    func delete(session s: WorkoutSession) { sessions.removeAll { $0.id == s.id }; save() }

    func addCustom(name: String, group: MuscleGroup, equipment: String, timed: Bool = false) -> Exercise {
        let e = Exercise(id: "custom-" + UUID().uuidString.prefix(8).lowercased(), name: name, group: group, equipment: equipment.isEmpty ? "—" : equipment, tip: "", isCustom: true, timed: timed ? true : nil)
        custom.append(e)
        save()
        return e
    }
}

import Foundation
import Observation

/// Estado de um treino em andamento. Usado igual no iPhone e no relógio;
/// cada um só desenha a tela do seu jeito.
@Observable
final class WorkoutEngine {
    private(set) var routine: Routine
    /// Mudou exercícios ou descanso durante o treino (para oferecer salvar no treino).
    private(set) var routineChanged = false
    private let baseExercises: [String: Exercise]
    private var exercisesExtra: [String: Exercise] = [:]
    var exercises: [String: Exercise] { baseExercises.merging(exercisesExtra) { a, _ in a } }
    private(set) var lastSets: [String: [LoggedSet]]
    let start = Date()

    var logs: [ExerciseLog]
    var index = 0
    var weight: Double = 0
    var reps: Int = 10
    var restEnd: Date?
    var restTotal = 0

    init(routine: Routine, exercises: [String: Exercise], lastSets: [String: [LoggedSet]]) {
        self.routine = routine
        self.baseExercises = exercises
        self.lastSets = lastSets
        self.logs = routine.items.map { ExerciseLog(exerciseID: $0.exerciseID) }
        prepareInputs()
    }

    // MARK: leitura

    var isEmpty: Bool { routine.items.isEmpty }
    var current: PlannedExercise { routine.items[index] }
    var currentExercise: Exercise? { exercises[current.exerciseID] }
    var name: String { currentExercise?.name ?? current.exerciseID }
    var doneSets: [LoggedSet] { logs[index].sets }
    var setNumber: Int { doneSets.count + 1 }
    var exerciseDone: Bool { doneSets.count >= current.sets }
    var allDone: Bool { routine.items.indices.allSatisfy { logs[$0].sets.count >= routine.items[$0].sets } }
    var last: [LoggedSet] { lastSets[current.exerciseID] ?? [] }
    var totalSetsDone: Int { logs.reduce(0) { $0 + $1.sets.count } }
    var totalSetsPlanned: Int { routine.items.reduce(0) { $0 + $1.sets } }
    var progress: Double { totalSetsPlanned == 0 ? 0 : Double(totalSetsDone) / Double(totalSetsPlanned) }

    func restRemaining(at now: Date = Date()) -> Int {
        guard let end = restEnd else { return 0 }
        return max(0, Int(end.timeIntervalSince(now).rounded(.up)))
    }

    /// O que foi feito na mesma série da última vez (ex.: "60 kg × 10").
    var lastForThisSet: LoggedSet? {
        let i = doneSets.count
        return i < last.count ? last[i] : last.last
    }

    var isProgression: Bool {
        guard let top = last.map(\.weight).max() else { return false }
        return doneSets.isEmpty && weight > top
    }

    // MARK: ações

    /// Preenche carga e repetições com base na série anterior ou no último treino.
    func prepareInputs() {
        guard !isEmpty else { return }
        if let prev = doneSets.last {
            weight = prev.weight
            reps = lastForThisSet?.reps ?? prev.reps
            return
        }
        weight = suggestedWeight(last: last, plan: current) ?? 0
        if let l = lastForThisSet, weight <= l.weight { reps = l.reps } else { reps = current.repsMin }
    }

    /// Marca a série. Devolve `true` se começou um descanso.
    @discardableResult
    func completeSet() -> Bool {
        guard !isEmpty else { return false }
        logs[index].sets.append(LoggedSet(weight: weight, reps: reps))
        let rest = current.restSeconds
        if exerciseDone {
            if let next = nextIncomplete(after: index) {
                index = next
                prepareInputs()
            } else {
                restEnd = nil
                return false
            }
        } else {
            reps = lastForThisSet?.reps ?? reps
        }
        startRest(rest)
        return true
    }

    func startRest(_ s: Int) {
        restTotal = s
        restEnd = Date().addingTimeInterval(TimeInterval(s))
    }
    func addRest(_ s: Int) {
        guard let end = restEnd else { return }
        restEnd = end.addingTimeInterval(TimeInterval(s))
        restTotal += s
    }
    func skipRest() { restEnd = nil }

    func undoLastSet() {
        if !doneSets.isEmpty { logs[index].sets.removeLast() }
        else if let prev = routine.items.indices.last(where: { $0 < index && !logs[$0].sets.isEmpty }) {
            index = prev
            logs[index].sets.removeLast()
        }
        restEnd = nil
        prepareInputs()
    }

    func go(to i: Int) {
        guard routine.items.indices.contains(i) else { return }
        index = i
        restEnd = nil
        prepareInputs()
    }

    /// Adiciona exercícios extras ao treino em andamento.
    func add(_ items: [PlannedExercise], exercises extra: [String: Exercise] = [:], lastSets extraLast: [String: [LoggedSet]] = [:]) {
        guard !items.isEmpty else { return }
        for (k, v) in extra { exercisesExtra[k] = v }
        for (k, v) in extraLast where lastSets[k] == nil { lastSets[k] = v }
        let wasDone = allDone
        routine.items += items
        logs += items.map { ExerciseLog(exerciseID: $0.exerciseID) }
        routineChanged = true
        if wasDone || exerciseDone { go(to: routine.items.count - items.count) }
    }

    /// Ajusta o descanso do exercício atual (vale para as próximas séries).
    func setRest(_ seconds: Int) {
        guard !isEmpty else { return }
        routine.items[index].restSeconds = min(600, max(15, seconds))
        routineChanged = true
    }

    func addSetToCurrent() {
        // permite uma série extra além do planejado
        logs[index].sets.append(LoggedSet(weight: weight, reps: reps))
        startRest(current.restSeconds)
    }

    private func nextIncomplete(after i: Int) -> Int? {
        let order = Array(routine.items.indices.dropFirst(i + 1)) + Array(routine.items.indices.prefix(i))
        return order.first { logs[$0].sets.count < routine.items[$0].sets }
    }

    func session(source: String, avgHeartRate: Double? = nil, calories: Double? = nil) -> WorkoutSession {
        WorkoutSession(routineID: routine.id, routineName: routine.name, start: start, end: Date(),
                       exercises: logs.filter { !$0.sets.isEmpty }, avgHeartRate: avgHeartRate, calories: calories, source: source)
    }
}

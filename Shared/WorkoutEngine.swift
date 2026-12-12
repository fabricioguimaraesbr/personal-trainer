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
    private(set) var start = Date()
    /// Identifica o treino entre iPhone e relógio.
    private(set) var liveID = UUID()
    private(set) var updatedAt = Date()
    /// Chamado a cada ação que o outro aparelho precisa ver.
    var onChange: (() -> Void)?

    var logs: [ExerciseLog]
    var index = 0
    var weight: Double = 0
    var reps: Int = 10
    var restEnd: Date?
    var restTotal = 0
    /// Início da série por tempo que está rodando.
    private(set) var workStart: Date?

    init(routine: Routine, exercises: [String: Exercise], lastSets: [String: [LoggedSet]]) {
        self.routine = routine
        self.baseExercises = exercises
        self.lastSets = lastSets
        self.logs = routine.items.map { ExerciseLog(exerciseID: $0.exerciseID) }
        prepareInputs()
    }

    /// Recria um treino em andamento (vindo do disco ou do outro aparelho).
    init(live l: LiveWorkout, exercises: [String: Exercise], lastSets: [String: [LoggedSet]]) {
        self.routine = l.routine
        self.baseExercises = exercises
        self.lastSets = lastSets
        self.logs = l.logs
        self.start = l.start
        self.liveID = l.id
        self.updatedAt = l.updatedAt
        self.index = min(max(0, l.index), max(0, l.routine.items.count - 1))
        self.restEnd = l.restEnd
        self.restTotal = l.restTotal
        self.workStart = l.workStart
        prepareInputs()
    }

    func snapshot(origin: String) -> LiveWorkout {
        LiveWorkout(id: liveID, routine: routine, logs: logs, index: index, restEnd: restEnd, restTotal: restTotal,
                    workStart: workStart, start: start, extra: Array(exercisesExtra.values), updatedAt: updatedAt, origin: origin)
    }

    /// Aplica o que veio do outro aparelho, sem mexer na carga/reps que está sendo ajustada aqui.
    func apply(_ l: LiveWorkout) {
        let oldIndex = index, oldCount = logs.indices.contains(index) ? logs[index].sets.count : -1
        for x in l.extra where baseExercises[x.id] == nil { exercisesExtra[x.id] = x }
        routine = l.routine
        logs = l.logs
        index = min(max(0, l.index), max(0, l.routine.items.count - 1))
        restEnd = l.restEnd
        restTotal = l.restTotal
        workStart = l.workStart
        updatedAt = l.updatedAt
        if index != oldIndex || (logs.indices.contains(index) ? logs[index].sets.count : -1) != oldCount { prepareInputs() }
    }

    private func changed() {
        updatedAt = Date()
        onChange?()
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
    var isTimed: Bool { currentExercise?.isTimed ?? false }
    /// Segundos a cumprir na série por tempo (o valor de "reps").
    var workTarget: Int { max(5, reps) }
    func workElapsed(at now: Date = Date()) -> Int {
        guard let s = workStart else { return 0 }
        return max(0, Int(now.timeIntervalSince(s)))
    }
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
        if isTimed { reps = lastForThisSet.map { max($0.reps, current.repsMin) } ?? current.repsMax; return }
        if let l = lastForThisSet, weight <= l.weight { reps = l.reps } else { reps = current.repsMin }
    }

    // MARK: série por tempo

    /// Começa a contar a série (prancha…). Encerra o descanso, se houver.
    func startWork() {
        guard !isEmpty, workStart == nil else { return }
        restEnd = nil
        workStart = Date()
        changed()
    }

    /// Para a contagem, registra os segundos feitos e já começa o descanso.
    @discardableResult
    func stopWork(at end: Date = Date()) -> Bool {
        guard let s = workStart else { return false }
        let target = workTarget, i = index
        workStart = nil
        reps = max(1, min(Int(end.timeIntervalSince(s).rounded()), target))
        let started = completeSet()
        if index == i { reps = target }   // mesma meta para a próxima série
        return started
    }

    func cancelWork() {
        guard workStart != nil else { return }
        workStart = nil
        changed()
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
                changed()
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
        changed()
    }
    func addRest(_ s: Int) {
        guard let end = restEnd else { return }
        restEnd = end.addingTimeInterval(TimeInterval(s))
        restTotal += s
        changed()
    }
    func skipRest() {
        guard restEnd != nil else { return }
        restEnd = nil
        changed()
    }

    func undoLastSet() {
        if !doneSets.isEmpty { logs[index].sets.removeLast() }
        else if let prev = routine.items.indices.last(where: { $0 < index && !logs[$0].sets.isEmpty }) {
            index = prev
            logs[index].sets.removeLast()
        }
        restEnd = nil
        prepareInputs()
        changed()
    }

    func go(to i: Int) {
        guard routine.items.indices.contains(i) else { return }
        index = i
        restEnd = nil
        workStart = nil
        prepareInputs()
        changed()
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
        if wasDone || exerciseDone { go(to: routine.items.count - items.count) } else { changed() }
    }

    /// Ajusta o descanso do exercício atual (vale para as próximas séries).
    func setRest(_ seconds: Int) {
        guard !isEmpty else { return }
        routine.items[index].restSeconds = min(600, max(15, seconds))
        routineChanged = true
        changed()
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
        WorkoutSession(id: liveID, routineID: routine.id, routineName: routine.name, start: start, end: Date(),
                       exercises: logs.filter { !$0.sets.isEmpty }, avgHeartRate: avgHeartRate, calories: calories, source: source)
    }
}

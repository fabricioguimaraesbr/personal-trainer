import Foundation
import Observation

/// Retrato do treino em andamento, trocado entre iPhone e relógio a cada ação
/// (série marcada, descanso, troca de exercício…). Quem tiver o `updatedAt` mais novo vale.
struct LiveWorkout: Codable {
    var id: UUID
    var routine: Routine
    var logs: [ExerciseLog]
    var index: Int
    var restEnd: Date?
    var restTotal: Int
    /// Série por tempo em andamento (prancha…).
    var workStart: Date? = nil
    var start: Date
    var extra: [Exercise] = []
    var updatedAt = Date()
    /// Encerrado (salvo ou descartado) em algum dos aparelhos.
    var ended = false
    var saved = false
    var origin: String
}

/// Treino em andamento no aparelho. Fica fora das telas: sair do app, trocar de tela ou
/// o sistema reabrir o app não perde o treino (ele também fica salvo em disco).
@Observable
final class ActiveWorkout {
    static let shared = ActiveWorkout()

    private(set) var engine: WorkoutEngine?

    /// Exercícios e últimas cargas conhecidos neste aparelho.
    var exercisesProvider: () -> [String: Exercise] = { ExerciseLibrary.byID }
    var lastSetsProvider: (Routine) -> [String: [LoggedSet]] = { _ in [:] }
    /// O outro aparelho encerrou o treino.
    var onRemoteEnd: ((LiveWorkout) -> Void)?
    /// Começou um treino vindo do outro aparelho.
    var onRemoteStart: (() -> Void)?

    #if os(watchOS)
    private let origin = "Apple Watch"
    #else
    private let origin = "iPhone"
    #endif
    private let fileName = "live.json"
    private var endedIDs: [UUID] = []

    private init() {
        Sync.shared.onLive = { [weak self] l in self?.receive(l) }
    }

    /// Recupera o treino salvo em disco (app reaberto pelo sistema).
    func restore() {
        guard engine == nil, let l = JSONFile.load(LiveWorkout.self, fileName), !l.ended,
              Date().timeIntervalSince(l.start) < 6 * 3600 else { return }
        attach(l)
    }

    // MARK: ações locais

    func begin(_ routine: Routine) {
        if engine != nil { return }
        let e = WorkoutEngine(routine: routine, exercises: exercisesProvider(), lastSets: lastSetsProvider(routine))
        hook(e)
        engine = e
        publish(e.snapshot(origin: origin))
    }

    /// Encerra aqui e avisa o outro aparelho.
    func finish(saved: Bool) {
        guard let e = engine else { return }
        var l = e.snapshot(origin: origin)
        l.ended = true; l.saved = saved
        endedIDs.append(l.id)
        engine = nil
        publish(l)
    }

    // MARK: sincronização

    private func hook(_ e: WorkoutEngine) {
        e.onChange = { [weak self, weak e] in
            guard let self, let e else { return }
            self.publish(e.snapshot(origin: self.origin))
        }
    }

    private func publish(_ l: LiveWorkout) {
        JSONFile.save(l, fileName)
        Sync.shared.sendLive(l)
    }

    private func attach(_ l: LiveWorkout) {
        var lib = exercisesProvider()
        for x in l.extra where lib[x.id] == nil { lib[x.id] = x }
        let e = WorkoutEngine(live: l, exercises: lib, lastSets: lastSetsProvider(l.routine))
        hook(e)
        engine = e
    }

    private func receive(_ l: LiveWorkout) {
        if endedIDs.contains(l.id) { return }
        if l.ended {
            endedIDs.append(l.id)
            // Deixa registrado aqui também, para nenhum dos dois reabrir esse treino depois.
            if engine == nil || engine?.liveID == l.id { publish(l) }
            guard engine?.liveID == l.id else { return }
            engine = nil
            onRemoteEnd?(l)
            return
        }
        if let e = engine {
            if e.liveID == l.id {
                if l.updatedAt > e.updatedAt { e.apply(l); JSONFile.save(l, fileName) }
            } else if l.start > e.start {
                // Começou outro treino no outro aparelho: segue o mais recente.
                attach(l); JSONFile.save(l, fileName); onRemoteStart?()
            }
            return
        }
        guard Date().timeIntervalSince(l.updatedAt) < 3 * 3600 else { return }
        attach(l)
        JSONFile.save(l, fileName)
        onRemoteStart?()
    }
}

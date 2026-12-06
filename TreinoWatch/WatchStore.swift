import Foundation
import Observation

/// Cópia local, no relógio, dos treinos e das últimas cargas que vêm do iPhone.
/// Funciona sem o iPhone por perto: os treinos feitos aqui ficam na fila e sobem quando conectar.
@Observable
final class WatchStore {
    private(set) var routines: [Routine] = []
    private(set) var exercises: [String: Exercise] = [:]
    private(set) var lastSets: [String: [LoggedSet]] = [:]
    private(set) var syncedAt: Date?

    private let fileName = "watch.json"

    init() {
        if let p = JSONFile.load(WatchPayload.self, fileName) { apply(p, save: false) }
        Sync.shared.onPayload = { [weak self] p in self?.apply(p, save: true) }
    }

    private func apply(_ p: WatchPayload, save: Bool) {
        routines = p.routines
        exercises = Dictionary(p.exercises.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        // Mantém registros locais mais novos que ainda não chegaram ao iPhone.
        var merged = p.lastSets
        for (id, local) in lastSets {
            let localDate = local.first?.date ?? .distantPast
            let remoteDate = merged[id]?.first?.date ?? .distantPast
            if localDate > remoteDate { merged[id] = local }
        }
        lastSets = merged
        syncedAt = p.sentAt
        if save { persist() }
    }

    private func persist() {
        JSONFile.save(WatchPayload(routines: routines, exercises: Array(exercises.values), lastSets: lastSets, sentAt: syncedAt ?? Date()), fileName)
    }

    func record(_ s: WorkoutSession) {
        for log in s.exercises where !log.sets.isEmpty { lastSets[log.exerciseID] = log.sets }
        persist()
        Sync.shared.send(s)
    }

    func refresh() { Sync.shared.requestPayload() }
}

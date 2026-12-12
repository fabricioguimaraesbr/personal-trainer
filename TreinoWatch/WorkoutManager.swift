import Foundation
import HealthKit
import Observation

/// Sessão de musculação no HealthKit: mantém o app ativo no pulso durante o treino,
/// mede frequência cardíaca e calorias e salva o treino no app Saúde (anéis de atividade).
/// Se o HealthKit não estiver disponível, o app segue funcionando sem esses dados.
@Observable
final class WorkoutManager: NSObject, HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate {
    static let shared = WorkoutManager()

    var heartRate: Double = 0
    var calories: Double = 0
    var running = false

    private let health = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?
    private var starting = false

    func requestAuthorization() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else { return false }
        let share: Set<HKSampleType> = [HKObjectType.workoutType()]
        var read: Set<HKObjectType> = [HKObjectType.workoutType()]
        if let hr = HKQuantityType.quantityType(forIdentifier: .heartRate) { read.insert(hr) }
        if let kcal = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) { read.insert(kcal) }
        do {
            try await health.requestAuthorization(toShare: share, read: read)
            return true
        } catch {
            return false
        }
    }

    func start() async {
        guard HKHealthStore.isHealthDataAvailable(), session == nil, !starting else { return }
        starting = true
        defer { starting = false }
        _ = await requestAuthorization()
        let config = HKWorkoutConfiguration()
        config.activityType = .traditionalStrengthTraining
        config.locationType = .indoor
        do {
            let s = try HKWorkoutSession(healthStore: health, configuration: config)
            let b = s.associatedWorkoutBuilder()
            b.dataSource = HKLiveWorkoutDataSource(healthStore: health, workoutConfiguration: config)
            s.delegate = self
            b.delegate = self
            session = s; builder = b
            let now = Date()
            s.startActivity(with: now)
            try await b.beginCollection(at: now)
            await MainActor.run { self.running = true }
        } catch {
            session = nil; builder = nil
        }
    }

    /// O sistema reabriu o app com um treino ainda rodando: retoma a sessão em vez de criar outra.
    func recover() async {
        guard session == nil, let s = try? await health.recoverActiveWorkoutSession() else { return }
        let b = s.associatedWorkoutBuilder()
        s.delegate = self
        b.delegate = self
        session = s; builder = b
        await MainActor.run { self.running = true }
    }

    /// Encerra e devolve (frequência média, calorias). Salva no Saúde quando `save` for verdadeiro.
    func end(save: Bool) async -> (Double?, Double?) {
        guard let s = session, let b = builder else { return (nil, nil) }
        s.end()
        var avg: Double?
        var kcal: Double?
        do {
            try await b.endCollection(at: Date())
            if let hr = HKQuantityType.quantityType(forIdentifier: .heartRate),
               let q = b.statistics(for: hr)?.averageQuantity() {
                avg = q.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
            }
            if let e = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned),
               let q = b.statistics(for: e)?.sumQuantity() {
                kcal = q.doubleValue(for: .kilocalorie())
            }
            if save { _ = try await b.finishWorkout() } else { b.discardWorkout() }
        } catch {}
        session = nil; builder = nil
        await MainActor.run { self.running = false; self.heartRate = 0; self.calories = 0 }
        return (avg, kcal)
    }

    // MARK: delegates

    func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState, from fromState: HKWorkoutSessionState, date: Date) {}
    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {}
    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        for type in collectedTypes {
            guard let q = type as? HKQuantityType, let stats = workoutBuilder.statistics(for: q) else { continue }
            if q == HKQuantityType.quantityType(forIdentifier: .heartRate) {
                let v = stats.mostRecentQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute())) ?? 0
                DispatchQueue.main.async { self.heartRate = v }
            } else if q == HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) {
                let v = stats.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0
                DispatchQueue.main.async { self.calories = v }
            }
        }
    }
}

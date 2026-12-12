import Foundation
import HealthKit
import WatchConnectivity

/// Abre o app no relógio quando o treino começa no iPhone (mesmo com o app do relógio fechado).
enum WatchLauncher {
    private static let health = HKHealthStore()

    static func launch() {
        guard HKHealthStore.isHealthDataAvailable(), WCSession.isSupported(),
              WCSession.default.isPaired, WCSession.default.isWatchAppInstalled else { return }
        let config = HKWorkoutConfiguration()
        config.activityType = .traditionalStrengthTraining
        config.locationType = .indoor
        health.startWatchApp(with: config) { _, _ in }
    }
}

import SwiftUI
import WatchKit
import HealthKit

/// Recebe do sistema os pedidos de "abrir para treinar" (vindos do iPhone) e de recuperar um treino em andamento.
final class WatchAppDelegate: NSObject, WKApplicationDelegate {
    func applicationDidFinishLaunching() {
        Sync.shared.activate()
    }

    /// O iPhone começou um treino e abriu o app aqui.
    func handle(_ workoutConfiguration: HKWorkoutConfiguration) {
        Task { await WorkoutManager.shared.start() }
    }

    /// O app foi reaberto pelo sistema com o treino ainda rodando.
    func handleActiveWorkoutRecovery() {
        ActiveWorkout.shared.restore()
        Task { await WorkoutManager.shared.recover() }
    }
}

@main
struct TreinoWatchApp: App {
    @WKApplicationDelegateAdaptor(WatchAppDelegate.self) private var delegate
    @State private var store = WatchStore()
    @State private var workout = WorkoutManager.shared
    @State private var active = ActiveWorkout.shared

    init() {
        Sync.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            WatchRoot()
                .environment(store)
                .environment(workout)
                .environment(active)
                .tint(Theme.lilac)
        }
    }
}

/// Mostra o treino em andamento enquanto ele existir; só volta para a lista quando você encerrar.
struct WatchRoot: View {
    @Environment(WatchStore.self) private var store
    @Environment(WorkoutManager.self) private var workout
    @Environment(ActiveWorkout.self) private var active
    @State private var summary: WorkoutSession?

    var body: some View {
        Group {
            if let s = summary {
                SummaryView(session: s) { summary = nil }
            } else if let e = active.engine {
                WatchWorkoutView(engine: e) { s in summary = s }
            } else {
                RoutineListView()
            }
        }
        .onAppear(perform: setup)
        .task(id: active.engine?.liveID) {
            // Treino ativo: garante a sessão de exercício (mantém o app aberto no pulso e mede os batimentos).
            guard active.engine != nil, !workout.running else { return }
            await workout.recover()
            if !workout.running { await workout.start() }
        }
    }

    private func setup() {
        let store = self.store, workout = self.workout
        active.exercisesProvider = { store.exercises }
        active.lastSetsProvider = { _ in store.lastSets }
        active.onRemoteEnd = { l in
            // Encerrado no iPhone: fecha a sessão daqui e manda frequência e calorias junto.
            WKInterfaceDevice.current().play(.success)
            Task {
                let (hr, kcal) = await workout.end(save: l.saved)
                guard l.saved else { return }
                let s = WorkoutSession(id: l.id, routineID: l.routine.id, routineName: l.routine.name, start: l.start, end: Date(),
                                       exercises: l.logs.filter { !$0.sets.isEmpty }, avgHeartRate: hr, calories: kcal,
                                       source: "iPhone + Apple Watch")
                await MainActor.run { if !s.exercises.isEmpty { store.record(s) } }
            }
        }
        active.onRemoteStart = { WKInterfaceDevice.current().play(.start) }
        active.restore()
    }
}

struct RoutineListView: View {
    @Environment(WatchStore.self) private var store
    @Environment(ActiveWorkout.self) private var active

    var body: some View {
        NavigationStack {
            List {
                if store.routines.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Image(systemName: "iphone.and.arrow.forward").font(.title3).foregroundStyle(Theme.lilac)
                        Text("Abra o app Treino no iPhone para mandar seus treinos para cá.").font(.footnote)
                        Button("Tentar de novo") { store.refresh() }.font(.footnote)
                    }
                }
                ForEach(store.routines) { r in
                    Button { active.begin(r) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(r.name).font(.headline).lineLimit(2)
                            Text("\(r.items.count) exercícios · \(r.items.reduce(0) { $0 + $1.sets }) séries")
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.violet.opacity(0.28)))
                    .disabled(r.items.isEmpty)
                }
            }
            .navigationTitle("Treinos")
            .containerBackground(Theme.base.gradient, for: .navigation)
            .refreshable { store.refresh() }
        }
        .onAppear { store.refresh() }
    }
}

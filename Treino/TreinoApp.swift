import SwiftUI
import UserNotifications

@main
struct TreinoApp: App {
    @State private var store = AppStore()

    init() {
        Sync.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .tint(Theme.lilac)
                .preferredColorScheme(.dark)
                .onAppear { store.save() }
        }
    }
}

struct RootView: View {
    @State private var active = ActiveWorkout.shared
    var body: some View {
        let live = Binding(get: { active.engine != nil }, set: { _ in })
        TabView {
            RoutinesView()
                .tabItem { Label("Treinos", systemImage: "list.bullet.rectangle") }
            LibraryView()
                .tabItem { Label("Exercícios", systemImage: "dumbbell") }
            HistoryView()
                .tabItem { Label("Histórico", systemImage: "chart.bar.xaxis") }
        }
        // Treino em andamento (começado aqui ou no relógio) abre por cima de tudo.
        .fullScreenCover(isPresented: live) { PhoneWorkoutView() }
    }
}

/// Avisa quando o descanso acaba com o iPhone bloqueado.
enum RestNotifier {
    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }
    static func schedule(in seconds: Int, next: String) {
        cancel()
        guard seconds > 0 else { return }
        let c = UNMutableNotificationContent()
        c.title = "Descanso acabou"
        c.body = next
        c.sound = .default
        let req = UNNotificationRequest(identifier: "rest", content: c,
                                        trigger: UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false))
        UNUserNotificationCenter.current().add(req)
    }
    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["rest"])
    }
}

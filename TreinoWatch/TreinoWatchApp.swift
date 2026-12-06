import SwiftUI

@main
struct TreinoWatchApp: App {
    @State private var store = WatchStore()
    @State private var workout = WorkoutManager()

    init() { Sync.shared.activate() }

    var body: some Scene {
        WindowGroup {
            RoutineListView()
                .environment(store)
                .environment(workout)
                .tint(Theme.lilac)
        }
    }
}

struct RoutineListView: View {
    @Environment(WatchStore.self) private var store
    @State private var running: Routine?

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
                    Button { running = r } label: {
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
        .fullScreenCover(item: $running) { r in WatchWorkoutView(routine: r) }
        .onAppear { store.refresh() }
    }
}

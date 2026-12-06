import Foundation

// MARK: - Grupos musculares

enum MuscleGroup: String, Codable, CaseIterable, Identifiable, Hashable {
    case peito, costas, ombros, biceps, triceps, quadriceps, posterior, gluteos, panturrilha, abdomen

    var id: String { rawValue }

    var name: String {
        switch self {
        case .peito: return "Peito"
        case .costas: return "Costas"
        case .ombros: return "Ombros"
        case .biceps: return "Bíceps"
        case .triceps: return "Tríceps"
        case .quadriceps: return "Quadríceps"
        case .posterior: return "Posterior de coxa"
        case .gluteos: return "Glúteos"
        case .panturrilha: return "Panturrilha"
        case .abdomen: return "Abdômen"
        }
    }

    var symbol: String {
        switch self {
        case .peito: return "figure.strengthtraining.traditional"
        case .costas: return "figure.rower"
        case .ombros: return "figure.arms.open"
        case .biceps: return "dumbbell.fill"
        case .triceps: return "dumbbell"
        case .quadriceps: return "figure.step.training"
        case .posterior: return "figure.flexibility"
        case .gluteos: return "figure.cross.training"
        case .panturrilha: return "figure.walk"
        case .abdomen: return "figure.core.training"
        }
    }
}

// MARK: - Exercícios e treinos

struct Exercise: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var group: MuscleGroup
    var secondary: [MuscleGroup] = []
    var equipment: String
    var tip: String
    /// Exercícios composto (multiarticulares) descansam mais por padrão.
    var compound: Bool = false
    /// Marcado entre os mais eficientes do grupo (usados nos treinos prontos).
    var topPick: Bool = false
    var isCustom: Bool = false

    var defaultRest: Int { compound ? 120 : 75 }
}

struct PlannedExercise: Codable, Identifiable, Hashable {
    var id = UUID()
    var exerciseID: String
    var sets: Int = 3
    var repsMin: Int = 8
    var repsMax: Int = 12
    var restSeconds: Int = 90

    var repsLabel: String { repsMin == repsMax ? "\(repsMin)" : "\(repsMin)–\(repsMax)" }
}

struct Routine: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var items: [PlannedExercise] = []
    var note: String = ""

    func groups(in lib: [String: Exercise]) -> [MuscleGroup] {
        var seen: [MuscleGroup] = []
        for it in items { if let g = lib[it.exerciseID]?.group, !seen.contains(g) { seen.append(g) } }
        return seen
    }
}

// MARK: - Registros

struct LoggedSet: Codable, Hashable, Identifiable {
    var id = UUID()
    var weight: Double
    var reps: Int
    var date: Date = Date()

    /// 1RM estimado (fórmula de Epley).
    var estimated1RM: Double { reps <= 1 ? weight : weight * (1 + Double(reps) / 30) }
}

struct ExerciseLog: Codable, Hashable, Identifiable {
    var id = UUID()
    var exerciseID: String
    var sets: [LoggedSet] = []
}

struct WorkoutSession: Codable, Hashable, Identifiable {
    var id = UUID()
    var routineID: UUID?
    var routineName: String
    var start: Date
    var end: Date
    var exercises: [ExerciseLog] = []
    var avgHeartRate: Double?
    var calories: Double?
    var source: String = "iPhone"

    var duration: TimeInterval { end.timeIntervalSince(start) }
    var totalSets: Int { exercises.reduce(0) { $0 + $1.sets.count } }
    var volume: Double { exercises.flatMap(\.sets).reduce(0) { $0 + $1.weight * Double($1.reps) } }
}

// MARK: - Pacote enviado do iPhone para o relógio

struct WatchPayload: Codable {
    var routines: [Routine]
    var exercises: [Exercise]          // só os usados nos treinos
    var lastSets: [String: [LoggedSet]] // última vez de cada exercício
    var sentAt: Date = Date()
}

// MARK: - Formatação

enum Fmt {
    static func kg(_ w: Double) -> String {
        w == w.rounded() ? String(format: "%.0f", w) : String(format: "%.1f", w).replacingOccurrences(of: ".", with: ",")
    }
    static func clock(_ s: Int) -> String { String(format: "%d:%02d", max(0, s) / 60, max(0, s) % 60) }
    static func duration(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        return m >= 60 ? "\(m / 60)h\(String(format: "%02d", m % 60))" : "\(m) min"
    }
}

/// Sugestão de progressão: se bateu o teto de repetições em todas as séries, sobe a carga.
func suggestedWeight(last: [LoggedSet], plan: PlannedExercise) -> Double? {
    guard let top = last.map(\.weight).max(), top > 0 else { return nil }
    let allHit = !last.isEmpty && last.allSatisfy { $0.reps >= plan.repsMax }
    return allHit ? top + (top < 20 ? 1 : 2.5) : top
}

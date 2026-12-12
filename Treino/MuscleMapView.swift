import SwiftUI

/// Mapa do corpo (frente e costas) com os músculos acesos conforme o volume de séries.
/// Ilustração estilizada desenhada em SwiftUI, com sombreamento para dar volume.
struct MuscleMapView: View {
    /// 0...1 por grupo muscular.
    let intensity: [MuscleGroup: Double]

    private static let frontGroups: [MuscleGroup] = [.peito, .abdomen, .biceps, .triceps, .ombros, .quadriceps, .panturrilha, .costas]
    private static let backGroups: [MuscleGroup] = [.costas, .ombros, .triceps, .gluteos, .posterior, .panturrilha, .abdomen]

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            figure(view: "front", groups: Self.frontGroups, label: "Frente")
            figure(view: "back", groups: Self.backGroups, label: "Costas")
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Músculos ativados: " + intensity.filter { $0.value > 0 }.sorted { $0.value > $1.value }.map { $0.key.name }.joined(separator: ", "))
    }

    /// Calcula a intensidade a partir de treinos: 1 por série no grupo principal, 0,5 nos secundários.
    static func intensity(for sessions: [WorkoutSession], lib: [String: Exercise]) -> [MuscleGroup: Double] {
        var raw: [MuscleGroup: Double] = [:]
        for s in sessions {
            for log in s.exercises {
                guard let e = lib[log.exerciseID] else { continue }
                let n = Double(log.sets.count)
                raw[e.group, default: 0] += n
                for g in e.secondary { raw[g, default: 0] += n * 0.5 }
            }
        }
        let top = raw.values.max() ?? 0
        guard top > 0 else { return [:] }
        return raw.mapValues { $0 / top }
    }

    /// Corpo sombreado (imagem) com os músculos ativados tingidos de roxo translúcido por cima.
    private func figure(view: String, groups: [MuscleGroup], label: String) -> some View {
        VStack(spacing: 6) {
            ZStack {
                Image("body_\(view)").resizable().scaledToFit()
                ForEach(groups, id: \.self) { g in
                    let v = intensity[g] ?? 0
                    if v > 0 {
                        MuscleLayer(name: "mask_\(view)_\(g.rawValue)", value: v)
                    }
                }
            }
            .compositingGroup()
            .aspectRatio(100.0 / 220.0, contentMode: .fit)
            Text(label).font(.caption2).foregroundStyle(Theme.soft.opacity(0.7))
        }
        .frame(maxWidth: .infinity)
    }
}

/// Uma máscara de músculo: tinge mantendo o sombreado (multiply) e dá um brilho leve.
private struct MuscleLayer: View {
    let name: String
    let value: Double
    var body: some View {
        ZStack {
            Image(name).resizable().renderingMode(.template).scaledToFit()
                .foregroundStyle(Color(red: 0.80, green: 0.62, blue: 1.0))
                .blendMode(.multiply)
                .opacity(0.45 + 0.55 * value)
            Image(name).resizable().renderingMode(.template).scaledToFit()
                .foregroundStyle(Theme.violet)
                .blendMode(.plusLighter)
                .opacity(0.10 + 0.22 * value)
            Image(name).resizable().renderingMode(.template).scaledToFit()
                .foregroundStyle(Theme.lilac)
                .blur(radius: 6)
                .opacity(0.18 * value)
        }
    }
}

/// Lista de grupos com barra de intensidade, para acompanhar o mapa.
struct MuscleBars: View {
    let intensity: [MuscleGroup: Double]
    private struct Row: Identifiable { let group: MuscleGroup; let value: Double; var id: String { group.id } }
    private var rows: [Row] {
        intensity.filter { $0.value > 0 }.map { Row(group: $0.key, value: $0.value) }.sorted { $0.value > $1.value }
    }
    var body: some View {
        VStack(spacing: 8) {
            ForEach(rows) { row in
                let v = row.value
                HStack(spacing: 10) {
                    Text(row.group.name).font(.subheadline).frame(width: 120, alignment: .leading)
                    GeometryReader { geo in
                        Capsule().fill(.white.opacity(0.1))
                            .overlay(alignment: .leading) { Capsule().fill(Theme.accentGradient).frame(width: geo.size.width * v) }
                    }
                    .frame(height: 8)
                }
            }
        }
    }
}

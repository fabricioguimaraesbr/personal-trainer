import SwiftUI

/// Mapa do corpo (frente e costas) com os músculos acesos conforme o volume de séries.
/// Ilustração estilizada desenhada em SwiftUI, com sombreamento para dar volume.
struct MuscleMapView: View {
    /// 0...1 por grupo muscular.
    let intensity: [MuscleGroup: Double]

    var body: some View {
        HStack(spacing: 18) {
            figure(front: true)
            figure(front: false)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Músculos ativados: " + intensity.filter { $0.value > 0 }.sorted { $0.value > $1.value }.map { $0.key.name }.joined(separator: ", "))
    }

    /// Calcula a intensidade a partir de um treino: 1 por série no grupo principal, 0,5 nos secundários.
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

    // MARK: desenho (sistema de coordenadas 120 × 260)

    private struct Piece {
        let form: Form
        let rect: CGRect
        var angle: Double = 0
        var group: MuscleGroup? = nil
    }

    private static func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x, y: y, width: w, height: h) }

    private static let silhouette: [Piece] = [
        Piece(form: .circle, rect: r(47, 4, 26, 28)),
        Piece(form: .rect(4), rect: r(54, 30, 12, 10)),
        Piece(form: .rect(16), rect: r(35, 37, 50, 72)),
        Piece(form: .rect(12), rect: r(37, 102, 46, 26)),
        Piece(form: .capsule, rect: r(19, 42, 15, 48), angle: 8),
        Piece(form: .capsule, rect: r(86, 42, 15, 48), angle: -8),
        Piece(form: .capsule, rect: r(14, 86, 12, 44), angle: 6),
        Piece(form: .capsule, rect: r(94, 86, 12, 44), angle: -6),
        Piece(form: .capsule, rect: r(37, 122, 22, 68)),
        Piece(form: .capsule, rect: r(61, 122, 22, 68)),
        Piece(form: .capsule, rect: r(39, 186, 18, 64)),
        Piece(form: .capsule, rect: r(63, 186, 18, 64)),
    ]

    private static let shoulders: [Piece] = [
        Piece(form: .ellipse, rect: r(21, 37, 20, 17), group: .ombros),
        Piece(form: .ellipse, rect: r(79, 37, 20, 17), group: .ombros),
    ]

    private static let frontMuscles: [Piece] = shoulders + [
        Piece(form: .rect(9), rect: r(38, 43, 21, 22), group: .peito),
        Piece(form: .rect(9), rect: r(61, 43, 21, 22), group: .peito),
        Piece(form: .capsule, rect: r(21, 54, 11, 28), angle: 8, group: .biceps),
        Piece(form: .capsule, rect: r(88, 54, 11, 28), angle: -8, group: .biceps),
        Piece(form: .rect(7), rect: r(48, 68, 24, 38), group: .abdomen),
        Piece(form: .capsule, rect: r(39, 128, 18, 52), group: .quadriceps),
        Piece(form: .capsule, rect: r(63, 128, 18, 52), group: .quadriceps),
    ]

    private static let backMuscles: [Piece] = shoulders + [
        Piece(form: .rect(12), rect: r(39, 42, 42, 56), group: .costas),
        Piece(form: .capsule, rect: r(21, 52, 11, 30), angle: 8, group: .triceps),
        Piece(form: .capsule, rect: r(88, 52, 11, 30), angle: -8, group: .triceps),
        Piece(form: .ellipse, rect: r(39, 104, 21, 24), group: .gluteos),
        Piece(form: .ellipse, rect: r(60, 104, 21, 24), group: .gluteos),
        Piece(form: .capsule, rect: r(40, 132, 17, 48), group: .posterior),
        Piece(form: .capsule, rect: r(63, 132, 17, 48), group: .posterior),
        Piece(form: .capsule, rect: r(41, 192, 14, 38), group: .panturrilha),
        Piece(form: .capsule, rect: r(65, 192, 14, 38), group: .panturrilha),
    ]

    private func figure(front: Bool) -> some View {
        let muscles = front ? Self.frontMuscles : Self.backMuscles
        return ZStack(alignment: .topLeading) {
            ForEach(Self.silhouette.indices, id: \.self) { i in
                let p = Self.silhouette[i]
                part(p.form, p.rect, angle: p.angle)
            }
            ForEach(muscles.indices, id: \.self) { i in
                let p = muscles[i]
                muscle(p.group ?? .peito, p.form, p.rect, angle: p.angle)
            }
        }
        .frame(width: 120, height: 260, alignment: .topLeading)
        .overlay(alignment: .bottom) {
            Text(front ? "Frente" : "Costas").font(.caption2).foregroundStyle(Theme.soft.opacity(0.7)).offset(y: 16)
        }
        .padding(.bottom, 16)
    }

    private enum Form { case circle, ellipse, capsule, rect(CGFloat) }

    private func anyShape(_ f: Form) -> AnyShape {
        switch f {
        case .circle: return AnyShape(Circle())
        case .ellipse: return AnyShape(Ellipse())
        case .capsule: return AnyShape(Capsule())
        case .rect(let r): return AnyShape(RoundedRectangle(cornerRadius: r, style: .continuous))
        }
    }

    private func part(_ f: Form, _ r: CGRect, angle: Double = 0) -> some View {
        let fill = LinearGradient(colors: [Color(white: 0.62), Color(white: 0.34)], startPoint: .topLeading, endPoint: .bottomTrailing)
        let shaded = anyShape(f).fill(fill)
        let edged = shaded.overlay(anyShape(f).stroke(Color.white.opacity(0.18), lineWidth: 0.8))
        return edged
            .shadow(color: Color.black.opacity(0.35), radius: 2, x: 1, y: 2)
            .frame(width: r.width, height: r.height)
            .rotationEffect(.degrees(angle))
            .offset(x: r.minX, y: r.minY)
    }

    private func muscle(_ g: MuscleGroup, _ f: Form, _ r: CGRect, angle: Double = 0) -> some View {
        let v: Double = intensity[g] ?? 0
        let radius: CGFloat = max(r.width, r.height) * 0.8
        let colors: [Color] = [Color.white.opacity(0.9), Theme.lilac, Theme.violet]
        let gradient = RadialGradient(colors: colors, center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: radius)
        let alpha: Double = v > 0 ? 0.35 + 0.65 * v : 0
        let glow: CGFloat = CGFloat(6 * v)
        let filled = anyShape(f).fill(gradient)
        return filled
            .opacity(alpha)
            .shadow(color: Theme.violet.opacity(v), radius: glow)
            .frame(width: r.width - 2, height: r.height - 2)
            .rotationEffect(.degrees(angle))
            .offset(x: r.minX + 1, y: r.minY + 1)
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

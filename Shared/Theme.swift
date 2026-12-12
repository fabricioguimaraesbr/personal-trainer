import SwiftUI

/// Identidade "Cristal": fundo roxo com luzes difusas e painéis de vidro.
enum Theme {
    static let violet = Color(red: 0.545, green: 0.361, blue: 0.965)   // #8B5CF6
    static let lilac = Color(red: 0.769, green: 0.710, blue: 0.992)    // #C4B5FD
    static let indigo = Color(red: 0.388, green: 0.400, blue: 0.945)   // #6366F1
    static let fuchsia = Color(red: 0.851, green: 0.275, blue: 0.937)  // #D946EF
    static let base = Color(red: 0.102, green: 0.063, blue: 0.208)     // #1A1035
    static let soft = Color(red: 0.894, green: 0.863, blue: 1.0)       // #E4DCFF
    static let up = Color(red: 0.733, green: 0.969, blue: 0.816)       // verde claro
    /// Verde forte para o que já foi concluído.
    static let done = Color(red: 0.30, green: 0.95, blue: 0.55)
    static let heart = Color(red: 0.992, green: 0.643, blue: 0.686)

    static let accentGradient = LinearGradient(colors: [lilac, violet], startPoint: .topLeading, endPoint: .bottomTrailing)
}

/// Fundo com manchas de luz (fica atrás do vidro).
struct CrystalBackground: View {
    var body: some View {
        GeometryReader { geo in
            let s = max(geo.size.width, geo.size.height)
            ZStack {
                Theme.base
                RadialGradient(colors: [Theme.violet, .clear], center: UnitPoint(x: 0.85, y: 0.05), startRadius: 0, endRadius: s * 0.45)
                RadialGradient(colors: [Theme.indigo.opacity(0.85), .clear], center: UnitPoint(x: 0, y: 0.6), startRadius: 0, endRadius: s * 0.42)
                RadialGradient(colors: [Theme.fuchsia.opacity(0.7), .clear], center: UnitPoint(x: 0.95, y: 1), startRadius: 0, endRadius: s * 0.38)
            }
        }
        .ignoresSafeArea()
    }
}

/// Painel de vidro. No iOS/watchOS 26 usa o Liquid Glass nativo; antes disso, material translúcido.
struct Crystal: ViewModifier {
    var radius: CGFloat
    var tint: Color?

    @ViewBuilder
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let edge = shape.strokeBorder(
            LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.05), .white.opacity(0.18)],
                           startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
        if #available(iOS 26.0, watchOS 26.0, *) {
            content
                .glassEffect(tint.map { Glass.regular.tint($0.opacity(0.55)) } ?? .regular, in: shape)
                .overlay(edge)
        } else {
            content
                .background(
                    ZStack {
                        shape.fill(.ultraThinMaterial)
                        shape.fill(LinearGradient(colors: [.white.opacity(0.16), .white.opacity(0.03)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        if let t = tint { shape.fill(t.opacity(0.35)) }
                    }
                )
                .overlay(edge)
                .shadow(color: .black.opacity(0.25), radius: 14, y: 8)
        }
    }
}

extension View {
    func crystal(_ radius: CGFloat = 24, tint: Color? = nil) -> some View {
        modifier(Crystal(radius: radius, tint: tint))
    }

    /// Lista com o fundo do tema no lugar do cinza padrão.
    func crystalList() -> some View {
        self.scrollContentBackground(.hidden).background(CrystalBackground())
    }
}

/// Botão principal: cápsula roxa brilhante.
struct CrystalButtonStyle: ButtonStyle {
    var height: CGFloat = 58
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: height > 44 ? 17 : 14, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(Capsule().fill(Theme.accentGradient))
            .overlay(Capsule().strokeBorder(.white.opacity(0.4), lineWidth: 1))
            .shadow(color: Theme.violet.opacity(0.55), radius: 14, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// Etiqueta pequena em caixa alta usada nos blocos.
struct TileLabel: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(Theme.soft)
    }
}

/// Chip de grupo muscular.
struct GroupChip: View {
    let group: MuscleGroup
    var primary = true
    var body: some View {
        Text(group.name.uppercased())
            .font(.system(size: 11, weight: .bold))
            .padding(.horizontal, 9).padding(.vertical, 3)
            .background(Capsule().fill(primary ? Theme.lilac : Color.white.opacity(0.18)))
            .foregroundStyle(primary ? Color(red: 0.18, green: 0.06, blue: 0.4) : .white)
    }
}

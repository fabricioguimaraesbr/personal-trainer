import Foundation

/// Biblioteca inicial. `topPick` marca os exercícios com melhor relação estímulo/fadiga
/// para cada grupo (são os usados nos treinos dedicados).
enum ExerciseLibrary {
    static let all: [Exercise] = [
        // Peito
        .init(id: "supino-reto-barra", name: "Supino reto com barra", group: .peito, secondary: [.triceps, .ombros], equipment: "Barra", tip: "Escápulas para trás e para baixo, pés firmes. Desça a barra até a linha do mamilo.", compound: true, topPick: true),
        .init(id: "supino-inclinado-halter", name: "Supino inclinado com halteres", group: .peito, secondary: [.ombros, .triceps], equipment: "Halteres", tip: "Banco a 30°. Desça até sentir alongar o peito e suba aproximando os halteres.", compound: true, topPick: true),
        .init(id: "crucifixo-cabo", name: "Crucifixo no cross (polia)", group: .peito, equipment: "Polia", tip: "Cotovelos levemente dobrados e fixos. Foque em abraçar, não em empurrar.", topPick: true),
        .init(id: "paralelas-peito", name: "Paralelas (foco peito)", group: .peito, secondary: [.triceps], equipment: "Peso corporal", tip: "Incline o tronco à frente e abra levemente os cotovelos.", compound: true, topPick: true),
        .init(id: "supino-maquina", name: "Supino na máquina", group: .peito, secondary: [.triceps], equipment: "Máquina", tip: "Ótimo para levar perto da falha com segurança.", compound: true),
        .init(id: "peck-deck", name: "Peck deck (voador)", group: .peito, equipment: "Máquina", tip: "Segure 1 segundo na contração."),
        .init(id: "flexao", name: "Flexão de braço", group: .peito, secondary: [.triceps, .abdomen], equipment: "Peso corporal", tip: "Corpo em prancha, peito quase encostando no chão.", compound: true),

        // Costas
        .init(id: "puxada-frente", name: "Puxada frontal", group: .costas, secondary: [.biceps], equipment: "Polia", tip: "Puxe com os cotovelos em direção ao quadril, peito para cima.", compound: true, topPick: true),
        .init(id: "remada-curvada", name: "Remada curvada com barra", group: .costas, secondary: [.biceps, .posterior], equipment: "Barra", tip: "Tronco perto de 45°, coluna neutra, barra no umbigo.", compound: true, topPick: true),
        .init(id: "remada-baixa", name: "Remada baixa (triângulo)", group: .costas, secondary: [.biceps], equipment: "Polia", tip: "Estique bem na volta e junte as escápulas no fim.", compound: true, topPick: true),
        .init(id: "barra-fixa", name: "Barra fixa", group: .costas, secondary: [.biceps], equipment: "Peso corporal", tip: "Comece pendurado com braços estendidos; queixo acima da barra.", compound: true, topPick: true),
        .init(id: "remada-unilateral", name: "Remada unilateral com halter", group: .costas, secondary: [.biceps], equipment: "Halter", tip: "Puxe o halter em direção ao quadril, não ao ombro.", compound: true),
        .init(id: "pulldown-braco-reto", name: "Pulldown com braço estendido", group: .costas, equipment: "Polia", tip: "Braços quase retos, leve a barra até as coxas."),

        // Ombros
        .init(id: "desenvolvimento-halter", name: "Desenvolvimento com halteres", group: .ombros, secondary: [.triceps], equipment: "Halteres", tip: "Sentado com encosto, desça até a altura das orelhas.", compound: true, topPick: true),
        .init(id: "elevacao-lateral", name: "Elevação lateral", group: .ombros, equipment: "Halteres", tip: "Suba até a linha do ombro, cotovelo levemente à frente. Sem embalo.", topPick: true),
        .init(id: "elevacao-lateral-cabo", name: "Elevação lateral no cabo", group: .ombros, equipment: "Polia", tip: "Tensão constante, inclusive embaixo.", topPick: true),
        .init(id: "crucifixo-inverso", name: "Crucifixo inverso (posterior)", group: .ombros, secondary: [.costas], equipment: "Máquina/halteres", tip: "Abra os braços pensando em afastar as mãos, não em juntar escápulas.", topPick: true),
        .init(id: "desenvolvimento-maquina", name: "Desenvolvimento na máquina", group: .ombros, secondary: [.triceps], equipment: "Máquina", tip: "Boa opção para ir perto da falha.", compound: true),
        .init(id: "face-pull", name: "Face pull", group: .ombros, secondary: [.costas], equipment: "Polia", tip: "Corda na altura do rosto, puxe abrindo as mãos."),

        // Bíceps
        .init(id: "rosca-direta", name: "Rosca direta com barra", group: .biceps, equipment: "Barra", tip: "Cotovelos colados ao corpo, sem jogar o tronco.", topPick: true),
        .init(id: "rosca-inclinada", name: "Rosca inclinada com halteres", group: .biceps, equipment: "Halteres", tip: "Banco a 45°, braços estendidos atrás: alonga bem o bíceps.", topPick: true),
        .init(id: "rosca-martelo", name: "Rosca martelo", group: .biceps, equipment: "Halteres", tip: "Pegada neutra; trabalha também braquial e antebraço.", topPick: true),
        .init(id: "rosca-scott", name: "Rosca Scott", group: .biceps, equipment: "Barra W/máquina", tip: "Estenda quase totalmente, controle a descida."),
        .init(id: "rosca-cabo", name: "Rosca no cabo", group: .biceps, equipment: "Polia", tip: "Tensão constante do início ao fim."),

        // Tríceps
        .init(id: "triceps-corda", name: "Tríceps na polia com corda", group: .triceps, equipment: "Polia", tip: "Abra a corda no final e trave os cotovelos ao lado do corpo.", topPick: true),
        .init(id: "triceps-frances", name: "Tríceps francês (sobre a cabeça)", group: .triceps, equipment: "Halter/cabo", tip: "Braço acima da cabeça alonga a cabeça longa: ótimo estímulo.", topPick: true),
        .init(id: "supino-fechado", name: "Supino fechado", group: .triceps, secondary: [.peito], equipment: "Barra", tip: "Mãos na largura dos ombros, cotovelos perto do corpo.", compound: true, topPick: true),
        .init(id: "triceps-testa", name: "Tríceps testa", group: .triceps, equipment: "Barra W", tip: "Leve a barra até atrás da cabeça, não na testa."),
        .init(id: "mergulho-banco", name: "Mergulho no banco", group: .triceps, secondary: [.peito], equipment: "Peso corporal", tip: "Desça até 90° no cotovelo.", compound: true),

        // Quadríceps
        .init(id: "agachamento-livre", name: "Agachamento livre", group: .quadriceps, secondary: [.gluteos, .posterior], equipment: "Barra", tip: "Joelhos acompanham a ponta dos pés, desça até pelo menos a paralela.", compound: true, topPick: true),
        .init(id: "leg-press", name: "Leg press 45°", group: .quadriceps, secondary: [.gluteos], equipment: "Máquina", tip: "Pés na largura do quadril, não tire o quadril do banco.", compound: true, topPick: true),
        .init(id: "hack", name: "Agachamento hack", group: .quadriceps, secondary: [.gluteos], equipment: "Máquina", tip: "Excelente para quadríceps com amplitude grande.", compound: true, topPick: true),
        .init(id: "cadeira-extensora", name: "Cadeira extensora", group: .quadriceps, equipment: "Máquina", tip: "Segure 1 segundo em cima, desça controlando.", topPick: true),
        .init(id: "bulgaro", name: "Agachamento búlgaro", group: .quadriceps, secondary: [.gluteos], equipment: "Halteres", tip: "Pé de trás no banco, tronco levemente inclinado.", compound: true),
        .init(id: "afundo", name: "Afundo (passada)", group: .quadriceps, secondary: [.gluteos], equipment: "Halteres", tip: "Passo longo, joelho de trás quase no chão.", compound: true),

        // Posterior
        .init(id: "stiff", name: "Stiff / levantamento romeno", group: .posterior, secondary: [.gluteos, .costas], equipment: "Barra/halteres", tip: "Quadril para trás, joelho levemente dobrado, barra rente às pernas.", compound: true, topPick: true),
        .init(id: "mesa-flexora", name: "Mesa flexora", group: .posterior, equipment: "Máquina", tip: "Quadril colado no banco.", topPick: true),
        .init(id: "cadeira-flexora", name: "Cadeira flexora", group: .posterior, equipment: "Máquina", tip: "Sentado alonga mais o posterior: muito eficiente.", topPick: true),
        .init(id: "good-morning", name: "Bom dia (good morning)", group: .posterior, secondary: [.costas, .gluteos], equipment: "Barra", tip: "Carga leve, foco no alongamento.", compound: true),

        // Glúteos
        .init(id: "elevacao-pelvica", name: "Elevação pélvica (hip thrust)", group: .gluteos, secondary: [.posterior], equipment: "Barra", tip: "Queixo no peito, empurre o quadril até alinhar com o tronco.", compound: true, topPick: true),
        .init(id: "abducao", name: "Cadeira abdutora", group: .gluteos, equipment: "Máquina", tip: "Incline o tronco à frente para pegar mais glúteo.", topPick: true),
        .init(id: "gluteo-cabo", name: "Glúteo no cabo (coice)", group: .gluteos, equipment: "Polia", tip: "Estenda o quadril sem arquear a lombar."),
        .init(id: "levantamento-terra", name: "Levantamento terra", group: .gluteos, secondary: [.posterior, .costas, .quadriceps], equipment: "Barra", tip: "Barra rente às canelas, empurre o chão com os pés.", compound: true, topPick: true),

        // Panturrilha
        .init(id: "panturrilha-pe", name: "Panturrilha em pé", group: .panturrilha, equipment: "Máquina", tip: "Pausa de 1 a 2 s embaixo, alongado.", topPick: true),
        .init(id: "panturrilha-sentado", name: "Panturrilha sentado", group: .panturrilha, equipment: "Máquina", tip: "Foca o sóleo; amplitude completa.", topPick: true),
        .init(id: "panturrilha-leg", name: "Panturrilha no leg press", group: .panturrilha, equipment: "Máquina", tip: "Só a ponta dos pés na plataforma."),

        // Abdômen
        .init(id: "abdominal-cabo", name: "Abdominal na polia (ajoelhado)", group: .abdomen, equipment: "Polia", tip: "Enrole a coluna levando os cotovelos aos joelhos.", topPick: true),
        .init(id: "elevacao-pernas", name: "Elevação de pernas na barra", group: .abdomen, equipment: "Peso corporal", tip: "Suba o quadril, não só as pernas.", topPick: true),
        .init(id: "prancha", name: "Prancha", group: .abdomen, equipment: "Peso corporal", tip: "Corpo reto da cabeça aos pés, abdômen e glúteos contraídos.", topPick: true, timed: true),
        .init(id: "abdominal-maquina", name: "Abdominal na máquina", group: .abdomen, equipment: "Máquina", tip: "Expire forte ao contrair."),
    ]

    static let byID: [String: Exercise] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    private static func item(_ id: String, _ sets: Int, _ lo: Int, _ hi: Int) -> PlannedExercise {
        PlannedExercise(exerciseID: id, sets: sets, repsMin: lo, repsMax: hi, restSeconds: byID[id]?.defaultRest ?? 90)
    }

    /// Treinos dedicados a um grupo, com os exercícios mais eficientes.
    static func dedicated(_ g: MuscleGroup) -> Routine {
        let picks = all.filter { $0.group == g && $0.topPick }
        let items = picks.prefix(4).map { e in
            e.isTimed ? PlannedExercise.make(e.id, e) : e.compound ? item(e.id, 3, 6, 10) : item(e.id, 3, 10, 15)
        }
        return Routine(name: "\(g.name) — foco", items: Array(items), note: "Os exercícios mais eficientes para \(g.name.lowercased()).")
    }

    /// Divisões clássicas prontas.
    static let templates: [Routine] = [
        Routine(name: "A — Empurrar (peito, ombro, tríceps)", items: [
            item("supino-reto-barra", 4, 6, 10), item("supino-inclinado-halter", 3, 8, 12), item("desenvolvimento-halter", 3, 8, 12),
            item("elevacao-lateral", 4, 12, 15), item("crucifixo-cabo", 3, 12, 15), item("triceps-corda", 3, 10, 15), item("triceps-frances", 3, 10, 12),
        ], note: "Divisão Push/Pull/Legs."),
        Routine(name: "B — Puxar (costas, bíceps, posterior de ombro)", items: [
            item("barra-fixa", 3, 6, 10), item("remada-curvada", 4, 6, 10), item("puxada-frente", 3, 8, 12),
            item("remada-baixa", 3, 10, 12), item("crucifixo-inverso", 3, 12, 15), item("rosca-inclinada", 3, 8, 12), item("rosca-martelo", 3, 10, 12),
        ], note: "Divisão Push/Pull/Legs."),
        Routine(name: "C — Pernas", items: [
            item("agachamento-livre", 4, 6, 10), item("stiff", 3, 8, 10), item("leg-press", 3, 10, 12),
            item("cadeira-flexora", 3, 10, 12), item("cadeira-extensora", 3, 12, 15), item("elevacao-pelvica", 3, 8, 12), item("panturrilha-pe", 4, 10, 15),
        ], note: "Divisão Push/Pull/Legs."),
        Routine(name: "Corpo inteiro", items: [
            item("agachamento-livre", 3, 6, 10), item("supino-reto-barra", 3, 6, 10), item("remada-curvada", 3, 8, 10),
            item("desenvolvimento-halter", 3, 8, 12), item("stiff", 3, 8, 10), item("rosca-direta", 2, 10, 12), item("triceps-corda", 2, 10, 15),
        ], note: "Para treinar 2 a 3 vezes por semana."),
    ]
}

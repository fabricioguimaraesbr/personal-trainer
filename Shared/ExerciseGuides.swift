import Foundation

/// Passo a passo da execução e o erro mais comum de cada exercício.
struct ExerciseGuide {
    let steps: [String]
    let mistake: String
}

enum ExerciseGuides {
    static func guide(for id: String) -> ExerciseGuide? { all[id] }

    /// Busca de vídeos da execução (abre no navegador/YouTube).
    static func videoURL(for name: String) -> URL? {
        let q = "\(name) execução correta".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "https://www.youtube.com/results?search_query=\(q)")
    }

    private static let all: [String: ExerciseGuide] = [
        // Peito
        "supino-reto-barra": .init(steps: ["Deite com os olhos abaixo da barra e os pés firmes no chão.", "Junte as escápulas e segure a barra um pouco mais aberta que os ombros.", "Desça controlando até encostar na linha do mamilo, cotovelos a uns 45° do corpo.", "Empurre de volta sem tirar o quadril do banco."], mistake: "Abrir os cotovelos a 90° e quicar a barra no peito."),
        "supino-inclinado-halter": .init(steps: ["Banco a 30°, halteres apoiados nas coxas.", "Leve os halteres à altura do peito com as palmas para a frente.", "Desça até sentir o peito alongar.", "Suba aproximando os halteres, sem bater um no outro."], mistake: "Inclinar demais o banco e transformar o exercício em ombro."),
        "crucifixo-cabo": .init(steps: ["Polias na altura dos ombros, um passo à frente.", "Cotovelos levemente dobrados e fixos.", "Traga as mãos à frente do peito num arco, como um abraço.", "Volte devagar até sentir o alongamento."], mistake: "Dobrar e esticar os cotovelos, virando um supino."),
        "paralelas-peito": .init(steps: ["Suba nas barras com os braços estendidos.", "Incline o tronco à frente e abra um pouco os cotovelos.", "Desça até o ombro ficar na altura do cotovelo.", "Empurre de volta sem travar o cotovelo com força."], mistake: "Descer fundo demais e forçar o ombro."),
        "supino-maquina": .init(steps: ["Ajuste o banco para a pegada ficar na altura do peito.", "Costas e escápulas apoiadas.", "Empurre até quase estender os braços.", "Volte controlando o peso."], mistake: "Soltar o peso na volta, perdendo a parte excêntrica."),
        "peck-deck": .init(steps: ["Ajuste o banco para os braços ficarem na altura do peito.", "Cotovelos levemente dobrados.", "Feche os braços e segure 1 segundo.", "Abra devagar até sentir alongar."], mistake: "Usar embalo e bater as alças na frente."),
        "flexao": .init(steps: ["Mãos um pouco mais abertas que os ombros.", "Corpo reto como uma prancha.", "Desça até o peito quase tocar o chão.", "Empurre mantendo o abdômen firme."], mistake: "Deixar o quadril cair e a lombar arquear."),
        // Costas
        "puxada-frente": .init(steps: ["Ajuste a almofada sobre as coxas e segure a barra aberta.", "Peito para cima e leve inclinação para trás.", "Puxe levando os cotovelos para baixo e para trás até o queixo.", "Suba devagar até esticar os braços."], mistake: "Puxar com o corpo todo, jogando o tronco para trás."),
        "remada-curvada": .init(steps: ["Pés na largura do quadril, joelhos levemente flexionados.", "Incline o tronco perto de 45° com a coluna neutra.", "Puxe a barra até o umbigo, cotovelos rentes ao corpo.", "Desça controlando sem arredondar as costas."], mistake: "Arredondar a lombar e levantar o tronco a cada repetição."),
        "remada-baixa": .init(steps: ["Sente com os joelhos levemente dobrados e o peito alto.", "Puxe o triângulo até o abdômen.", "Junte as escápulas no fim.", "Volte esticando os braços e deixe as costas alongarem."], mistake: "Balançar o tronco para frente e para trás."),
        "barra-fixa": .init(steps: ["Pendure com os braços estendidos, pegada aberta.", "Puxe os ombros para baixo antes de subir.", "Suba até o queixo passar da barra.", "Desça até estender os braços de novo."], mistake: "Fazer meia repetição sem estender os braços."),
        "remada-unilateral": .init(steps: ["Joelho e mão do mesmo lado apoiados no banco.", "Costas retas, halter pendurado.", "Puxe o halter em direção ao quadril.", "Desça controlando até alongar."], mistake: "Girar o tronco para subir mais peso."),
        "pulldown-braco-reto": .init(steps: ["De pé na polia alta, braços quase retos.", "Incline um pouco o tronco à frente.", "Leve a barra até as coxas num arco.", "Volte devagar até a altura da cabeça."], mistake: "Dobrar os cotovelos e virar uma puxada."),
        // Ombros
        "desenvolvimento-halter": .init(steps: ["Sentado com encosto, halteres na altura das orelhas.", "Palmas para a frente, cotovelos levemente à frente do corpo.", "Empurre para cima sem bater os halteres.", "Desça até a altura das orelhas."], mistake: "Arquear muito a lombar para empurrar."),
        "elevacao-lateral": .init(steps: ["Em pé, halteres ao lado do corpo.", "Cotovelos levemente dobrados e à frente.", "Suba os braços para os lados até a linha do ombro.", "Desça devagar, sem embalo."], mistake: "Usar peso demais e subir com impulso do corpo."),
        "elevacao-lateral-cabo": .init(steps: ["Polia baixa, segure com a mão oposta ao cabo.", "Fique de lado para a máquina.", "Suba o braço até a linha do ombro.", "Volte controlando, mantendo tensão embaixo."], mistake: "Ficar perto demais da polia e perder a tensão."),
        "crucifixo-inverso": .init(steps: ["Na máquina, peito apoiado no encosto.", "Braços estendidos à frente.", "Abra os braços para trás pensando em afastar as mãos.", "Volte devagar."], mistake: "Juntar as escápulas demais e trabalhar só as costas."),
        "desenvolvimento-maquina": .init(steps: ["Ajuste o banco para as alças ficarem na altura dos ombros.", "Costas no encosto.", "Empurre para cima até quase estender.", "Desça controlando."], mistake: "Tirar as costas do encosto."),
        "face-pull": .init(steps: ["Corda na polia na altura do rosto.", "Segure com as palmas para dentro.", "Puxe em direção ao rosto abrindo as mãos.", "Volte devagar."], mistake: "Puxar para o peito em vez do rosto."),
        // Bíceps
        "rosca-direta": .init(steps: ["Em pé, barra na largura dos ombros.", "Cotovelos colados ao corpo.", "Suba a barra dobrando só os cotovelos.", "Desça até quase estender."], mistake: "Jogar o tronco para trás para subir a barra."),
        "rosca-inclinada": .init(steps: ["Banco a 45°, braços pendurados atrás do corpo.", "Palmas para a frente.", "Suba os halteres sem mexer os ombros.", "Desça até estender totalmente."], mistake: "Levar os cotovelos para a frente ao subir."),
        "rosca-martelo": .init(steps: ["Halteres com pegada neutra (palmas para dentro).", "Cotovelos fixos ao lado do corpo.", "Suba até o halter chegar perto do ombro.", "Desça controlando."], mistake: "Balançar os halteres com o corpo."),
        "rosca-scott": .init(steps: ["Braços apoiados no banco Scott.", "Comece com os braços quase estendidos.", "Suba a barra até a contração máxima.", "Desça devagar sem travar o cotovelo."], mistake: "Soltar o peso embaixo, forçando o cotovelo."),
        "rosca-cabo": .init(steps: ["Polia baixa, barra ou corda.", "Cotovelos fixos ao lado do corpo.", "Suba até a contração total.", "Volte controlando a tensão."], mistake: "Inclinar o corpo para trás."),
        // Tríceps
        "triceps-corda": .init(steps: ["Polia alta com corda, cotovelos colados ao corpo.", "Empurre a corda para baixo.", "No fim, abra as pontas da corda para fora.", "Volte até o antebraço passar a horizontal."], mistake: "Deixar os cotovelos subirem e usar o ombro."),
        "triceps-frances": .init(steps: ["Halter ou cabo atrás da cabeça, cotovelos para cima.", "Desça até sentir o tríceps alongar.", "Estenda os braços mantendo os cotovelos fixos.", "Volte devagar."], mistake: "Abrir os cotovelos para os lados."),
        "supino-fechado": .init(steps: ["Deite como no supino, mãos na largura dos ombros.", "Desça a barra até a parte baixa do peito.", "Cotovelos próximos ao corpo.", "Empurre de volta."], mistake: "Fechar demais a pegada e forçar os punhos."),
        "triceps-testa": .init(steps: ["Deitado, barra W acima do peito.", "Dobre só os cotovelos levando a barra atrás da cabeça.", "Estenda de volta.", "Mantenha os cotovelos apontados para cima."], mistake: "Abrir os cotovelos durante o movimento."),
        "mergulho-banco": .init(steps: ["Mãos na borda do banco, pernas à frente.", "Desça dobrando os cotovelos até 90°.", "Empurre de volta.", "Mantenha as costas perto do banco."], mistake: "Descer fundo demais e forçar o ombro."),
        // Quadríceps
        "agachamento-livre": .init(steps: ["Barra apoiada no trapézio, pés na largura dos ombros.", "Respire, firme o abdômen.", "Desça levando o quadril para trás e para baixo até pelo menos a paralela.", "Suba empurrando o chão, joelhos acompanhando os pés."], mistake: "Deixar os joelhos caírem para dentro."),
        "leg-press": .init(steps: ["Costas e quadril apoiados no encosto.", "Pés na largura do quadril no meio da plataforma.", "Desça até os joelhos formarem cerca de 90°.", "Empurre sem travar os joelhos no topo."], mistake: "Descer demais e tirar o quadril do banco."),
        "hack": .init(steps: ["Costas apoiadas, ombros sob as almofadas.", "Pés na plataforma na largura do quadril.", "Desça fundo controlando.", "Suba empurrando pelos calcanhares e pela planta."], mistake: "Subir rápido e travar os joelhos."),
        "cadeira-extensora": .init(steps: ["Ajuste o encosto para o joelho alinhar com o eixo.", "Rolo apoiado acima do tornozelo.", "Estenda as pernas e segure 1 segundo.", "Desça devagar."], mistake: "Chutar o peso e deixar cair na volta."),
        "bulgaro": .init(steps: ["Pé de trás apoiado no banco.", "Passo longo com a perna da frente.", "Desça até o joelho de trás quase tocar o chão.", "Suba empurrando com a perna da frente."], mistake: "Ficar perto demais do banco, forçando o joelho."),
        "afundo": .init(steps: ["Em pé com halteres.", "Dê um passo longo à frente.", "Desça até os dois joelhos ficarem perto de 90°.", "Volte à posição inicial e troque de perna."], mistake: "Passo curto demais, com o joelho muito à frente do pé."),
        // Posterior
        "stiff": .init(steps: ["Em pé, barra rente às coxas.", "Joelhos levemente dobrados e fixos.", "Leve o quadril para trás descendo a barra rente às pernas.", "Suba contraindo glúteos e posteriores."], mistake: "Arredondar as costas para descer mais."),
        "mesa-flexora": .init(steps: ["Deitado, rolo acima dos calcanhares.", "Quadril colado no banco.", "Dobre as pernas levando o rolo ao glúteo.", "Volte devagar."], mistake: "Levantar o quadril do banco."),
        "cadeira-flexora": .init(steps: ["Sentado, joelho alinhado com o eixo da máquina.", "Trave as coxas com a almofada.", "Dobre as pernas puxando o rolo para baixo.", "Volte controlando."], mistake: "Soltar o peso na volta."),
        "good-morning": .init(steps: ["Barra no trapézio, joelhos levemente dobrados.", "Leve o quadril para trás inclinando o tronco.", "Desça até sentir o posterior alongar.", "Volte contraindo o glúteo."], mistake: "Usar carga alta e arredondar a coluna."),
        // Glúteos
        "elevacao-pelvica": .init(steps: ["Costas apoiadas no banco, barra sobre o quadril.", "Pés firmes, joelhos a 90° no topo.", "Empurre o quadril até alinhar com o tronco.", "Segure 1 segundo e desça."], mistake: "Arquear a lombar no topo em vez de contrair o glúteo."),
        "abducao": .init(steps: ["Sente com as almofadas por fora dos joelhos.", "Incline o tronco um pouco à frente.", "Abra as pernas o máximo que conseguir.", "Volte devagar."], mistake: "Fazer rápido e com amplitude curta."),
        "gluteo-cabo": .init(steps: ["Tornozeleira na polia baixa.", "Segure na máquina, tronco levemente inclinado.", "Leve a perna para trás contraindo o glúteo.", "Volte controlando."], mistake: "Arquear a lombar para subir mais a perna."),
        "levantamento-terra": .init(steps: ["Barra sobre o meio do pé, rente às canelas.", "Segure a barra, peito alto, costas retas.", "Empurre o chão e estenda quadril e joelhos juntos.", "Desça levando o quadril para trás."], mistake: "Arredondar a coluna ao tirar a barra do chão."),
        // Panturrilha
        "panturrilha-pe": .init(steps: ["Ombros sob as almofadas, ponta dos pés na plataforma.", "Desça os calcanhares e pause 1 a 2 s alongado.", "Suba na ponta dos pés o máximo possível.", "Desça controlando."], mistake: "Quicar embaixo sem pausa."),
        "panturrilha-sentado": .init(steps: ["Joelhos sob a almofada, ponta dos pés na plataforma.", "Desça os calcanhares até alongar.", "Suba o máximo que conseguir.", "Desça devagar."], mistake: "Amplitude curta, só no meio do movimento."),
        "panturrilha-leg": .init(steps: ["No leg press, só a ponta dos pés na plataforma.", "Pernas estendidas sem travar os joelhos.", "Empurre com a ponta dos pés.", "Volte alongando."], mistake: "Dobrar os joelhos e usar as coxas."),
        // Abdômen
        "abdominal-cabo": .init(steps: ["Ajoelhado na polia alta, corda atrás da cabeça.", "Quadril parado.", "Enrole a coluna levando os cotovelos aos joelhos.", "Volte devagar."], mistake: "Puxar com os braços e mexer o quadril."),
        "elevacao-pernas": .init(steps: ["Pendure na barra com os braços estendidos.", "Suba as pernas enrolando o quadril.", "Desça devagar sem balançar.", "Mantenha o abdômen firme."], mistake: "Balançar o corpo para subir as pernas."),
        "prancha": .init(steps: ["Antebraços no chão, cotovelos sob os ombros.", "Corpo reto da cabeça aos pés.", "Contraia abdômen e glúteos.", "Segure pelo tempo (conte segundos como repetições)."], mistake: "Deixar o quadril cair ou subir demais."),
        "abdominal-maquina": .init(steps: ["Ajuste o banco e segure as alças.", "Enrole o tronco para a frente.", "Expire forte ao contrair.", "Volte devagar."], mistake: "Usar peso demais e puxar com os braços."),
    ]
}

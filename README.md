# Personal Trainer (app Treino)

App de musculação para **iPhone + Apple Watch**, feito em SwiftUI, para controlar cargas, repetições e descanso, e marcar cada série direto no pulso. Visual "Cristal": roxo com Liquid Glass (nativo no iOS/watchOS 26).

## O que faz

**iPhone**
- Treinos próprios e prontos: divisão Empurrar/Puxar/Pernas, corpo inteiro e um treino dedicado por grupo muscular, montado com os exercícios mais eficientes (★)
- Editor de treino: séries, faixa de repetições e descanso por exercício, ou descanso igual para todos
- Treino em andamento: carga e repetições, sugestão de subir carga, descanso ajustável na hora, adicionar exercícios no meio do treino
- Biblioteca com 50 exercícios: passo a passo da execução, erro mais comum, link para vídeos e gráfico de evolução da carga
- Histórico: séries por grupo na semana e mapa do corpo com os músculos mais ativados em cada treino

**Apple Watch**
- Carga e repetições pela coroa digital, botão "Feito" a cada série
- Descanso com contagem regressiva e vibração no fim
- Sessão de musculação no HealthKit: frequência cardíaca, calorias e anéis de atividade
- Funciona sem o iPhone por perto; os treinos sobem quando conectar

## Estrutura

```
Shared/        modelos, biblioteca e guias de exercícios, motor do treino, sincronização, tema
Treino/        app do iPhone
TreinoWatch/   app do Apple Watch
Config/        Info.plist e entitlements do relógio (HealthKit)
```

Os dados ficam em JSON no próprio aparelho. O iPhone é a fonte principal e manda treinos e últimas cargas ao relógio pelo WatchConnectivity.

## Instalar (conta grátis da Apple)

1. Abra `Treino.xcodeproj` no Xcode.
2. Nos alvos **Treino** e **TreinoWatch** › Signing & Capabilities › Team: seu Apple ID.
3. iPhone e Watch com Modo de Desenvolvedor ligado (no Watch ele aparece depois de parear pelo Device Hub: File › Pair Nearby Device).
4. Escolha o aparelho e clique em ▶︎.

Com a conta grátis o app vale 7 dias: depois é só repetir o passo 4. Os dados ficam.

## Créditos

- Figura anatômica do mapa de músculos renderizada a partir do modelo [Z-Anatomy](https://github.com/Z-Anatomy/Models-of-human-anatomy), licença [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). As imagens derivadas (`body_*` e `mask_*` em `Assets.xcassets`) seguem a mesma licença.

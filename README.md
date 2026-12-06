# Treino

App de musculação para iPhone + Apple Watch: treinos por grupo muscular, controle de carga,
repetições e descanso, check de cada série no relógio e histórico com evolução de carga.

## Estrutura
- `Shared/` — modelos, biblioteca de exercícios, motor do treino e sincronização (entra nos dois apps)
- `Treino/` — app do iPhone
- `TreinoWatch/` — app do Apple Watch (HealthKit: frequência cardíaca, calorias, anéis)
- `Config/` — Info.plist e entitlements do relógio

## Instalar (conta grátis da Apple)
1. Abra `Treino.xcodeproj` no Xcode.
2. Em cada alvo (Treino e TreinoWatch) › Signing & Capabilities › Team: escolha seu Apple ID (Personal Team).
3. iPhone conectado e com Modo de Desenvolvedor ligado (Ajustes › Privacidade e Segurança).
4. Escolha o iPhone no topo e clique em ▶︎. O app do relógio vai junto.
5. No iPhone: Ajustes › Geral › VPN e Gerenciamento de Dispositivos › confie no seu Apple ID.

Com a conta grátis o app vale 7 dias: depois é só repetir o passo 4 (os dados ficam).
Se o Xcode reclamar do HealthKit na conta grátis, apague a linha `CODE_SIGN_ENTITLEMENTS` do alvo
TreinoWatch: o app funciona igual, só sem frequência cardíaca e calorias.

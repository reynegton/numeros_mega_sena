# Loteria Conferência — Guia de Contexto e Regras para Agentes de IA

> **Idioma de comunicação:** responda sempre em **português (pt-BR)**, de forma direta e objetiva. Commits seguem **Conventional Commits em inglês** (`feat(...)`, `fix(...)`, `chore(...)`, `docs(...)`).

---

## 1. Como se situar rapidamente em um chat novo

Antes de planejar ou alterar código em um chat novo:
1. Leia [`docs/PLANO_DE_IMPLEMENTACAO.md`](docs/PLANO_DE_IMPLEMENTACAO.md) para ver o **estado vivo**, o histórico de evolução por tópico, a frente atual em desenvolvimento (Multi-Loteria) e o backlog de futuros planos.
2. Rode `git status --short && git log -n 5 --oneline --decorate` para confirmar branch, última tag e estado da worktree.
3. Consulte as regras detalhadas em `.agents/rules/` quando o trabalho tocar essas áreas:
   - [`.agents/rules/arquitetura-e-ui.md`](.agents/rules/arquitetura-e-ui.md) — fronteiras de camadas, Design System, ViewModels, multi-loteria e padrões de teste.
   - [`.agents/rules/release-e-empacotamento.md`](.agents/rules/release-e-empacotamento.md) — Flatpak offline, Android updater nativo, CI e checklist de release.

---

## 2. Visão e Direção do Produto

- **Nome de exibição:** **`Loteria Conferência`** (app multiplataforma em Flutter para **Android**, **Linux Flatpak** e **Windows**).
- **Proposta:** 100% local e privado (SQLite via Drift), sem backend próprio, para cadastro, gerenciamento, conferência rápida/histórica offline e balanço financeiro de apostas das loterias da Caixa.
- **Estado do roadmap:**
  - **Onda 1 (concluída e publicada):** Mega-Sena (`01–60`), Lotofácil (`01–25`), Quina (`01–80`), Lotomania (`00–99`, grade `10×10` e faixa de `0 acertos`) e Dupla Sena (`01–50`, 1º e 2º sorteios).
  - **Onda 2 (próxima fase planejada):** modalidades com mecânica extra — **+Milionária** (Trevos), **Dia de Sorte** (Mês da Sorte), **Timemania** (Time do Coração), **Super Sete** (7 colunas `0–9`) e **Loteria Federal** (bilhetes de 5 dígitos).

---

## 3. Identificadores Técnicos IMUTÁVEIS (NUNCA alterar)

Mesmo após o rebranding para **`Loteria Conferência`**, os identificadores abaixo **não podem ser alterados** para preservar instalações existentes, banco local do usuário, Flatpak e atualizações automáticas Android:

- `pubspec.yaml` → `name: mega_sena_conferencia`
- Android `applicationId` / namespace / MethodChannel → `com.megasena.mega_sena_conferencia`
- Linux Flatpak App ID → `io.github.reynegton.numeros_mega_sena`
- Banco SQLite local → `mega_sena_conferencia`
- Repositório GitHub Releases → `reynegton/numeros_mega_sena`

---

## 4. Ambiente e Comandos Exatos (Dev Container)

**NUNCA** rode `flutter` ou `dart` soltos no host se não estiverem instalados localmente — o projeto usa Dev Container via `./scripts/dev.sh` (Podman/Docker):

```bash
# Análise estática (arquivo específico ou projeto todo)
./scripts/dev.sh run dart analyze <arquivos>
./scripts/dev.sh run dart analyze lib/ test/

# Testes (arquivo específico ou suíte completa)
./scripts/dev.sh run flutter test --no-pub --timeout=30s <arquivo>
./scripts/dev.sh run flutter test --no-pub --timeout=30s

# Geração de código Drift (apenas se alterar tabelas/colunas)
./scripts/dev.sh run dart run build_runner build --delete-conflicting-outputs

# Validar fontes offline do Flatpak (obrigatório após alterar pubspec.lock)
python3 scripts/generate-flathub-sources.py --check
```

---

## 5. Mapa Rápido da Arquitetura

Arquitetura em 3 camadas com **MVVM** (`Provider` + `ChangeNotifier`) e **GoRouter** (`StatefulShellRoute.indexedStack` com 7 rotas):

```text
lib/
├── app.dart                 # MegaSenaApp (MultiProvider, tema, auto-check Android)
├── domain/                  # 100% Dart puro (SEM Flutter, Drift ou HTTP)
│   ├── models/              # LotteryGameType, LotterySpec, DrawResult, Ticket, FavoriteGame, CheckResult
│   └── use_cases/           # PrizeCalculator, CheckTicket, HistoricalCheck (bitmask 4x30), BulkGameParser, FinancialSummary
├── data/                    # Persistência e integrações externas
│   ├── database/            # AppDatabase (Drift schemaVersion: 2, PK composta em draws)
│   ├── repositories/        # DrawRepository (stream compartilhado), Ticket, Favorite, Settings
│   └── services/            # Caixa/LoteriasCaixa/Guidi/ResultadoMega, BackupService (v2 compatível v1), AppUpdateService
└── ui/                      # Apresentação (Flutter + Material 3)
    ├── core/                # navigation/app_router.dart (7 rotas), state/active_lottery_controller.dart, theme/app_tokens.dart, widgets/
    └── features/            # dashboard, tickets, favorites, draws, history, finance, settings
```

- **7 rotas principais:** `/` (Início), `/bilhetes`, `/favoritos`, `/sorteios`, `/historico`, `/financeiro`, `/configuracoes`.
- **Invariantes críticos de camada:**
  - `lib/domain/` nunca importa `flutter`, `drift` ou `http`.
  - `lib/ui/**/views/` nunca importa `lib/data/` diretamente (usa ViewModels e `FilePickerService`).
  - Features nunca importam `file_picker` diretamente nem usam cores hex hardcoded (usar `AppColors` / `Theme.of(context)`).

---

## 6. Preferências de Fluxo do Dono

- **Mudanças médias/grandes:** prefira a skill `/orquestracao-orca-agy` (planejador Neon/Carbon + executores `gemini-helium-low` + reserva `gemini-4-neon-low`). Atenção ao limite do host `fs.inotify.max_user_instances=128`: evite acumular muitas abas `--keep-open` simultâneas.
- **Git e releases:** **nunca** faça `git commit`, `git push` ou crie tags sem autorização explícita do usuário.
- **Dependências:** evite adicionar pacotes no `pubspec.yaml` (quebra o build offline do Flatpak até regerar `pubspec-sources.json`). Para recursos Android simples, estenda o `MethodChannel` existente em `android/app/src/main/kotlin/com/megasena/mega_sena_conferencia/MainActivity.kt`.
- **Validação obrigatória antes de entregar:** `./scripts/dev.sh run dart analyze lib/ test/` com `No issues found!` e `./scripts/dev.sh run flutter test --no-pub --timeout=30s` 100% verde.
- **Documentação viva:** ao iniciar ou concluir marcos, novos tópicos ou ondas, atualize `docs/PLANO_DE_IMPLEMENTACAO.md` (mantendo o histórico de evolução e o backlog centralizados) e, se mudar funcionalidades visíveis, o `README.md`.

---

## 7. Documentação de Referência

- Plano de implementação, evolução por tópicos e backlog: [`docs/PLANO_DE_IMPLEMENTACAO.md`](docs/PLANO_DE_IMPLEMENTACAO.md)
- Regras de negócio, matemática combinatória e arquitetura: [`docs/ANALISE.md`](docs/ANALISE.md)
- Empacotamento Flatpak e Flathub: [`docs/FLATHUB.md`](docs/FLATHUB.md)

# Plano de Implementação & Status — Loteria Conferência (Multi-Modalidade)

**Branch:** `main` *(branch `feat/multi-loteria` mergeada via PR #1)*
**Releases publicadas:** `v2.0.0` (Onda 1), `v2.0.1` (polimentos Code Review) e **`v2.0.2`** (changelog clicável, últimas 5 builds, `README.md` e regras de IA)
**Status geral:** **Onda 1 + Polimentos do Code Review 100% concluídos** (`dart analyze`: 0 issues | `flutter test`: **289/289 passando**)

---

## 1. Contexto e Decisões Arquiteturais

- **Renomeação segura:** alterado apenas o nome de exibição para **`Loteria Conferência`** (Android, Linux/GTK, Flatpak, Flutter, README e docs), preservando identificadores técnicos (`applicationId`, Flatpak ID `io.github.reynegton.numeros_mega_sena`, nome do banco SQLite `mega_sena_conferencia` e `name:` em `pubspec.yaml`) para não quebrar instalações nem atualizações automáticas existentes.
- **Onda 1 (núcleo numérico puro — mesmo padrão de volante + dezenas + faixas):**

| Modalidade | Slug API | Volante (físico) | Aposta | Sorteio | Faixas premiadas | Preço base inicial |
| :--- | :--- | :---: | :---: | :---: | :--- | :---: |
| **Mega-Sena** | `megasena` | `01–60` | 6–20 | 6 | 6, 5, 4 | R\$ 6,00 |
| **Lotofácil** | `lotofacil` | `01–25` | 15–20 | 15 | 15, 14, 13, 12, 11 | R\$ 3,50 |
| **Quina** | `quina` | `01–80` | 5–15 | 5 | 5, 4, 3, 2 | R\$ 3,00 |
| **Lotomania** | `lotomania` | **`00–99`** | 50 | 20 | 20, 19, 18, 17, 16, 15, **0** | R\$ 3,00 |
| **Dupla Sena** | `duplasena` | `01–50` | 6–15 | 6 (×2) | 6, 5, 4, 3 *(1º e 2º sorteio)* | R\$ 3,00 |

- **Lotomania fiel ao físico:** armazenamento e exibição em **`00–99`** (grade `10×10` no desktop), exatamente como no volante da lotérica e no payload da Caixa.
- **UX híbrida (consolidada onde ajuda, filtrada onde evita confusão):**
  - **Início (Dashboard):** consolidado (botão `Sincronizar todas`, seletor de modalidade quando há mais de uma salva, selo da modalidade nos bilhetes).
  - **Financeiro:** consolidado por padrão + filtro por modalidade/tipo + card **"Resumo por Modalidade"** clicável.
  - **Bilhetes e Favoritos:** visão consolidada com `LotteryModalityBadge` + `LotteryFilterBar` (`Todas` ou modalidade específica).
  - **Sorteios e Histórico:** filtrados por modalidade obrigatória (`LotteryFilterBar.requiredLottery`) para evitar mistura de numeração de concursos e tamanhos de volante.
  - **Configurações:** lista compacta com preço base editável por modalidade + botão **"Restaurar padrões"**.
- **Fontes de API (mesma cadeia com fallback):**
  1. `https://servicebus2.caixa.gov.br/portaldeloterias/api/{slug}[/{concurso}]`
  2. `https://loteriascaixa-api.herokuapp.com/api/{slug}/latest` (e `/{concurso}`)
  3. `https://api.guidi.dev.br/loteria/{slug}/ultimo` (e `/{concurso}`)
  4. `https://resultadomega.com.br/api/concursos.json` *(exclusivo para histórico compacto offline da Mega-Sena)*
- **Governança de desenvolvimento:** Arquiteto (orquestração e gates) → Implementador **Helium** → Code Reviewer **Neon** (somente leitura) → Validação arquitetural.

---

## 2. O Que Foi Feito (100% da Onda 1)

| Etapa | Microtask | Status | Entregas principais e revisões |
| :--- | :--- | :---: | :--- |
| **1. Rebranding** | **ML-1.1** | ✅ | Display name atualizado para **`Loteria Conferência`** em `lib/app.dart`, `app_router.dart` (`_BrandHeader`), `AndroidManifest.xml`, `linux/runner/my_application.cc`, `.desktop`, `.metainfo.xml`, `README.md`, `docs/ANALISE.md` e `docs/FLATHUB.md`. IDs técnicos preservados. *(Review Neon corrigiu `alt` em `README.md:2`.)* |
| **2. Domínio puro** | **ML-2.1** | ✅ | Criados `LotteryGameType`, `LotterySpec`, `PrizeTierSpec` e `PrizeTierResult`. Generalizados `DrawResult`, `Ticket`, `TicketGame`, `FavoriteGame` e `CheckResult` com retrocompatibilidade (`default megaSena`). *(Review Neon corrigiu `totalSenas`/`totalQuinas`/`totalQuadras` para incluir 2º sorteio da Dupla Sena.)* |
| | **ML-2.2** | ✅ | Generalizados `PrizeCalculator` (hipergeométrica + `0 acertos` na Lotomania + 2º sorteio da Dupla Sena), `CheckTicketUseCase`, `HistoricalCheckUseCase` (bitmask `4×30` bits cobrindo `0..119`), `BulkGameParser` e `FinancialSummaryUseCase` (`calculateMultiLottery`, `calculateByGameType`). |
| **3. Dados & v2** | **ML-3.1** | ✅ | Migração Drift **`schemaVersion: 1 → 2`**: `draws` recriada via `draws_v2` com PK composta `{gameType, contestNumber}` e colunas `secondaryNumbersJson`, `prizeTiersJson`, `secondaryPrizeTiersJson`; `gameType` adicionado em `tickets` e `favorite_games`. Teste real de upgrade com `PRAGMA user_version = 1`. |
| | **ML-3.2** | ✅ | `CaixaApiProvider`, `LoteriasCaixaApiProvider`, `GuidiApiProvider`, `ResultadoMegaProvider` e `LotteryApiService` parametrizados por `LotteryGameType`, com parse dinâmico de faixas (inclusive `1..4` e `5..8` reindexadas da Dupla Sena) e `fetchFullCompactHistory` seguro. |
| | **ML-3.3** | ✅ | Repositórios atualizados com PK composta, `watchDrawsFor` derivado do stream compartilhado `watchAllDraws()`, `activeLottery` e preços por modalidade em `SettingsRepository` (`simple_bet_price` preservado para Mega-Sena), e `BackupService` v2 retrocompatível com backups v1. |
| **4. Estado & VMs** | **ML-4.1** | ✅ | Criado `ActiveLotteryController` e adaptados `DashboardViewModel`, `TicketsViewModel`, `FavoritesViewModel`, `DrawsViewModel`, `HistoryCheckViewModel`, `FinanceViewModel` e `SettingsViewModel`. *(Review Neon corrigiu rollback otimista concorrente, merge em `syncAllLatest`, race pós-`await` em `HistoryCheckViewModel`, guarda `_isBusy` + limpeza de mensagens em `DrawsViewModel` e precedência de preços em `SettingsViewModel`.)* |
| **5. UI & Volante** | **ML-5.1** | ✅ | Tokens `LotteryAccentColors` e `AppColors.accentFor(LotteryGameType)` com contraste **WCAG AA** (light/dark), `LotteryModalityBadge`, `LotteryFilterBar` e `VolanteGrid` dinâmico (5×5, 10×5, 10×6, 10×8 e **10×10 `00–99`** na Lotomania). |
| | **ML-5.2** | ✅ | Adaptadas `DashboardView`, `LatestDrawCard`, `LatestTicketsSummarySection`, `QuickCheckSheet`, `TicketsView`, `TicketDetailView`, `TicketFormDialog` (+ subwidgets), `FavoritesView`, `DrawsView`, `DrawCard` e `ManualDrawDialog`. *(Reviews Neon corrigiram `amountPaidManuallyEdited` + `notifyListeners()` fora de `setState`, subtítulo neutro em `FavoritesView`, badge no estado vazio estreito de `LatestDrawCard` e preservação de `secondaryPrizeTiers` em `ManualDrawDialog`.)* |
| | **ML-5.3** | ✅ | Adaptadas `HistoryCheckView` (+ `CacheHeaderCard`, `ReportSummaryCard`, `WinningMatchCard`), `FinanceSettingsView` / `FinancialSummarySection` (filtro + **"Resumo por Modalidade"** clicável) e `SettingsView` / `PreferencesBackupSection` (5 preços editáveis + **"Restaurar padrões"**). *(Review Neon moveu `_syncAllPriceFields` para listener fora de `build()` e travou controles durante `isBusy`.)* |
| **6. Gate Final** | **ML-6.1** | ✅ | `flutter analyze`: **0 issues**. `flutter test`: **277/277 passando**. Auditoria de camadas: `lib/domain/` 100% Dart puro, zero imports de `data/` em `views/`, zero imports diretos de `file_picker` nas features e zero cores hex hardcoded nas features. |

---

## 3. O Que Falta / Próximos Passos

### A. Entrega e Release
- [x] Abrir Pull Request de `feat/multi-loteria` → `main` (#1 — mergeado em `main`).
- [x] Atualizar versão (`pubspec.yaml` e `linux/flatpak/io.github.reynegton.numeros_mega_sena.metainfo.xml` para `v2.0.0` e `v2.0.1`) e publicar tags/releases.
- [x] Validar os workflows de CI (`Build Android` e `Build Linux Flatpak`) nas releases `v2.0.0` e `v2.0.1` (APK e Flatpak publicados com sucesso).
- [x] Polimentos do Code Review entregues na `v2.0.1` + correção de changelog duplicado, links clicáveis, histórico fixo das últimas 5 builds, revisão completa do `README.md` e regras de IA (`AGENTS.md`, `.agents/rules/`, `CLAUDE.md`) publicados na **`v2.0.2`**.

### B. Onda 2 — Modalidades com Mecânica Extra (fora desta primeira entrega)
Também possuem API pública na Caixa/LoteriasCaixa, mas exigem campos/UI específicos além de dezenas:
- [ ] **+Milionária** (`maismilionaria`) — 6–12 de `01–50` + **2–6 Trevos (`1–6`)**.
- [ ] **Dia de Sorte** (`diadesorte`) — 7–15 de `01–31` + **Mês da Sorte (Jan–Dez)**.
- [ ] **Timemania** (`timemania`) — 10 de `01–80` + **Time do Coração (80 clubes)**.
- [ ] **Super Sete** (`supersete`) — **7 colunas independentes (`0–9`)**.
- [ ] **Loteria Federal** (`federal`) — **bilhetes de 5 dígitos** (sem volante de dezenas).

### C. Melhorias Futuras & Polimentos Não Bloqueantes (do Code Review)
- [ ] **Histórico compacto offline para demais modalidades:** hoje automático apenas na Mega-Sena (`resultadomega.com.br`); nas outras 4 o cache SQLite cresce incrementalmente conforme sincronizações/consultas. Avaliar se haverá fonte JSON compacta estável no futuro.
- [x] **Título da janela Windows:** atualizar `windows/runner/main.cpp` (ainda `L"mega_sena_conferencia"`) para `L"Loteria Conferência"`.
- [x] **Integração `FavoritesView` → `HistoryCheckView`:** atualizar `onTestInHistory` em `favorites_view.dart` e `app_router.dart` para enviar também o `gameType` junto com `numbers` (hoje envia apenas `numbers`).
- [x] **`QuickCheckSheet`:** endurecer regex de moeda opcional (rejeitar strings como `'150abc'`) e detalhar mensagem quando o 2º sorteio da Dupla Sena estiver parcialmente preenchido.
- [x] **`DrawCard`:** exibir selo `"Acumulou"` quando `tier.tier == 1 && draw.accumulated == true && (tier.winners ?? 0) == 0` (alinhado ao `LatestDrawCard`).
- [x] **`LatestTicketsSummarySection` / `_SimulatedTicketCard`:** na Lotomania, ajustar `maxHits` para destacar corretamente quando um jogo tiver `0 acertos` (premiado) ao lado de jogos não premiados.
- [x] **`FinancialSummarySection`:** simplificar `byGameType.entries.elementAt(i)` para uma única variável `entry` por iteração.
- [x] **`BackupService._ticketGameFromJson`:** trocar `map.containsKey('gameType')` por `map['gameType'] != null` para herdar o `gameType` do bilhete pai mesmo se vier `null` explícito.
- [ ] **Screenshots (`docs/screenshots/`):** atualizar as capturas de tela com a nova UI multi-modalidade e o nome **Loteria Conferência** *(texto completo do `README.md` já atualizado)*.

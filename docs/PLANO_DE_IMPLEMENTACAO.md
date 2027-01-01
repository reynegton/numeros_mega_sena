# Plano de Implementação & Evolução — Loteria Conferência

> Documento vivo e central do projeto: registra o **histórico de evolução**, a **frente atual em desenvolvimento** e o **backlog de futuros planos**, organizados por tópico. Todo novo marco, feature grande ou release deve atualizar este arquivo.

---

## Estado Atual (Resumo Vivo)

- **Branch principal:** `main`
- **Última release publicada:** **`v2.0.2`** (`v2.0.0` Onda 1 → `v2.0.1` polimentos Code Review → `v2.0.2` changelog clicável, últimas 5 builds, `README.md` e regras de IA)
- **Qualidade:** `dart analyze lib/ test/`: **0 issues** | `flutter test --coverage`: **294/294 passando** (**90.42%** de cobertura total) | `test_coverage_summary.py`: **10/10 passando**
- **Frente atual em desenvolvimento:** **Tópico 2 — Multi-Loteria** *(Onda 1 100% concluída e publicada; Onda 2 planejada)*

---

## Tópico 1 — Fundação, Redesign e Updater Android (`v1.0.0` → `v1.2.0`) ✅

Marco histórico concluído que estabeleceu a base arquitetural e visual do app:
- **`v1.0.0`:** MVP local e privado em Flutter + Drift (SQLite) para Mega-Sena (bilhetes avulso, Teimosinha e Bolão, conferência automática e manual provisória, histórico offline `resultadomega.com.br`, balanço financeiro e backup JSON/CSV).
- **`v1.1.0` / `v1.1.1`:** Refatoração arquitetural em 3 camadas isoladas (domínio 100% Dart puro, stream compartilhado de sorteios, ViewModels especializados), novo Design System (temas claro/escuro), volante em grade real `10×6`/`6×10` e empacotamento Linux Flatpak offline (GNOME 51).
- **`v1.2.0`:** Separação de **Financeiro** (`/financeiro`) e **Configurações** (`/configuracoes`) em telas/rotas dedicadas + verificação automática silenciosa de atualizações ao iniciar no Android com banner discreto dispensável.

---

## Tópico 2 — Multi-Loteria *(Frente Atual — Onda 1 ✅ | Onda 2 📋)*

### 2.1 Contexto e Decisões Arquiteturais
- **Renomeação segura:** alterado apenas o nome de exibição para **`Loteria Conferência`** (Android, Linux/GTK, Windows, Flatpak, Flutter, README e docs), preservando identificadores técnicos (`applicationId`, Flatpak ID `io.github.reynegton.numeros_mega_sena`, banco SQLite `mega_sena_conferencia` e `name:` em `pubspec.yaml`).
- **Onda 1 (núcleo numérico puro — entregue na `v2.0.0`):**

| Modalidade | Slug API | Volante (físico) | Aposta | Sorteio | Faixas premiadas | Preço base inicial |
| :--- | :--- | :---: | :---: | :---: | :--- | :---: |
| **Mega-Sena** | `megasena` | `01–60` | 6–20 | 6 | 6, 5, 4 | R\$ 6,00 |
| **Lotofácil** | `lotofacil` | `01–25` | 15–20 | 15 | 15, 14, 13, 12, 11 | R\$ 3,50 |
| **Quina** | `quina` | `01–80` | 5–15 | 5 | 5, 4, 3, 2 | R\$ 3,00 |
| **Lotomania** | `lotomania` | **`00–99`** | 50 | 20 | 20, 19, 18, 17, 16, 15, **0** | R\$ 3,00 |
| **Dupla Sena** | `duplasena` | `01–50` | 6–15 | 6 (×2) | 6, 5, 4, 3 *(1º e 2º sorteio)* | R\$ 3,00 |

- **Lotomania fiel ao físico:** armazenamento e exibição em **`00–99`** (grade `10×10` no desktop), exatamente como no volante da lotérica e no payload da Caixa.
- **UX híbrida:** consolidada no Início, Bilhetes, Favoritos e Financeiro (com `LotteryModalityBadge`, `LotteryFilterBar` e card **Resumo por Modalidade**); filtrada por modalidade obrigatória em Sorteios e Histórico (`LotteryFilterBar.requiredLottery`); lista compacta de preços editáveis por modalidade + *Restaurar padrões* em Configurações.
- **Fontes de API (fallback sequencial):**
  1. `https://servicebus2.caixa.gov.br/portaldeloterias/api/{slug}[/{concurso}]`
  2. `https://loteriascaixa-api.herokuapp.com/api/{slug}/latest` (e `/{concurso}`)
  3. `https://api.guidi.dev.br/loteria/{slug}/ultimo` (e `/{concurso}`)
  4. `https://resultadomega.com.br/api/concursos.json` *(exclusivo para histórico compacto offline da Mega-Sena)*

### 2.2 Onda 1 — Entregas Concluídas (`v2.0.0` → `v2.0.2`)

| Etapa | Microtask | Status | Entregas principais e revisões |
| :--- | :--- | :---: | :--- |
| **1. Rebranding** | **ML-1.1** | ✅ | Display name atualizado para **`Loteria Conferência`** em Android, Linux, Windows, Flatpak, Flutter, README e docs. IDs técnicos preservados. |
| **2. Domínio puro** | **ML-2.1** | ✅ | Criados `LotteryGameType`, `LotterySpec`, `PrizeTierSpec` e `PrizeTierResult`. Generalizados `DrawResult`, `Ticket`, `TicketGame`, `FavoriteGame` e `CheckResult` com retrocompatibilidade (`default megaSena`). |
| | **ML-2.2** | ✅ | Generalizados `PrizeCalculator` (hipergeométrica + `0 acertos` na Lotomania + 2º sorteio da Dupla Sena), `CheckTicketUseCase`, `HistoricalCheckUseCase` (bitmask `4×30` bits cobrindo `0..119`), `BulkGameParser` e `FinancialSummaryUseCase`. |
| **3. Dados & v2** | **ML-3.1** | ✅ | Migração Drift **`schemaVersion: 1 → 2`**: `draws` recriada via `draws_v2` com PK composta `{gameType, contestNumber}` e colunas secundárias; `gameType` em `tickets` e `favorite_games`. |
| | **ML-3.2** | ✅ | `CaixaApiProvider`, `LoteriasCaixaApiProvider`, `GuidiApiProvider`, `ResultadoMegaProvider` e `LotteryApiService` parametrizados por `LotteryGameType` (inclusive faixas `1..4` e `5..8` reindexadas na Dupla Sena). |
| | **ML-3.3** | ✅ | Repositórios com PK composta, `watchDrawsFor` sobre stream compartilhado, `activeLottery` e preços por modalidade em `SettingsRepository`, e `BackupService` v2 retrocompatível com v1. |
| **4. Estado & VMs** | **ML-4.1** | ✅ | Criado `ActiveLotteryController` e adaptados todos os ViewModels (`Dashboard`, `Tickets`, `Favorites`, `Draws`, `HistoryCheck`, `Finance`, `Settings`). |
| **5. UI & Volante** | **ML-5.1–5.3** | ✅ | Tokens `LotteryAccentColors` WCAG AA, `LotteryModalityBadge`, `LotteryFilterBar`, `VolanteGrid` dinâmico (5×5 até 10×10 `00–99`) e todas as 7 telas adaptadas. |
| **6. Release & Polimentos** | **`v2.0.0`–`v2.0.2`** | ✅ | PR #1 mergeado na `main`; CI Android + Linux Flatpak verdes; polimentos do Code Review na `v2.0.1` (título Windows, `FavoritesView → HistoryCheckView` com `gameType`, regex estrita de moeda, 2º sorteio parcial Dupla Sena, `0 acertos` Lotomania, selo `"Acumulou"` no `DrawCard`, `BackupService` com `gameType: null`); changelog clicável sem duplicação + histórico fixo das últimas 5 builds + `README.md` + `AGENTS.md` na `v2.0.2`. |

### 2.3 Onda 2 — Modalidades com Mecânica Extra *(Planejada)*
Também possuem API pública na Caixa/LoteriasCaixa, mas exigem campos/UI específicos além de dezenas:
- [ ] **+Milionária** (`maismilionaria`) — 6–12 de `01–50` + **2–6 Trevos (`1–6`)**.
- [ ] **Dia de Sorte** (`diadesorte`) — 7–15 de `01–31` + **Mês da Sorte (Jan–Dez)**.
- [ ] **Timemania** (`timemania`) — 10 de `01–80` + **Time do Coração (80 clubes)**.
- [ ] **Super Sete** (`supersete`) — **7 colunas independentes (`0–9`)**.
- [ ] **Loteria Federal** (`federal`) — **bilhetes de 5 dígitos** (sem volante de dezenas).

---

## Tópico 3 — Melhorias Transversais & Backlog Geral

Itens fora de uma onda específica que podem ser puxados a qualquer momento:
- [ ] **Screenshots (`docs/screenshots/`):** atualizar capturas de tela desktop e mobile com a nova UI multi-modalidade e o nome **Loteria Conferência**.
- [ ] **Histórico compacto offline para demais modalidades:** hoje automático apenas na Mega-Sena (`resultadomega.com.br`); nas outras 4 o cache SQLite cresce incrementalmente conforme sincronizações/consultas. Avaliar fonte JSON compacta estável no futuro.

---

## Tópico 4 — Qualidade, Esteira de Testes, Integração e Cobertura *(Fase 1 ✅ | Fase 2 Opcional)*

### 4.1 Diagnóstico Atual da Esteira (CI)
- **Quality Gate reutilizável** (`.github/workflows/quality-gate.yml`): executa `flutter analyze`, `flutter test --coverage` e publica o resumo de cobertura (`scripts/coverage_summary.py`) no Job Summary.
- **Build Android** (`.github/workflows/android-build.yml`) e **Build Linux Flatpak** (`.github/workflows/linux-flatpak.yml`): ambos dependem do workflow reutilizável `quality-gate.yml`, bloqueando geração e publicação de artefatos caso análise ou testes falhem.
- **Cobertura e testes de integração E2E:** medidos via `coverage_summary.py` (`lcov.info`) e suíte E2E Fase 1 em `test/integration/`.

### 4.2 Plano de Evolução
- [x] **Gate obrigatório de testes antes de qualquer build/release:** unificar ou condicionar os builds (Android e Linux Flatpak) a um job/etapa de qualidade (`flutter analyze` + `flutter test --coverage`), bloqueando geração e publicação de artefatos caso qualquer teste falhe.
- **Testes de integração ponta a ponta (E2E):**
  - [x] *Fase 1 (rápida, zero dependências extras, sem impacto no Flatpak offline):* suíte `test/integration/` montando `MegaSenaApp` completo com `AppDatabase.forTesting(NativeDatabase.memory())`, `MockClient` e fakes de plataforma, cobrindo jornadas completas (cadastro multi-modalidade → sincronização de sorteio → conferência e prêmio → Financeiro → exportação/restauração Backup v2 → Favorito para Histórico → fluxo de update Android) rodando direto na esteira.
  - [ ] *Fase 2 (opcional):* `integration_test` nativo no runner Linux via `xvfb-run` (`flutter test integration_test -d linux`), avaliando impacto em `pubspec.lock` / `pubspec-sources.json`.
- [x] **Cobertura de testes (`lcov.info`) e visibilidade no projeto:**
  - Rodar `flutter test --coverage` na esteira, ignorando arquivos gerados (`*.g.dart`).
  - Script leve `scripts/coverage_summary.py` (com 10/10 testes em `scripts/test_coverage_summary.py`) para calcular cobertura total e por camada (`domain/` **95.89%**, `data/` **86.36%**, `ui/` **90.86%**, `outros` **93.88%**, total **90.42%**), publicar tabela no **GitHub Actions Job Summary** (`$GITHUB_STEP_SUMMARY`) e validar piso mínimo.
  - Exibir a cobertura atual no `README.md` (seção de qualidade e cobertura) e no resumo vivo deste documento.

---

## Tópico 5 — Distribuição e Auto-Update Windows (GitHub Actions + Inno Setup) *(Planejado)*

- [ ] **Metadados e ícone Windows:** atualizar `windows/runner/Runner.rc` (nome/descrição **Loteria Conferência**) e garantir `windows/runner/resources/app_icon.ico` atualizado a partir de `assets/icon/app_icon.png`.
- [ ] **Instalador Inno Setup 6 (`windows/installer/loteria_conferencia.iss`):**
  - Instalação por usuário (`PrivilegesRequired=lowest`, sem exigir administrador/UAC e sem certificado pago), atalho no Menu Iniciar/Área de Trabalho, desinstalador nativo e preservação do banco SQLite local.
  - Gerar `loteria-conferencia-setup-x64.exe` recebendo a versão da tag via `/DMyAppVersion=...` no `ISCC.exe`.
- [ ] **Workflow `.github/workflows/windows-build.yml` (`runs-on: windows-latest`):**
  - Compilar `flutter build windows --release` (com `--build-name` e `--build-number` derivados da tag `v*`, condicionado ao gate de testes do Tópico 4).
  - Gerar e publicar **ambos** nas **GitHub Releases** em tags `v*` (sem `generate_release_notes: true`): instalador `loteria-conferencia-setup-x64.exe` (Inno Setup) e portável `loteria-conferencia-windows-x64.zip`.
- [ ] **Atualização in-app e verificação automática ao iniciar (Android + Windows):**
  - Generalizar a plataforma do `AppUpdateService` / `AppUpdateViewModel` para suportar **Android (APK)** e **Windows (`*-setup-x64.exe`)**, mantendo desativado no Linux Flatpak.
  - Garantir **verificação automática silenciosa ao abrir o app** nas duas plataformas (Android já possui via `checkForUpdatesSilently()` + `AppBanner` no `AppShell`; estender para Windows com leitura da versão do executável, download em streaming do instalador `.exe`, abertura do Inno Setup e encerramento limpo do app para atualização por cima).
  - Avaliar/adicionar preferência opcional *"Verificar atualizações ao iniciar"* (ligada por padrão) em **Configurações** e exibir histórico fixo das últimas 5 builds também no Windows.
- [ ] **Documentação:** adicionar instruções de download/instalação Windows (incluindo nota sobre aviso do Windows SmartScreen sem *Code Signing*) no `README.md`.

---

## Tópico 6 — Preparação para Hub Público de Releases (Repo Privado) *(Planejado — Preparação)*

Preparar o app e o CI para, no futuro, permitir privatizar o repositório de código e publicar os binários em um repositório público centralizado de releases (compartilhado com outros projetos), **sem migrar ainda**:
- [ ] **Filtro por prefixo de tag no `AppUpdateService`:** aceitar `tagPrefix` configurável (ex.: aceitar tanto `v*` atual quanto `loteria-v*` no futuro), buscando via `/releases` filtrado por prefixo em vez de depender exclusivamente de `/releases/latest` global do repositório.
- [ ] **Configuração centralizada do alvo de releases:** parametrizar `repoOwner`, `repoName` e `tagPrefix` (e futuramente suporte opcional a manifesto estático `latest.json` no GitHub Pages para evitar rate limit de 60 req/h por IP).
- [ ] **Otimização de minutos do CI (quando privatizar):** manter `analyze` + `test` em `push`/`PR` e disparar builds pesados (Android, Flatpak, Windows) somente em tags `v*` / `workflow_dispatch`; preparar suporte a `RELEASES_REPO_TOKEN` + `repository:` no `softprops/action-gh-release@v2` para o momento da migração.
- [ ] *(Novos tópicos e planos futuros entram como **Tópico 7**, **Tópico 8**, etc. abaixo desta linha.)*

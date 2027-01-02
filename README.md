<p align="center">
  <img src="assets/icon/app_icon.png" alt="Ícone Loteria Conferência" width="96" />
</p>

<h1 align="center">Loteria Conferência</h1>

<p align="center">
  Aplicativo multiplataforma em <strong>Flutter</strong> (<strong>Android</strong>, <strong>Linux</strong> e <strong>Windows</strong>) para cadastro, gerenciamento e conferência de apostas das loterias da Caixa (<strong>Mega-Sena</strong>, <strong>Lotofácil</strong>, <strong>Quina</strong>, <strong>Lotomania</strong> e <strong>Dupla Sena</strong>) — 100% local, privado, com conferência histórica offline, cálculo combinatório exato e backup JSON/CSV.
</p>

<p align="center">
  <a href="https://github.com/reynegton/numeros_mega_sena/releases/latest">
    <img src="https://img.shields.io/github/v/release/reynegton/numeros_mega_sena?label=release&color=007B4A" alt="Latest Release" />
  </a>
  <a href="https://github.com/reynegton/numeros_mega_sena/actions/workflows/android-build.yml">
    <img src="https://github.com/reynegton/numeros_mega_sena/actions/workflows/android-build.yml/badge.svg" alt="Build Android" />
  </a>
  <a href="https://github.com/reynegton/numeros_mega_sena/actions/workflows/linux-flatpak.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/reynegton/numeros_mega_sena/linux-flatpak.yml?label=Build%20Linux%20Flatpak" alt="Build Linux Flatpak" />
  </a>
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white" alt="Flutter 3.50" />
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT License" />
  </a>
</p>

---

## Capturas de tela

### Desktop (Tema Claro e Tema Escuro)

| Início — Tema Claro | Início — Tema Escuro |
| :---: | :---: |
| ![Início desktop tema claro](docs/screenshots/desktop-dashboard-light.png) | ![Início desktop tema escuro](docs/screenshots/desktop-dashboard-dark.png) |

| Meus Bilhetes | Conferência Histórica Offline |
| :---: | :---: |
| ![Meus Bilhetes desktop](docs/screenshots/desktop-tickets.png) | ![Conferência Histórica desktop](docs/screenshots/desktop-history.png) |

### Mobile (Android)

| Início | Novo Bilhete (Volante 01–60) |
| :---: | :---: |
| <img src="docs/screenshots/mobile-dashboard.png" alt="Início mobile" width="300" /> | <img src="docs/screenshots/mobile-volante.png" alt="Volante mobile 01-60" width="300" /> |

> *Capturas geradas com dados demonstrativos para ilustrar o layout do aplicativo (novas capturas multi-modalidade em preparação).*

---

## Modalidades suportadas

| Modalidade | Volante | Aposta | Sorteio | Faixas premiadas |
| :--- | :---: | :---: | :---: | :--- |
| **Mega-Sena** | `01–60` (`10×6` / `6×10`) | 6–20 | 6 | 6, 5, 4 |
| **Lotofácil** | `01–25` (`5×5`) | 15–20 | 15 | 15, 14, 13, 12, 11 |
| **Quina** | `01–80` (`10×8` / `8×10`) | 5–15 | 5 | 5, 4, 3, 2 |
| **Lotomania** | **`00–99`** (`10×10`) | 50 | 20 | 20, 19, 18, 17, 16, 15 e **0 acertos** |
| **Dupla Sena** | `01–50` (`10×5` / `5×10`) | 6–15 | 6 (×2) | 6, 5, 4, 3 *(1º e 2º sorteios)* |

---

## Funcionalidades

- **Apostas completas multi-modalidade**
  - **Simples e múltiplas** com custo teórico automático (preço base editável por modalidade) e **cálculo combinatório exato** por faixa (hipergeométrica, `0 acertos` na Lotomania e 1º/2º sorteios na Dupla Sena).
  - **Teimosinha** (concursos consecutivos por modalidade) e **Bolão** com divisão proporcional de cotas (`myShares / totalShares`) e valor efetivamente pago editável.
  - **Jogos Favoritos** com modalidade própria, reutilizáveis para conferência e testes históricos (enviando dezenas + modalidade direto para o Histórico, isolados do balanço financeiro).
- **Conferência rápida e manual ("Modo Ansiedade")**
  - **Simulação instantânea sem salvar**: digite as dezenas sorteadas (incluindo 2º sorteio na Dupla Sena) e confira imediatamente contra seus bilhetes ativos e favoritos sem gravar no banco.
  - **Resultado manual provisório**: cadastre o sorteio antes das APIs atualizarem (com selo *Manual / Provisório*); quando o resultado oficial chega, o app substitui automaticamente e alerta se houver divergência de dezenas.
- **Volante dinâmico e entrada rápida em lote**
  - Volante interativo adaptado à grade física de cada modalidade (incluindo `00–99` na Lotomania) com surpresinha aleatória.
  - Parser de texto/CSV em lote aceitando múltiplos separadores, rótulos opcionais e comentários.
- **APIs públicas com fallback e histórico offline**
  - Sincronização consolidada (*Sincronizar todas*) ou por modalidade com fallback sequencial entre fontes públicas.
  - Carga compacta de **3.099+ concursos da Mega-Sena desde 1996** em SQLite local e cache incremental para as demais modalidades, com conferência histórica instantânea via bitmask `4×30` bits (cobrindo `00–99`).
- **Financeiro, Configurações, backup e atualizações**
  - **Financeiro (`/financeiro`):** visão consolidada + filtro por modalidade/tipo, card **Resumo por Modalidade** clicável, total investido, prêmios recebidos (proporcionais em bolões), saldo líquido, ROI e alerta de rateios pendentes.
  - **Configurações (`/configuracoes`):** preços base editáveis por modalidade (com botão *Restaurar padrões*), tema, exportação/restauração de **backup JSON v2** (retrocompatível com v1) e exportação de bilhetes em **CSV**.
  - **Atualização automática in-app no Android** via GitHub Releases: verificação silenciosa ao iniciar com banner discreto dispensável, changelog com links clicáveis, download em streaming e abertura do instalador nativo. No Linux/Desktop a seção fica oculta, pois as atualizações são gerenciadas pelo Flatpak.
- **Interface responsiva e Design System**
  - Material 3 com paleta por modalidade (contraste WCAG AA) em temas claro (`#F6F7F6`) e escuro (`#0E1110`), navegação híbrida para 7 telas (`NavigationBar` com 4 abas + drawer *"Mais"* no mobile; sidebar recolhível / `NavigationRail` no desktop).

---

## Fontes de dados (APIs)

| Prioridade | Fonte | Uso |
| :--- | :--- | :--- |
| **Primária** | `servicebus2.caixa.gov.br` | Último concurso e concursos específicos das 5 modalidades (com rateio completo) |
| **Fallback 1** | `loteriascaixa-api.herokuapp.com` | Reserva automática em caso de falha/timeout da Caixa (todas as 5 modalidades) |
| **Fallback 2** | `api.guidi.dev.br` | Segunda reserva automática (todas as 5 modalidades) |
| **Histórico compacto** | `resultadomega.com.br/api/concursos.json` | Carga compacta (~120 KB) com todos os concursos da Mega-Sena desde 1996 |
| **Plano B** | Entrada manual | Conferência imediata quando as APIs atrasam ou ficam fora do ar |

---

## Download e Instalação

Acesse a página de [**Releases**](https://github.com/reynegton/numeros_mega_sena/releases/latest) e baixe o pacote da sua plataforma:

### Android
- Baixe **`mega-sena-conferencia-release.apk`** (assinado com chave de release fixa para permitir atualizações por cima mantendo os dados locais).
- Após instalado, novas versões podem ser verificadas em **Configurações → Atualizações do aplicativo**.

### Linux (Flatpak)
- Baixe **`io.github.reynegton.numeros_mega_sena-x86_64.flatpak`** e instale para o usuário atual:

```bash
flatpak install --user io.github.reynegton.numeros_mega_sena-x86_64.flatpak
flatpak run io.github.reynegton.numeros_mega_sena
```

Para detalhes de empacotamento e submissão ao Flathub, consulte [docs/FLATHUB.md](docs/FLATHUB.md).

---

## Arquitetura

O projeto segue uma arquitetura em camadas com **MVVM** (`Provider` + `ChangeNotifier`) e **GoRouter**:

```text
lib/
├── domain/                  # Dart puro (sem Flutter, Drift ou HTTP)
│   ├── models/              # LotteryGameType/LotterySpec, entidades imutáveis e faixas
│   └── use_cases/           # Combinatória, conferência, parser em lote, histórico e balanço
├── data/                    # Persistência local e integrações externas
│   ├── database/            # AppDatabase (Drift schema v2 com PK composta) e tabelas SQLite
│   ├── repositories/        # Draws (stream compartilhado), Tickets, Favorites e Settings
│   └── services/            # APIs HTTP multi-modalidade, backup JSON v2/CSV e updater Android
└── ui/                      # Apresentação (Flutter + Material 3)
    ├── core/                # Tema, tokens por modalidade, ActiveLotteryController, rotas e widgets
    └── features/            # dashboard, tickets, favorites, draws, history, finance e settings
```

---

## Ambiente de Desenvolvimento (Dev Container)

Toda a stack (Flutter `3.50.4` / Dart `3.14.4`, OpenJDK 21, Android SDK 36 e toolchain Linux Desktop GTK) roda isolada em um **Dev Container** compatível com **Podman** (rootless + SELinux Enforcing) e **Docker**.

| Comando | Descrição |
| :--- | :--- |
| `./scripts/dev.sh build` | Constrói a imagem do Dev Container |
| `./scripts/dev.sh shell` | Abre um shell `bash` interativo no container |
| `./scripts/dev.sh run <cmd...>` | Executa um comando em `/workspace` dentro do container |
| `./scripts/dev.sh doctor` | Executa `flutter doctor -v` |
| `./scripts/dev.sh analyze` | Executa `flutter analyze` |
| `./scripts/dev.sh test` | Executa a suíte de testes (`flutter test`) |

Exemplos úteis:

```bash
# Validar código e testes
./scripts/dev.sh analyze
./scripts/dev.sh test

# Gerar build local Linux em debug / release
./scripts/dev.sh run flutter build linux --debug
./scripts/dev.sh run flutter build linux --release

# Regenerar e validar fontes offline do Flatpak após alterar pubspec.lock
python3 scripts/generate-flathub-sources.py
python3 scripts/generate-flathub-sources.py --check
```

---

## Qualidade e Cobertura

- **Análise estática:** `dart analyze lib/ test/` sem issues.
- **Testes automatizados:** **298/298 testes Flutter** (incluindo suíte E2E Fase 1 em `test/integration/`) + **10/10 testes Python** do resumidor de cobertura.
- **Gate de CI:** os builds Android e Linux Flatpak dependem da etapa de qualidade (`flutter analyze` + `flutter test --coverage`).

### Cobertura de Testes (LCOV)

| Camada | Arquivos | Cobertas | Total | Cobertura |
| :--- | ---: | ---: | ---: | ---: |
| `domain/` | 12 | 536 | 559 | 95.89% |
| `data/` | 14 | 1260 | 1459 | 86.36% |
| `ui/` | 47 | 5267 | 5797 | 90.86% |
| `outros` | 1 | 92 | 98 | 93.88% |
| **Total** | **74** | **7155** | **7913** | **90.42%** |

---

## CI/CD (GitHub Actions)

- **Quality Gate** ([`.github/workflows/quality-gate.yml`](.github/workflows/quality-gate.yml)): roda automaticamente em `push` e `pull_request` para `main` (além de ser reutilizado via `workflow_call` pelos builds), executando `flutter analyze`, `flutter test --coverage` e o resumo de cobertura (`scripts/coverage_summary.py`) no Job Summary.
- **Build Android** ([`.github/workflows/android-build.yml`](.github/workflows/android-build.yml)): dispara em tags `v*` e `workflow_dispatch` com `needs: quality`, assina o APK de release com keystore fixa via secrets (`ANDROID_KEYSTORE_*`), gera o artefato `mega-sena-conferencia-android-apk` e publica nas **Releases** (com `--build-name` e `--build-number` derivados da tag), com suporte opcional a hub externo via `vars.RELEASES_REPO` e `secrets.RELEASES_REPO_TOKEN`.
- **Build Linux Flatpak** ([`.github/workflows/linux-flatpak.yml`](.github/workflows/linux-flatpak.yml)): dispara em tags `v*` e `workflow_dispatch` com `needs: quality`, valida sincronismo de `pubspec-sources.json`, compila o Flatpak offline em sandbox (`flatpak-builder --sandbox`), roda `appstreamcli` / `flatpak-builder-lint`, gera o bundle `io.github.reynegton.numeros_mega_sena-x86_64.flatpak` e publica nas **Releases**, com suporte opcional a hub externo via `vars.RELEASES_REPO` e `secrets.RELEASES_REPO_TOKEN`.

---

## Documentação e Licença

- Plano de implementação, histórico de evolução e backlog: [docs/PLANO_DE_IMPLEMENTACAO.md](docs/PLANO_DE_IMPLEMENTACAO.md)
- Análise técnica, regras de negócio e precisão matemática: [docs/ANALISE.md](docs/ANALISE.md)
- Empacotamento Flatpak e checklist Flathub: [docs/FLATHUB.md](docs/FLATHUB.md)
- Licença: [MIT](LICENSE)

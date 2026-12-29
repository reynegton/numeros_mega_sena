<p align="center">
  <img src="assets/icon/app_icon.png" alt="Ícone Mega-Sena Conferência" width="96" />
</p>

<h1 align="center">Mega-Sena Conferência</h1>

<p align="center">
  Aplicativo multiplataforma em <strong>Flutter</strong> (<strong>Android</strong>, <strong>Linux</strong> e <strong>Windows</strong>) para cadastro, gerenciamento e conferência de apostas da <strong>Mega-Sena</strong> — 100% local, privado, com conferência histórica offline, cálculo combinatório exato e backup JSON/CSV.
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

> *Capturas geradas com dados demonstrativos para ilustrar o layout real do aplicativo (`v1.1.0`).*

---

## Funcionalidades

- **Modalidades completas de aposta**
  - **Simples e múltiplas (6 a 20 dezenas)** com custo teórico automático e **cálculo combinatório exato** de Sena, Quina e Quadra ($\binom{k}{r}\binom{n-k}{6-r}$).
  - **Teimosinha** (atalhos para `2, 3, 4, 6, 8, 9, 12` concursos consecutivos).
  - **Bolão** com divisão proporcional de cotas (`myShares / totalShares`) e valor efetivamente pago editável.
  - **Jogos Favoritos** reutilizáveis para conferência e testes históricos (isolados do balanço financeiro até serem convertidos em bilhete).
- **Conferência rápida e manual ("Modo Ansiedade")**
  - **Simulação instantânea sem salvar**: digite as 6 dezenas sorteadas e confira imediatamente contra seus bilhetes ativos e favoritos sem gravar no banco.
  - **Resultado manual provisório**: cadastre o sorteio antes das APIs atualizarem (com selo *Manual / Provisório*); quando o resultado oficial chega, o app substitui automaticamente e alerta se houver divergência de dezenas.
- **Volante real e entrada rápida em lote**
  - Volante interativo em grade real (`10×6` no desktop e `6×10` no mobile) com surpresinha aleatória.
  - Parser de texto/CSV em lote aceitando múltiplos separadores, rótulos opcionais e comentários.
- **APIs públicas com fallback e histórico offline**
  - Sincronização automática com fallback sequencial entre fontes públicas.
  - Carga compacta de **3.099+ concursos desde 1996** em SQLite local para conferência histórica instantânea via bitmask duplo de 30 bits.
- **Balanço financeiro, backup e atualizações**
  - Total investido, prêmios recebidos (proporcionais em bolões), saldo líquido, ROI e alerta de rateios pendentes.
  - Exportação e restauração de **backup JSON versionado** e exportação de bilhetes em **CSV**.
  - **Atualização automática in-app no Android** via GitHub Releases (download em streaming e abertura do instalador nativo). No Linux/Desktop a opção fica oculta, pois as atualizações são gerenciadas pelo Flatpak.
- **Interface responsiva e Design System**
  - Material 3 com superfícies neutras em temas claro (`#F6F7F6`) e escuro (`#0E1110`), navegação híbrida (`NavigationBar` + drawer *"Mais"* no mobile; sidebar recolhível / `NavigationRail` no desktop).

---

## Fontes de dados (APIs)

| Prioridade | Fonte | Uso |
| :--- | :--- | :--- |
| **Primária** | `servicebus2.caixa.gov.br` | Último concurso e concursos específicos (com rateio completo) |
| **Fallback 1** | `loteriascaixa-api.herokuapp.com` | Reserva automática em caso de falha/timeout da Caixa |
| **Fallback 2** | `api.guidi.dev.br` | Segunda reserva automática |
| **Histórico compacto** | `resultadomega.com.br/api/concursos.json` | Carga compacta (~120 KB) com todos os concursos desde 1996 |
| **Plano B** | Entrada manual | Conferência imediata quando as APIs atrasam ou ficam fora do ar |

---

## Download e Instalação

Acesse a página de [**Releases**](https://github.com/reynegton/numeros_mega_sena/releases/latest) e baixe o pacote da sua plataforma:

### Android
- Baixe **`mega-sena-conferencia-release.apk`** (assinado com chave de release fixa para permitir atualizações por cima mantendo os dados locais).
- Após instalado, novas versões podem ser verificadas em **Financeiro → Atualizações do aplicativo**.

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
│   ├── models/              # Entidades imutáveis e value objects
│   └── use_cases/           # Combinatória, conferência, parser em lote, histórico e balanço
├── data/                    # Persistência local e integrações externas
│   ├── database/            # AppDatabase e tabelas SQLite (Drift)
│   ├── repositories/        # Draws (stream compartilhado), Tickets, Favorites e Settings
│   └── services/            # APIs HTTP com fallback, backup JSON/CSV e updater Android
└── ui/                      # Apresentação (Flutter + Material 3)
    ├── core/                # Tema, tokens semânticos, rotas, navegação e widgets reutilizáveis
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

## CI/CD (GitHub Actions)

- **Build Android** ([`.github/workflows/android-build.yml`](.github/workflows/android-build.yml)): executa `flutter analyze`, `flutter test`, assina o APK de release com keystore fixa via secrets (`ANDROID_KEYSTORE_*`), gera o artefato `mega-sena-conferencia-android-apk` e publica automaticamente nas **Releases** em tags `v*` (com `--build-name` e `--build-number` derivados da tag).
- **Build Linux Flatpak** ([`.github/workflows/linux-flatpak.yml`](.github/workflows/linux-flatpak.yml)): valida sincronismo de `pubspec-sources.json`, compila o Flatpak offline em sandbox (`flatpak-builder --sandbox`), roda `appstreamcli` / `flatpak-builder-lint`, gera o bundle `io.github.reynegton.numeros_mega_sena-x86_64.flatpak` e publica nas **Releases** em tags `v*`.

---

## Documentação e Licença

- Análise técnica, regras de negócio e precisão matemática: [docs/ANALISE.md](docs/ANALISE.md)
- Empacotamento Flatpak e checklist Flathub: [docs/FLATHUB.md](docs/FLATHUB.md)
- Licença: [MIT](LICENSE)

# Análise Consolidada — Mega-Sena Conferência

## 1. Visão Geral

Aplicativo multiplataforma em **Flutter** (**Android**, **Windows** e **Linux**) para cadastro, gerenciamento e conferência de apostas da **Mega-Sena**, com armazenamento **100% local** no dispositivo (sem login, simples e privado) e suporte a **backup/exportação** (`.json` versionado e relatório `.csv`).

- **Desenvolvimento isolado:** toda a stack (Flutter 3.50.4 / Dart 3.14.4, OpenJDK 21, Android SDK e toolchain Linux Desktop GTK) roda dentro de um **Dev Container** compatível com **Podman** (rootless + SELinux Enforcing) e **Docker**.

---

## 2. Estratégia de Dados e APIs (Offline-First + Fallback)

Como o aplicativo roda de forma nativa (Android, Windows, Linux), ele não sofre bloqueio de CORS e consulta os endpoints diretamente do dispositivo:

| Prioridade | Fonte | Uso |
| :--- | :--- | :--- |
| **Primária** | `https://servicebus2.caixa.gov.br/portaldeloterias/api/megasena[/{concurso}]` | Último concurso e concursos específicos (dezenas, ordem do sorteio, data, acumulado, próximo concurso e rateio completo de Sena/Quina/Quadra). |
| **Fallback 1** | `https://loteriascaixa-api.herokuapp.com/api/megasena/latest` (e `/{concurso}`) | Reserva automática caso a Caixa apresente falha, bloqueio ou timeout. |
| **Fallback 2** | `https://api.guidi.dev.br/loteria/megasena/ultimo` (e `/{concurso}`) | Segunda reserva automática. |
| **Histórico completo** | `https://resultadomega.com.br/api/concursos.json` | Carga compacta (~120 KB) com todos os **3.099+ concursos desde 1996** (`[concurso, data, dezenas]`) para conferência histórica instantânea e offline. |
| **Plano B Manual** | Entrada manual no app | Conferência imediata quando as APIs atrasam ou ficam indisponíveis. |

- **Cache permanente local (SQLite):** concursos oficiais encerrados não sofrem alteração; após baixados, ficam armazenados localmente.

---

## 3. Conferência Manual / Provisória & Simulação ("Modo Ansiedade")

Pensado para o momento logo após o sorteio, quando a pessoa já assistiu/leu as 6 dezenas e quer conferir imediatamente antes de as APIs atualizarem:

### Modo 1 — Resultado Manual / Provisório
- Cadastro rápido informando apenas:
  - **Número do concurso** (pré-sugerido automaticamente como `último + 1`).
  - **6 dezenas sorteadas** (sem repetição, `01` a `60`).
  - **Valores de rateio opcionais** (Sena, Quina e Quadra podem ficar em branco).
- Confere imediatamente todos os bilhetes vigentes e jogos favoritos, mostrando a quantidade de **Senas, Quinas e Quadras** acertadas.
- Exibido com selo visual **`Manual / Provisório`** (e marcação de *aguardando rateio oficial* caso haja prêmio sem valores preenchidos).
- Quando a sincronização com a API obtiver o resultado oficial daquele concurso:
  - Substitui automaticamente o registro provisório pelo oficial (com rateio completo e data/ordem do sorteio).
  - **Alerta de divergência:** compara as 6 dezenas digitadas manualmente com as oficiais (`DrawResult.compareWith`) e avisa claramente se houver diferença.

### Modo 2 — Simular / Testar sem Salvar
- Permite digitar 6 dezenas e ver instantaneamente os acertos contra todos os **bilhetes ativos** e **favoritos**, **sem gravar nada no banco** e **sem alterar o balanço financeiro**.
- O usuário pode, opcionalmente, promover a simulação para **Resultado Manual / Provisório** em um clique.

---

## 4. Regras de Negócio e Precisão Matemática

### 4.1 Apostas e Custos
- Cada jogo aceita de **6 a 20 dezenas** únicas no intervalo **`01` a `60`**.
- Valor base da aposta simples é configurável — padrão oficial **R$ 6,00** (vigente desde julho/2025, concurso 2.887).
- Custo teórico automático de um jogo com `n` dezenas:
  $$\text{custo}(n) = \binom{n}{6} \times \text{valorBase}$$
- Custo teórico de um bilhete com vários jogos e `m` concursos (Teimosinha): soma do custo dos jogos multiplicado por `m`.
- O campo **`amountPaid` (valor efetivamente pago)** é sempre editável por bilhete para refletir apostas antigas (ex.: R$ 5,00) ou bolões com taxa de serviço da lotérica (até 35%).

### 4.2 Cálculo Combinatório Exato de Prêmios
Para um jogo com `n` dezenas (`6 <= n <= 20`) e `k` acertos no sorteio, a quantidade de prêmios em cada faixa `r ∈ {4, 5, 6}` é exata:

$$\text{qtd}(r) = \binom{k}{r} \times \binom{n - k}{6 - r}$$

Exemplos oficiais validados:
- **7 dezenas, 5 acertos:** `2 Quinas + 5 Quadras`
- **7 dezenas, 6 acertos:** `1 Sena + 6 Quinas`
- **8 dezenas, 6 acertos:** `1 Sena + 12 Quinas + 15 Quadras`
- **10 dezenas, 6 acertos:** `1 Sena + 24 Quinas + 90 Quadras`

### 4.3 Sena Acumulada
Quando um jogo atinge 6 acertos em concurso cuja Sena acumulou (`accumulated == true` ou `senaPrize == 0` com `0` ganhadores), o sistema exibe alerta específico (`senaAccumulatedWarning = true`) em vez de apresentar apenas `R$ 0,00`.

### 4.4 Separação entre Favoritos e Bilhetes
- **Jogo Favorito (`FavoriteGame`):** modelo reutilizável de dezenas para conferência rápida e testes históricos. **Não entra no balanço financeiro** até ser convertido em bilhete apostado (`toTicket`).
- **Bilhete (`Ticket`):** unifica todas as modalidades no mesmo modelo:
  - **Avulso:** `contestCount = 1`.
  - **Teimosinha:** `contestCount > 1` (atalhos: `2, 3, 4, 6, 8, 9, 12`), cobrindo `startContest .. startContest + contestCount - 1`.
  - **Bolão:** `isBolao = true`, `totalShares`, `myShares` (`1 <= myShares <= totalShares`). O prêmio líquido do usuário é proporcional:
    $$\text{premioCota} = \text{premioBruto} \times \frac{\text{myShares}}{\text{totalShares}}$$

### 4.5 Entrada Rápida em Lote
- Aceita colar múltiplas linhas em formatos flexíveis (espaços, vírgulas, ponto-e-vírgula, hífens, pipes, tabs).
- Separa rótulos opcionais no início da linha encerrados por `:` ou `)` (ex.: `Jogo 1: 04 12 23 35 48 59` ou `1) 04-12-23-35-48-59`) para evitar que números do rótulo sejam confundidos com dezenas.
- Ignora linhas vazias e comentários iniciados por `#` (preservando `#1:` / `#01 -` como rótulos).
- Reporta erros linha a linha com mensagens claras em português.

### 4.6 Conferência Histórica Ultrarrápida
- Utiliza **máscara dupla de 30 bits** (`lowMask` para `1..30` e `highMask` para `31..60`) com popcount, permitindo conferir uma aposta contra 3.100+ sorteios em menos de 1 ms, de forma portável em 32/64 bits e Web.

### 4.7 Balanço Financeiro
- Soma `amountPaid` de todos os bilhetes.
- Contabiliza prêmios proporcionais (`mySharePrize`) de cada `(bilhete, concurso)` coberto com sorteio real (API ou manual com rateio).
- **Simulações (`isSimulation == true`) nunca entram no balanço financeiro.**
- Contabiliza separadamente `pendingPrizeConfirmations` para acertos premiados registrados em resultado manual ainda sem rateio oficial.

---

## 5. Arquitetura em Camadas

```text
lib/
├── domain/                  # Dart puro (sem dependências de Flutter, Drift ou HTTP)
│   ├── models/              # Entidades de domínio imutáveis e value objects
│   └── use_cases/           # Regras de negócio, lógica combinatória, parser em lote e balanço
├── data/                    # Camada de persistência, dados e integrações externas
│   ├── database/            # AppDatabase e tabelas SQLite (Drift)
│   ├── repositories/        # Implementações de repositórios de dados
│   └── services/            # APIs/provedores HTTP (fallback e histórico compacto), backup (JSON/CSV) e atualização do app
└── ui/                      # Camada de apresentação (Flutter + Material 3)
    ├── core/                # Temas, rotas (GoRouter) e utilitários globais
    └── features/            # Telas organizadas por domínios de negócio (MVVM com Provider / ChangeNotifier)
```

---

## 6. Roadmap Incremental

- **Fase 0 — Dev Container + Scaffold (concluída):** ambiente Flutter/Android/Linux isolado em container, documentação e projeto multiplataforma (`android`, `linux`, `windows`).
- **Fase 1 — Domínio + Testes (concluída):** entidades imutáveis, cálculo combinatório, conferência/simulação, comparação manual vs. oficial, parser em lote, conferência histórica, balanço financeiro e suíte de testes unitários.
- **Fase 2 — Dados e Sincronização (concluída):** banco SQLite com `drift`, cliente HTTP com fallback entre as APIs da Caixa/comunidade, sincronização do histórico completo (`resultadomega.com.br`), alerta de divergência e exportação/importação `.json` e `.csv`.
- **Fase 3 — Interface Responsiva (concluída):** Material 3 (paleta inspirada no verde Mega-Sena + tema escuro), `NavigationBar` no Android e `NavigationRail` + duas colunas no Windows/Linux, dashboard, volante visual `01–60`, entrada rápida, modo ansiedade/manual, conferência histórica e financeiro.
- **Fase 4 — Refatoração Arquitetural (em andamento):** higiene de camadas, gerenciamento do ciclo de vida HTTP, otimização e cache de streams, desmembramento de finanças/configurações e modularização de views.

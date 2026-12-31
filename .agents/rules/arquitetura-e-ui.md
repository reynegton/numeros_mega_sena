---
description: Regras de arquitetura em camadas, Design System, multi-loteria, ViewModels e testes do Loteria Conferência.
---

# Arquitetura, UI Multi-Loteria e Testes

## 1. Fronteiras de Camadas (Invioláveis)
- **`lib/domain/`:** 100% Dart puro. Proibido importar `package:flutter/...`, `package:material_ui/...`, `package:drift/...` ou `package:http/...`.
- **`lib/ui/**/views/`:** proibido importar `lib/data/` diretamente. Toda leitura/escrita passa pelos ViewModels; seleção de arquivos passa por `lib/ui/core/services/file_picker_service.dart` (nunca `package:file_picker` direto em features).
- **Zero cores hex hardcoded nas features:** use `AppColors.of(context)`, `AppColors.accentFor(LotteryGameType)` (contraste WCAG AA light/dark) e `Theme.of(context).colorScheme`.

## 2. Regras de Negócio Multi-Modalidade (Onda 1)
- **Especificação central:** `lib/domain/models/lottery_game_type.dart` (`LotteryGameType` + `LotterySpec` + `PrizeTierSpec`).
- **Lotomania (`00–99`):** dezenas vão de `0` a `99` (exibidas com 2 dígitos `00..99`, grade `10×10`), aposta fixa de 50 dezenas, sorteio de 20 dezenas, e **`0 acertos` é faixa premiada**! Ao calcular destaque de `maxHits` em cards de resultado, sempre filtre pelos jogos premiados quando `result.hasAnyWin == true` para não esconder um `0 acertos` premiado atrás de um `8 acertos` não premiado.
- **Dupla Sena:** possui 1º e 2º sorteios (`numbers` + `secondaryNumbers`, `prizeTiers` + `secondaryPrizeTiers`). No JSON da Caixa, faixas `1..4` são do 1º sorteio e `5..8` são reindexadas para `1..4` do 2º sorteio.
- **Histórico offline (`HistoricalCheckUseCase`):** usa bitmask `4×30` bits (cobrindo `0..119`). Carga compacta automática via `resultadomega.com.br` é exclusiva da Mega-Sena; nas demais 4 modalidades o cache SQLite cresce incrementalmente.
- **Banco de dados (Drift `schemaVersion: 2`):** tabela `draws` tem PK composta `{gameType, contestNumber}`. `DrawRepository.watchDrawsFor(gameType)` deriva do stream compartilhado `watchAllDraws()`. Qualquer alteração de schema exige migração testada com `PRAGMA user_version` real em `test/data/app_database_test.dart`.
- **Backup (`BackupService`):** formato v2 deve continuar importando backups v1 (Mega-Sena default) e herdar `gameType` do bilhete pai mesmo quando `gameType` vier `null` explícito no JSON do jogo.

## 3. Padrões de UX, Navegação e ViewModels
- **UX híbrida:**
  - *Consolidada* em Início (`/`), Bilhetes (`/bilhetes`), Favoritos (`/favoritos`) e Financeiro (`/financeiro`), usando `LotteryModalityBadge` e `LotteryFilterBar`.
  - *Filtrada por modalidade obrigatória* em Sorteios (`/sorteios`) e Histórico (`/historico`) via `LotteryFilterBar.requiredLottery`.
  - *Configurações (`/configuracoes`):* preferências (preços base por modalidade + *Restaurar padrões*), tema, backup JSON/CSV e `AppUpdatesCard` (oculto fora do Android).
- **ViewModels (`ChangeNotifier`):**
  - Sempre use `_safeNotify()` checando `_disposed`.
  - Nunca chame métodos que disparam `notifyListeners()` sincronamente dentro de `initState()`, `didUpdateWidget()` ou `build()` — use `WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) ... })`.
  - `MegaSenaApp` instancia `AppUpdateViewModel` com `lazy: false` e parâmetro `autoCheckUpdatesOnStart = true` (disparando `checkForUpdatesSilently()` apenas quando `isAndroidUpdaterSupported == true`).
- **Responsividade:** toda tela nova ou alterada deve renderizar sem overflow em `320×800`, `400×800` (mobile com 4 abas na `NavigationBar` + drawer *Mais*), `1200×800` (desktop expandido) e `900×480` (janela baixa em `NavigationRail`).

## 4. Padrões de Testes
- Banco de dados em teste: sempre `AppDatabase.forTesting(NativeDatabase.memory())`.
- HTTP em teste: sempre `MockClient` (`package:http/testing.dart`); nunca fazer requisições reais em testes.
- Plataforma Android e arquivos em teste: injetar fakes de `AndroidUpdatePlatform` e `FilePickerService`.
- Ao adicionar método novo em `AndroidUpdatePlatform`, atualizar os fakes em: `test/widget_test.dart`, `test/data/app_update_service_test.dart`, `test/ui/app_update_view_model_test.dart` e `test/ui/history_finance_test.dart`.

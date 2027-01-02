---
description: Regras de empacotamento Flatpak offline, updater nativo Android, CI GitHub Actions e checklist de release.
---

# Release, CI e Empacotamento (Android + Linux Flatpak)

## 1. Linux Flatpak Offline
- O build Flatpak roda em sandbox **sem acesso à rede** (`flatpak-builder --sandbox`) usando `linux/flatpak/pubspec-sources.json`.
- **Evite adicionar novas dependências** em `pubspec.yaml`. Se for estritamente necessário alterar `pubspec.yaml` / `pubspec.lock`, rode obrigatoriamente:
  ```bash
  python3 scripts/generate-flathub-sources.py
  python3 scripts/generate-flathub-sources.py --check
  ```
- O Metainfo fica em `linux/flatpak/io.github.reynegton.numeros_mega_sena.metainfo.xml` (validado pelo CI com `appstreamcli` e `flatpak-builder-lint`).

## 2. Updater Nativo Android (Sem Dependências Extras)
- Canal nativo: `com.megasena.mega_sena_conferencia/app_updater` em `android/app/src/main/kotlin/com/megasena/mega_sena_conferencia/MainActivity.kt`.
- Métodos suportados: `getAppVersion`, `canRequestPackageInstalls`, `openUnknownAppSourcesSettings`, `openExternalUrl`, `installApk`.
- `AppUpdateService` usa `ReleaseTargetConfig` e consulta `/repos/<owner>/<repo>/releases` com filtro por `tagPrefix` (ignorando `draft`/`prerelease` na verificação e `draft` no histórico das últimas 5 builds), aplicando `sanitizeReleaseNotes` para deduplicar blocos.
- No Linux/Desktop (`isAndroidUpdaterSupported == false`), o auto-check silencioso é no-op e o `AppUpdatesCard` permanece oculto (atualizações gerenciadas pelo Flatpak).

## 3. GitHub Actions e Releases
- `quality-gate.yml` roda em `push` e `pull_request` para `main`, além de `workflow_call` para reutilização pelos builds.
- Workflows em `.github/workflows/android-build.yml` e `.github/workflows/linux-flatpak.yml` disparam apenas em tags `v*` e `workflow_dispatch` (com `needs: quality` e suporte opcional a `vars.RELEASES_REPO` / `secrets.RELEASES_REPO_TOKEN`).
- **Atenção:** `generate_release_notes: true` deve existir **apenas** em `android-build.yml` (nunca nos dois workflows ao mesmo tempo, senão o `Full Changelog` é anexado em duplicidade na release).
- Se duas tags forem geradas em sequência rápida e a anterior terminar depois na fila do CI, confira `gh release list --limit 3` e garanta que a versão mais nova esteja marcada como `Latest` (`gh release edit vX.Y.Z --latest`).

## 4. Checklist Completo de Nova Release (`vX.Y.Z`)
1. Garantir `dart analyze lib/ test/` com `No issues found!` e `flutter test --no-pub --timeout=30s` 100% verde.
2. Atualizar versão em `pubspec.yaml` (`version: X.Y.Z+N`, incrementando o build number `+N`).
3. Adicionar `<release version="X.Y.Z" date="YYYY-MM-DD">` no topo de `<releases>` em `linux/flatpak/io.github.reynegton.numeros_mega_sena.metainfo.xml`.
4. Atualizar o estado vivo e o tópico correspondente em `docs/PLANO_DE_IMPLEMENTACAO.md` se houver entrega de marco/onda.
5. Commitar: `chore(release): bump version to X.Y.Z`.
6. Criar tag anotada: `git tag -a vX.Y.Z -m "Release vX.Y.Z"`.
7. Enviar: `git push origin main vX.Y.Z`.
8. Conferir os 2 artefatos na GitHub Release (`mega-sena-conferencia-release.apk` e `io.github.reynegton.numeros_mega_sena-x86_64.flatpak`) e se ela está como `Latest`.

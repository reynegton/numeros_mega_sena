# Mega-Sena Conferência

Aplicativo multiplataforma em **Flutter** (**Android**, **Windows** e **Linux**) para cadastro, gerenciamento e conferência de apostas da **Mega-Sena**, com armazenamento **100% local**, conferência histórica offline, entrada rápida em lote e suporte a backup/exportação.

## Ambiente de Desenvolvimento (Dev Container)

Toda a stack de desenvolvimento (Flutter 3.50.4 / Dart 3.14.4, OpenJDK 21, Android SDK 36 e toolchain Linux Desktop GTK) roda isolada em um **Dev Container** compatível com **Podman** (rootless + SELinux Enforcing) e **Docker**.

### Comandos `./scripts/dev.sh`

Use o script auxiliar para executar qualquer comando dentro do container:

| Comando | Descrição |
| :--- | :--- |
| `./scripts/dev.sh build` | Constrói a imagem do Dev Container |
| `./scripts/dev.sh shell` | Abre um shell `bash` interativo no container |
| `./scripts/dev.sh run <cmd...>` | Executa um comando em `/workspace` dentro do container |
| `./scripts/dev.sh doctor` | Executa `flutter doctor -v` |
| `./scripts/dev.sh test` | Executa `flutter test` |
| `./scripts/dev.sh analyze` | Executa `flutter analyze` |

Exemplo de build local para Linux em modo debug:

```bash
./scripts/dev.sh run flutter build linux --debug
```

## Build Android (GitHub Actions)

O workflow [`.github/workflows/android-build.yml`](.github/workflows/android-build.yml) gera automaticamente o APK de release para Android (`mega-sena-conferencia-release.apk`).

- **Triggers**: `push` na branch `main`, `pull_request` para `main`, tags `v*` e execução manual (`workflow_dispatch`).
- **Baixar APK**: acesse `Actions` → `Build Android` → `Artifacts` e baixe `mega-sena-conferencia-android-apk`.
- **Releases**: ao criar e enviar uma tag no formato `v*`, o APK é publicado automaticamente na página de **Releases** do repositório.

## Build Linux Flatpak / Flathub

O workflow [`.github/workflows/linux-flatpak.yml`](.github/workflows/linux-flatpak.yml) gera automaticamente o bundle offline instalável para Linux (`io.github.reynegton.NumerosMegaSena-x86_64.flatpak`).

- **Baixar Flatpak**: acesse `Actions` → `Build Linux Flatpak` → `Artifacts` e baixe `mega-sena-conferencia-linux-flatpak` (ou na página de **Releases** em tags `v*`).
- **Instalar localmente**:
  ```bash
  flatpak install --user io.github.reynegton.NumerosMegaSena-x86_64.flatpak
  ```
- **Guia de submissão ao Flathub**: consulte [docs/FLATHUB.md](docs/FLATHUB.md).

## Documentação

Para detalhes de arquitetura, regras de negócio, precisão matemática, APIs e roadmap, consulte [docs/ANALISE.md](docs/ANALISE.md).

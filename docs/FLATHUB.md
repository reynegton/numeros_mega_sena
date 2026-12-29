# Empacotamento Flatpak e Submissão ao Flathub

Este guia documenta como instalar o pacote Flatpak gerado pelo CI no Fedora Silverblue, como manter as fontes offline atualizadas e o checklist final para publicar o aplicativo **Mega-Sena Conferência** (`io.github.reynegton.numeros_mega_sena`) no Flathub.

## Arquivos do manifesto

- `linux/flatpak/io.github.reynegton.numeros_mega_sena.yml` — manifesto Flatpak offline baseado em `org.gnome.Platform` / `org.gnome.Sdk` `51` com a extensão `org.freedesktop.Sdk.Extension.llvm21` (`25.08`).
- `linux/flatpak/pubspec-sources.json` — lista de arquivos `.tar.gz` e hashes SHA-256 dos pacotes `hosted` de `https://pub.dev`, gerada a partir de `pubspec.lock`.
- `scripts/generate-flathub-sources.py` — gerador em Python 3 puro (sem dependências externas) para atualizar e validar `pubspec-sources.json`.
- `linux/flatpak/io.github.reynegton.numeros_mega_sena.desktop` — entrada de menu XDG.
- `linux/flatpak/io.github.reynegton.numeros_mega_sena.metainfo.xml` — metadados AppStream.
- `linux/flatpak/icons/{256x256,512x512}/io.github.reynegton.numeros_mega_sena.png` — ícones hicolor.

## Como baixar e instalar no Fedora Silverblue

1. Baixe o artefato do workflow do GitHub Actions e extraia o arquivo `io.github.reynegton.numeros_mega_sena-x86_64.flatpak`.
2. Instale para o usuário atual:

   ```bash
   flatpak install --user io.github.reynegton.numeros_mega_sena-x86_64.flatpak
   ```

3. Execute o aplicativo pelo menu de aplicativos ou pelo terminal:

   ```bash
   flatpak run io.github.reynegton.numeros_mega_sena
   ```

Para remover posteriormente:

```bash
flatpak uninstall --user io.github.reynegton.numeros_mega_sena
```

## Regenerando e validando `pubspec-sources.json`

Sempre que `pubspec.lock` for alterado (adição, remoção ou atualização de dependências em `pub.dev`), regenere o arquivo de fontes offline antes de abrir o commit/PR:

```bash
python3 scripts/generate-flathub-sources.py
```

Para validar no CI ou localmente sem alterar arquivos:

```bash
python3 scripts/generate-flathub-sources.py --check
```

O comando retorna código de saída `0` se `linux/flatpak/pubspec-sources.json` estiver sincronizado com `pubspec.lock`, ou `1` caso esteja ausente ou desatualizado.

## Notas de sandbox

- **Seleção de arquivos sem `--filesystem=home`:** o plugin `file_picker_linux 2.1.0` utiliza o XDG Desktop Portal (`org.freedesktop.portal.FileChooser`), concedendo acesso apenas ao arquivo selecionado pelo usuário e evitando permissões amplas de sistema de arquivos no sandbox Flatpak.
- **SQLite nativo do runtime:** o build injeta `hooks.user_defines.sqlite3.source.linux: system` apenas na cópia de build de `pubspec.yaml` (sem modificar o repositório Git) para que o hook do `sqlite3 3.9.4` utilize a `libsqlite3.so` fornecida por `org.gnome.Platform` (`51`), sem baixar binários durante o build offline.
- **Acesso à rede (`--share=network`):** necessário exclusivamente para sincronização de resultados nas APIs públicas da Mega-Sena e fallback entre fontes.

## Checklist final para PR oficial no `flathub/flathub`

1. **Capturar e publicar screenshots reais:** tirar 1–2 capturas de tela reais do aplicativo em desktop (tema claro e escuro), salvar no repositório (por exemplo em `docs/screenshots/`) e adicionar a seção `<screenshots>` em `linux/flatpak/io.github.reynegton.numeros_mega_sena.metainfo.xml`.
2. **Publicar tag/release e trocar a fonte do app:** criar a tag/release `v1.0.0` e, no manifesto enviado ao PR do Flathub, substituir `type: dir` (`path: ../..`) por `type: git` com `url`, `tag` e `commit` (o Flathub também espera o manifesto `io.github.reynegton.numeros_mega_sena.yml` na raiz do repositório do PR).
3. **Verificar propriedade do App ID:** após a aprovação do PR, concluir a verificação de propriedade de `io.github.reynegton.numeros_mega_sena` via GitHub OAuth no portal do Flathub.
4. **Executar os linters obrigatórios:** rodar `flatpak-builder-lint` para os três alvos até zerar erros:

   ```bash
   flatpak-builder-lint manifest io.github.reynegton.numeros_mega_sena.yml
   flatpak-builder-lint appstream linux/flatpak/io.github.reynegton.numeros_mega_sena.metainfo.xml
   flatpak-builder-lint repo <diretorio-do-repo>
   ```

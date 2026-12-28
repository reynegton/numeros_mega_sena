#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
IMAGE_NAME="${IMAGE_NAME:-mega-sena-conferencia-dev:latest}"
PUB_CACHE_VOLUME="${PUB_CACHE_VOLUME:-megasena-pub-cache}"
GRADLE_CACHE_VOLUME="${GRADLE_CACHE_VOLUME:-megasena-gradle-cache}"

detect_runtime() {
  if command -v podman >/dev/null 2>&1; then
    RUNTIME="podman"
    IS_PODMAN=1
  elif command -v docker >/dev/null 2>&1; then
    RUNTIME="docker"
    if docker --version 2>&1 | grep -qi podman; then
      IS_PODMAN=1
    else
      IS_PODMAN=0
    fi
  else
    echo "Erro: nem podman nem docker foram encontrados no PATH." >&2
    exit 1
  fi
}

build_image() {
  detect_runtime
  "${RUNTIME}" build \
    -t "${IMAGE_NAME}" \
    -f "${REPO_ROOT}/.devcontainer/Dockerfile" \
    "${REPO_ROOT}/.devcontainer"
}

run_in_container() {
  local interactive=0
  if [[ "${1:-}" == "--interactive" ]]; then
    interactive=1
    shift
  fi

  detect_runtime

  local -a args=(
    run --rm
    -w /workspace
    -v "${REPO_ROOT}:/workspace"
    -v "${PUB_CACHE_VOLUME}:/home/dev/.pub-cache"
    -v "${GRADLE_CACHE_VOLUME}:/home/dev/.gradle"
  )

  if [[ "${IS_PODMAN}" -eq 1 ]]; then
    args+=(--userns=keep-id --security-opt label=disable)
  fi

  if [[ "${interactive}" -eq 1 ]]; then
    args+=(-it)
  elif [[ -t 0 && -t 1 ]]; then
    args+=(-it)
  else
    args+=(-i)
  fi

  # Forward display sockets when available (never append :Z to host display sockets).
  if [[ -n "${DISPLAY:-}" && -d /tmp/.X11-unix ]]; then
    args+=(-e "DISPLAY=${DISPLAY}" -v /tmp/.X11-unix:/tmp/.X11-unix)
  fi

  if [[ -n "${WAYLAND_DISPLAY:-}" && -n "${XDG_RUNTIME_DIR:-}" && -S "${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}" ]]; then
    args+=(
      -e "WAYLAND_DISPLAY=${WAYLAND_DISPLAY}"
      -e "XDG_RUNTIME_DIR=/tmp/runtime-dev"
      -v "${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}:/tmp/runtime-dev/${WAYLAND_DISPLAY}"
    )
  fi

  "${RUNTIME}" "${args[@]}" "${IMAGE_NAME}" "$@"
}

usage() {
  cat <<'EOF'
Uso: ./scripts/dev.sh <comando> [args...]

Comandos:
  build          Constrói a imagem do Dev Container
  shell          Abre um shell bash interativo no container
  run <cmd...>   Executa um comando em /workspace dentro do container
  doctor         Executa `flutter doctor -v`
  test           Executa `flutter test`
  analyze        Executa `flutter analyze`
EOF
}

cmd="${1:-}"
shift || true

case "${cmd}" in
  build)
    build_image
    ;;
  shell)
    run_in_container --interactive bash
    ;;
  run)
    if [[ $# -eq 0 ]]; then
      echo "Erro: informe o comando para executar com 'run'." >&2
      exit 1
    fi
    run_in_container "$@"
    ;;
  doctor)
    run_in_container flutter doctor -v
    ;;
  test)
    run_in_container flutter test "$@"
    ;;
  analyze)
    run_in_container flutter analyze "$@"
    ;;
  ""|-h|--help|help)
    usage
    ;;
  *)
    echo "Comando desconhecido: ${cmd}" >&2
    usage >&2
    exit 1
    ;;
esac

#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: ./scripts/quickstart.sh [--install-debug-tools]

Installs the modern arm-none-eabi GCC toolchain and host build dependencies
(Ubuntu/Debian apt, Arch pacman, or macOS Homebrew), then builds the release ROM.

Options:
  --install-debug-tools   Also install optional mGBA and ARM GDB for local
                          playtesting and debugging (not required to build).
  -h, --help              Show this help message.
EOF
}

INSTALL_DEBUG_TOOLS=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --install-debug-tools)
      INSTALL_DEBUG_TOOLS=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

have_cmd() {
  command -v "$1" >/dev/null 2>&1
}

job_count() {
  if have_cmd nproc; then
    nproc
  elif have_cmd sysctl; then
    sysctl -n hw.logicalcpu 2>/dev/null || echo 1
  else
    echo 1
  fi
}

install_deps() {
  local sudo_cmd=""
  if [[ "$(id -u)" -ne 0 ]] && have_cmd sudo; then
    sudo_cmd="sudo"
  fi

  if have_cmd apt-get; then
    local pkgs=(build-essential gcc-arm-none-eabi binutils-arm-none-eabi libnewlib-arm-none-eabi libpng-dev pkg-config python3 python3-numpy python3-pil ccache)
    if (( INSTALL_DEBUG_TOOLS == 1 )); then
      pkgs+=(mgba-sdl gdb-multiarch)
    fi
    echo "[+] Installing dependencies via apt-get..."
    ${sudo_cmd} apt-get update -qq
    ${sudo_cmd} apt-get install -y "${pkgs[@]}"
  elif have_cmd pacman; then
    local pkgs=(base-devel arm-none-eabi-gcc arm-none-eabi-binutils arm-none-eabi-newlib libpng pkgconf python python-numpy python-pillow ccache)
    if (( INSTALL_DEBUG_TOOLS == 1 )); then
      pkgs+=(mgba-sdl arm-none-eabi-gdb)
    fi
    echo "[+] Installing dependencies via pacman..."
    ${sudo_cmd} pacman -Sy --needed --noconfirm "${pkgs[@]}"
  elif have_cmd brew; then
    echo "[+] Installing dependencies via Homebrew..."
    brew install libpng pkg-config python ccache
    brew install --cask gcc-arm-embedded || brew install arm-none-eabi-gcc
    pip3 install --user numpy pillow || true
    if (( INSTALL_DEBUG_TOOLS == 1 )); then
      brew install mgba arm-none-eabi-gdb || true
    fi
  else
    echo "[!] Unsupported package manager. Install manually: arm-none-eabi-gcc, arm-none-eabi-binutils, newlib, g++, make, libpng-dev, pkg-config, python3, numpy, pillow." >&2
  fi
}

if ! have_cmd arm-none-eabi-gcc || ! have_cmd g++ || ! have_cmd python3 || ! python3 -c 'import numpy, PIL' 2>/dev/null || ! pkg-config --exists libpng 2>/dev/null; then
  install_deps
elif (( INSTALL_DEBUG_TOOLS == 1 )); then
  install_deps
else
  echo "[=] Required build toolchain already installed."
fi

cd "${PROJECT_DIR}"
jobs="$(job_count)"
echo "[+] Building ROM with ${jobs} job(s)..."
make -j"${jobs}"
echo "[✓] Build complete: ${PROJECT_DIR}/build/release/fe8-starter.gba"

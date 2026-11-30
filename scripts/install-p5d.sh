#!/usr/bin/env bash
set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BIN_NAME="p5d"
INSTALL_DIR="${HOME}/.local/bin"
P5D_REPO="${P5D_REPO:-https://github.com/prjctimg/p5d.git}"
P5D_RELEASES="${P5D_RELEASES:-https://github.com/prjctimg/p5d/releases/latest/download}"

log() { printf '[p5.nvim] %s\n' "$*" >&2; }

have() { command -v "$1" >/dev/null 2>&1; }

detect_platform() {
  local os arch musl uname_s
  uname_s="$(uname -s 2>/dev/null || echo unknown)"
  case "$uname_s" in
    Linux*)   os="Linux" ;;
    Darwin*)  os="Darwin" ;;
    MINGW*|MSYS*|CYGWIN*) os="Windows" ;;
    *)        os="$uname_s" ;;
  esac
  arch="$(uname -m 2>/dev/null || echo unknown)"
  case "$arch" in
    amd64|x86_64) arch="x86_64" ;;
    arm64|aarch64) arch="aarch64" ;;
  esac
  musl=""
  if [ "$os" = "Linux" ]; then
    if have ldd && ldd --version 2>&1 | grep -qi musl; then
      musl="1"
    elif ls /lib/ld-musl-* >/dev/null 2>&1; then
      musl="1"
    fi
  fi

  case "$os:$arch:$musl" in
    Linux:x86_64:1)  echo "x86_64-linux-musl" ;;
    Linux:x86_64:)   echo "x86_64-linux" ;;
    Linux:aarch64:1) echo "aarch64-linux-musl" ;;
    Linux:aarch64:)  echo "aarch64-linux" ;;
    Darwin:aarch64:) echo "aarch64-darwin" ;;
    Windows:x86_64:) echo "x86_64-windows" ;;
    *)               echo "" ;;
  esac
}

EXE_SUFFIX=""
case "$(uname -s 2>/dev/null || echo unknown)" in
  MINGW*|MSYS*|CYGWIN*) EXE_SUFFIX=".exe" ;;
esac
DEST_LOCAL="$PLUGIN_ROOT/${BIN_NAME}${EXE_SUFFIX}"
DEST_PATH="$INSTALL_DIR/${BIN_NAME}${EXE_SUFFIX}"

install_copy() {
  local src="$1"
  chmod +x "$src" 2>/dev/null || true
  mkdir -p "$INSTALL_DIR"
  rm -f "$DEST_PATH" "$DEST_LOCAL"
  cp "$src" "$DEST_PATH"
  cp "$src" "$DEST_LOCAL"
  chmod +x "$DEST_PATH" "$DEST_LOCAL" 2>/dev/null || true
  log "Installed ${BIN_NAME}${EXE_SUFFIX} to $DEST_PATH and $DEST_LOCAL"
}

download_prebuilt() {
  local platform="$1"
  [ -n "$platform" ] || return 1

  local ext="tar.gz"
  if [[ "$platform" == *windows* ]]; then
    ext="zip"
  fi
  local archive="${BIN_NAME}-${platform}.${ext}"
  local url="${P5D_RELEASES}/${archive}"
  local tmp
  tmp="$(mktemp -d 2>/dev/null || mktemp -d -t p5d)"

  cleanup() { rm -rf "$tmp"; }
  trap cleanup RETURN

  log "Trying prebuilt binary: $platform ($url)"
  if have curl; then
    curl -fsSL "$url" -o "$tmp/$archive" || return 1
  elif have wget; then
    wget -qO "$tmp/$archive" "$url" || return 1
  else
    return 1
  fi

  if [[ "$ext" == "zip" ]]; then
    if have unzip; then
      unzip -q "$tmp/$archive" -d "$tmp" || return 1
    elif have 7z; then
      7z x "$tmp/$archive" -o"$tmp" >/dev/null || return 1
    else
      return 1
    fi
  else
    have tar || return 1
    tar -xzf "$tmp/$archive" -C "$tmp" || return 1
  fi

  local binfile="${BIN_NAME}${EXE_SUFFIX}"
  local extracted="$tmp/${BIN_NAME}-${platform}/${binfile}"
  if [ ! -f "$extracted" ]; then
    extracted="$(find "$tmp" -type f \( -name "$BIN_NAME" -o -name "${BIN_NAME}.exe" \) | head -n 1 || true)"
  fi
  [ -n "$extracted" ] && [ -f "$extracted" ] || return 1

  install_copy "$extracted"
  return 0
}

build_from_repo() {
  log "Cloning and building $BIN_NAME from $P5D_REPO ..."
  if ! have git; then
    log "git not found; cannot clone p5d repo."
    return 1
  fi
  if ! have cargo; then
    log "cargo not found; cannot build p5d from source."
    return 1
  fi
  local tmp
  tmp="$(mktemp -d 2>/dev/null || mktemp -d -t p5d)"
  cleanup() { rm -rf "$tmp"; }
  trap cleanup RETURN

  git clone --depth 1 "$P5D_REPO" "$tmp/p5d" || return 1
  (cd "$tmp/p5d" && cargo build --release) || return 1

  local binfile="${BIN_NAME}${EXE_SUFFIX}"
  local built="$tmp/p5d/target/release/$binfile"
  [ -f "$built" ] || return 1
  install_copy "$built"
  return 0
}

main() {
  local platform
  platform="$(detect_platform)"

  if [ -n "$platform" ] && download_prebuilt "$platform"; then
    exit 0
  fi

  if [ -z "$platform" ]; then
    log "No prebuilt binary mapping for $(uname -s)/$(uname -m)."
  else
    log "Prebuilt binary unavailable for $platform."
  fi

  if build_from_repo; then
    exit 0
  fi

  log "Failed to install p5d. Install cargo or download a release from https://github.com/prjctimg/p5d/releases"
  exit 1
}

main "$@"

#!/bin/sh
# cortix installer for Linux and macOS.
#
#   curl -sSfL https://raw.githubusercontent.com/JunaCodeBase/cortix/main/install.sh | sh
#
# Environment overrides:
#   VERSION             install a specific tag (default: latest release)
#   CORTIX_INSTALL_DIR  install location (default: /usr/local/bin)
set -eu

REPO="JunaCodeBase/cortix"
BINARY="cortix"
INSTALL_DIR="${CORTIX_INSTALL_DIR:-/usr/local/bin}"

info() { printf '%s\n' "$*"; }
err() { printf 'error: %s\n' "$*" >&2; exit 1; }

command -v curl >/dev/null 2>&1 || err "curl is required"
command -v tar >/dev/null 2>&1 || err "tar is required"

# Detect OS.
os=$(uname -s | tr '[:upper:]' '[:lower:]')
case "$os" in
  linux) os="linux" ;;
  darwin) os="darwin" ;;
  *) err "unsupported OS: $os (use 'go install' or download manually)" ;;
esac

# Detect architecture.
arch=$(uname -m)
case "$arch" in
  x86_64 | amd64) arch="amd64" ;;
  arm64 | aarch64) arch="arm64" ;;
  *) err "unsupported architecture: $arch" ;;
esac

# Resolve version (latest release tag if not pinned).
version="${VERSION:-}"
if [ -z "$version" ]; then
  version=$(curl -sSfL "https://api.github.com/repos/${REPO}/releases/latest" \
    | grep '"tag_name"' | head -1 | cut -d '"' -f4)
fi
[ -n "$version" ] || err "could not determine latest version — has a release been published?"

archive="${BINARY}_${os}_${arch}.tar.gz"
url="https://github.com/${REPO}/releases/download/${version}/${archive}"

info "Installing cortix ${version} (${os}/${arch})..."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -sSfL "$url" -o "$tmp/$archive" || err "download failed: $url"
tar -xzf "$tmp/$archive" -C "$tmp" || err "extract failed"

# Install, escalating with sudo only if the target dir is not writable.
if [ -w "$INSTALL_DIR" ]; then
  mv "$tmp/$BINARY" "$INSTALL_DIR/$BINARY"
  chmod +x "$INSTALL_DIR/$BINARY"
else
  info "Writing to $INSTALL_DIR requires elevated permissions."
  sudo mv "$tmp/$BINARY" "$INSTALL_DIR/$BINARY"
  sudo chmod +x "$INSTALL_DIR/$BINARY"
fi

info "Installed to $INSTALL_DIR/$BINARY"
"$INSTALL_DIR/$BINARY" version || true

case ":$PATH:" in
  *":$INSTALL_DIR:"*) ;;
  *) info "Note: $INSTALL_DIR is not on your PATH — add it to use 'cortix' directly." ;;
esac

#!/usr/bin/env sh
set -e

# ==============================================================================
# Sajimora Universal Native Installer
# Supports macOS (Apple Silicon M1/M2/M3/M4 & Intel) and Linux (x86_64 & aarch64)
# ==============================================================================

REPO="sajimoraofficial/Sajimora"

# 1. Detect target release version
LATEST_TAG="${SAJIMORA_VERSION}"
if [ -z "$LATEST_TAG" ]; then
  LATEST_TAG=$(curl -s "https://api.github.com/repos/${REPO}/releases" 2>/dev/null | grep '"tag_name":' | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/')
fi
if [ -z "$LATEST_TAG" ]; then
  LATEST_TAG=$(curl -s "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
fi
if [ -z "$LATEST_TAG" ]; then
  LATEST_TAG="v0.9.0-beta.1"
fi

# 2. Detect OS and Architecture
OS="$(uname -s)"
ARCH="$(uname -m)"

case "$OS" in
  Darwin)
    case "$ARCH" in
      arm64)  TARGET="aarch64-apple-darwin" ;;
      x86_64) TARGET="x86_64-apple-darwin" ;;
      *) echo "❌ Unsupported macOS architecture: $ARCH"; exit 1 ;;
    esac
    ;;
  Linux)
    case "$ARCH" in
      x86_64)  TARGET="x86_64-unknown-linux-gnu" ;;
      aarch64) TARGET="aarch64-unknown-linux-gnu" ;;
      *) echo "❌ Unsupported Linux architecture: $ARCH"; exit 1 ;;
    esac
    ;;
  *)
    echo "❌ Unsupported operating system: $OS"
    echo "👉 For Windows, download the zip release from https://github.com/${REPO}/releases"
    exit 1
    ;;
esac

ASSET="sajimora-${LATEST_TAG}-${TARGET}.tar.gz"
URL="https://github.com/${REPO}/releases/download/${LATEST_TAG}/${ASSET}"

# 3. Determine installation directory (prefer /usr/local/bin, fallback to ~/.sajimora/bin)
if [ -w "/usr/local/bin" ]; then
  INSTALL_DIR="/usr/local/bin"
  NEED_PATH_UPDATE=0
elif command -v sudo >/dev/null 2>&1 && [ -t 0 ]; then
  echo "🔒 Installing system-wide to /usr/local/bin (requires sudo):"
  INSTALL_DIR="/usr/local/bin"
  USE_SUDO=1
  NEED_PATH_UPDATE=0
else
  INSTALL_DIR="$HOME/.sajimora/bin"
  mkdir -p "$INSTALL_DIR"
  NEED_PATH_UPDATE=1
fi

echo "⚡ Downloading Sajimora ${LATEST_TAG} for ${TARGET}..."
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

if ! curl -f -sSL "$URL" -o "${TMP_DIR}/${ASSET}"; then
  echo "❌ Failed to download from: $URL"
  echo "   Please check if the release asset exists on GitHub."
  exit 1
fi

EXPECTED_SHA="${SAJIMORA_ARCHIVE_SHA256}"
if [ -z "$EXPECTED_SHA" ]; then
  if ! curl -f -sSL "${URL}.sha256" -o "${TMP_DIR}/${ASSET}.sha256"; then
    echo "❌ Failed to download checksum sidecar: ${URL}.sha256"
    exit 1
  fi
  EXPECTED_SHA="$(awk '{print $1}' "${TMP_DIR}/${ASSET}.sha256" | tr 'A-F' 'a-f')"
else
  EXPECTED_SHA="$(printf '%s' "$EXPECTED_SHA" | tr 'A-F' 'a-f')"
fi

if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL_SHA="$(sha256sum "${TMP_DIR}/${ASSET}" | awk '{print $1}')"
elif command -v shasum >/dev/null 2>&1; then
  ACTUAL_SHA="$(shasum -a 256 "${TMP_DIR}/${ASSET}" | awk '{print $1}')"
else
  echo "❌ Neither sha256sum nor shasum is installed to verify download integrity."
  exit 1
fi

if [ -z "$EXPECTED_SHA" ] || [ "$ACTUAL_SHA" != "$EXPECTED_SHA" ]; then
  echo "❌ SHA-256 verification failed for ${ASSET} (expected ${EXPECTED_SHA}, got ${ACTUAL_SHA})"
  exit 1
fi

tar -xzf "${TMP_DIR}/${ASSET}" -C "$TMP_DIR"

# 4. Install binaries
if [ "$USE_SUDO" = "1" ]; then
  sudo mv "${TMP_DIR}/sajimora" "$INSTALL_DIR/sajimora"
  sudo chmod +x "$INSTALL_DIR/sajimora"
else
  mv "${TMP_DIR}/sajimora" "$INSTALL_DIR/sajimora"
  chmod +x "$INSTALL_DIR/sajimora"
fi

# 5. Remove macOS Gatekeeper quarantine attribute
if [ "$OS" = "Darwin" ]; then
  for b in sajimora; do
    if [ -f "$INSTALL_DIR/$b" ]; then
      xattr -d com.apple.quarantine "$INSTALL_DIR/$b" 2>/dev/null || xattr -cr "$INSTALL_DIR/$b" 2>/dev/null || true
    fi
  done
fi

# 6. Configure PATH if installed to user directory
if [ "$NEED_PATH_UPDATE" = "1" ]; then
  SHELL_NAME=$(basename "${SHELL:-bash}")
  case "$SHELL_NAME" in
    zsh)  RC_FILE="$HOME/.zshrc" ;;
    bash) RC_FILE="$HOME/.bashrc" ;;
    fish) RC_FILE="$HOME/.config/fish/config.fish" ;;
    *)    RC_FILE="$HOME/.profile" ;;
  esac

  if ! echo "$PATH" | grep -q "$INSTALL_DIR"; then
    if [ "$SHELL_NAME" = "fish" ]; then
      echo "set -gx PATH \$PATH $INSTALL_DIR" >> "$RC_FILE"
    else
      echo "export PATH=\"$INSTALL_DIR:\$PATH\"" >> "$RC_FILE"
    fi
    echo "ℹ️  Added $INSTALL_DIR to $RC_FILE. Run 'source $RC_FILE' or open a new terminal."
  fi
fi

echo ""
echo "════════════════════════════════════════════════════════════════════════════"
echo "  ✅ Sajimora ${LATEST_TAG} installed successfully!"
echo "════════════════════════════════════════════════════════════════════════════"
echo "  • CLI Executable : $INSTALL_DIR/sajimora"
echo "  • MCP Server     : sajimora mcp"
echo "Run sajimora init from your project root."
echo 'MCP configuration: {"mcpServers":{"sajimora":{"command":"sajimora","args":["mcp"]}}}'

#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="${1:-$HOME/.local/bin}"

mkdir -p "$TARGET_DIR"
ln -sf "$SCRIPT_DIR/codex-x86-hack-rebuild" "$TARGET_DIR/codex-x86-hack-rebuild"
ln -sf "$SCRIPT_DIR/codex-x86-hack-open" "$TARGET_DIR/codex-x86-hack-open"

echo "Installed symlinks in $TARGET_DIR"
ls -l "$TARGET_DIR/codex-x86-hack-rebuild" "$TARGET_DIR/codex-x86-hack-open"

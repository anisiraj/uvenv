#!/usr/bin/env bash
# Installer for uvenv. Idempotent: safe to re-run.
#
#   ./install.sh            # install for the current user
#   PREFIX=~/.local ./...   # (man page goes under $PREFIX/share/man)
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STORE="${UV_VENV_HOME:-$HOME/.uv_venvs}"
PREFIX="${PREFIX:-$HOME/.local}"
MAN_DIR="$PREFIX/share/man/man1"

echo "==> Installing uvenv script to $STORE/uvenv.sh"
mkdir -p "$STORE"
cp "$SRC_DIR/uvenv.sh" "$STORE/uvenv.sh"

echo "==> Installing man page to $MAN_DIR/uvenv.1"
mkdir -p "$MAN_DIR"
cp "$SRC_DIR/man/uvenv.1" "$MAN_DIR/uvenv.1"
command -v mandb >/dev/null 2>&1 && mandb "$PREFIX/share/man" >/dev/null 2>&1 || true

# Pick the right rc file for the current shell.
case "${SHELL##*/}" in
    zsh) RC="$HOME/.zshrc" ;;
    *)   RC="$HOME/.bashrc" ;;
esac

LINE='source "$HOME/.uv_venvs/uvenv.sh"'
if grep -qF 'uv_venvs/uvenv.sh' "$RC" 2>/dev/null; then
    echo "==> $RC already sources uvenv.sh"
else
    echo "==> Adding source line to $RC"
    printf '\n# uvenv - conda-like named environments for uv (see: man uvenv)\n%s\n' "$LINE" >> "$RC"
fi

echo
echo "Done. Start a new shell or run:  source \"$RC\""
echo "Then:  uvenv help   |   man uvenv"
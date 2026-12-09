#!/usr/bin/env bash
set -euo pipefail
PREFIX="${HOME}/.local"
rm -f "$PREFIX/bin/vibe-studio"
rm -f "$PREFIX/share/applications/vibe-studio.desktop"
rm -f "$PREFIX/share/icons/hicolor/scalable/apps/vibe-studio.svg"
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$PREFIX/share/applications" || true
fi
echo "Atalho e executável do Vibe Studio removidos de ~/.local."

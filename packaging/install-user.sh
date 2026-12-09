#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL_PREFIX="${HOME}/.local"
BUILD_DIR="${ROOT_DIR}/build"

echo "==> Verificando dependências de compilação..."
missing=()
for cmd in cmake g++ make; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
done
if (("${#missing[@]}" > 0)); then
    echo "Dependências ausentes: ${missing[*]}"
    echo "Instale com:"
    echo "sudo apt update && sudo apt install build-essential cmake qt6-base-dev qt6-declarative-dev qt6-tools-dev"
    exit 1
fi

if ! pkg-config --exists Qt6Core 2>/dev/null; then
    echo "Qt 6 não foi encontrado. Instale os pacotes Qt 6 de desenvolvimento:"
    echo "sudo apt update && sudo apt install qt6-base-dev qt6-declarative-dev qt6-tools-dev"
    exit 1
fi

echo "==> Compilando Vibe Studio..."
cmake -S "$ROOT_DIR" -B "$BUILD_DIR" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$INSTALL_PREFIX"
cmake --build "$BUILD_DIR" --parallel

echo "==> Instalando em $INSTALL_PREFIX..."
cmake --install "$BUILD_DIR"

mkdir -p "$INSTALL_PREFIX/share/applications"
APP_DESKTOP="$INSTALL_PREFIX/share/applications/vibe-studio.desktop"
APP_BIN="$INSTALL_PREFIX/bin/vibe-studio"
APP_ICON="$INSTALL_PREFIX/share/icons/hicolor/scalable/apps/vibe-studio.svg"

cat > "$APP_DESKTOP" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Vibe Studio
GenericName=Ambiente de desenvolvimento
Comment=IDE para .NET e desenvolvimento de software
Exec=$APP_BIN
TryExec=$APP_BIN
Icon=$APP_ICON
Terminal=false
Categories=Development;IDE;
StartupNotify=true
EOF

chmod 644 "$APP_DESKTOP"
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$INSTALL_PREFIX/share/applications" || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t "$INSTALL_PREFIX/share/icons/hicolor" >/dev/null 2>&1 || true
fi

echo
echo "Vibe Studio instalado com sucesso."
echo "Abra pelo menu do Linux Mint: Menu -> Desenvolvimento -> Vibe Studio."
echo "Também é possível pesquisar por 'Vibe Studio' no menu."
echo "Executável: $APP_BIN"

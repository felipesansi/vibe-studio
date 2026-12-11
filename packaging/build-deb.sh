#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "\${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="\${ROOT}/.build/VSCode-linux-x64"
VERSION="$(tr -d '[:space:]' < "\${ROOT}/distribution/version")"
STAGE="\${ROOT}/.build/deb-root"
PACKAGE="vibe-studio_\${VERSION}_amd64.deb"

if [[ ! -d "\${APP_DIR}" ]]; then
  echo "Aplicativo compilado não encontrado em \${APP_DIR}. Execute scripts/build-code-oss.sh primeiro." >&2
  exit 1
fi
if ! command -v dpkg-deb >/dev/null 2>&1; then
  echo "dpkg-deb não encontrado. Instale dpkg-dev." >&2
  exit 1
fi

rm -rf "\${STAGE}"
mkdir -p \
  "\${STAGE}/DEBIAN" \
  "\${STAGE}/opt/vibe-studio" \
  "\${STAGE}/usr/bin" \
  "\${STAGE}/usr/share/applications" \
  "\${STAGE}/usr/share/icons/hicolor/512x512/apps" \
  "\${STAGE}/usr/share/icons/hicolor/scalable/apps"

cp -a "\${APP_DIR}/." "\${STAGE}/opt/vibe-studio/"
cp "\${ROOT}/assets/vibe-studio.svg" "\${STAGE}/usr/share/icons/hicolor/scalable/apps/vibe-studio.svg"
if [[ -f "\${APP_DIR}/resources/app/resources/linux/code.png" ]]; then
  cp "\${APP_DIR}/resources/app/resources/linux/code.png" "\${STAGE}/usr/share/icons/hicolor/512x512/apps/vibe-studio.png"
elif [[ -f "\${APP_DIR}/resources/linux/code.png" ]]; then
  cp "\${APP_DIR}/resources/linux/code.png" "\${STAGE}/usr/share/icons/hicolor/512x512/apps/vibe-studio.png"
else
  rsvg-convert --width=512 --height=512 --output="\${STAGE}/usr/share/icons/hicolor/512x512/apps/vibe-studio.png" "\${ROOT}/assets/vibe-studio.svg"
fi

cat > "\${STAGE}/usr/bin/vibe-studio" <<'WRAPPER'
#!/usr/bin/env bash
set -e
APP="/opt/vibe-studio"
if [[ -x "\${APP}/code" ]]; then
  exec "\${APP}/code" "$@"
elif [[ -x "\${APP}/bin/code" ]]; then
  exec "\${APP}/bin/code" "$@"
elif [[ -x "\${APP}/bin/vibe-studio" ]]; then
  exec "\${APP}/bin/vibe-studio" "$@"
else
  echo "Executável do Vibe Studio não encontrado em \${APP}." >&2
  exit 127
fi
WRAPPER
chmod 0755 "\${STAGE}/usr/bin/vibe-studio"

cat > "\${STAGE}/usr/share/applications/vibe-studio.desktop" <<'DESKTOP'
[Desktop Entry]
Name=Vibe Studio
GenericName=Ambiente de Desenvolvimento Integrado
Comment=IDE para desenvolvimento .NET e outras linguagens
Exec=/usr/bin/vibe-studio %F
Icon=vibe-studio
Terminal=false
Type=Application
Categories=Development;IDE;
StartupNotify=true
DESKTOP

cat > "\${STAGE}/DEBIAN/control" <<CONTROL
Package: vibe-studio
Version: \${VERSION}
Section: devel
Priority: optional
Architecture: amd64
Maintainer: Vibe Studio <felipesansi@users.noreply.github.com>
Depends: ca-certificates, git, libasound2 | libasound2t64, libatk1.0-0 | libatk1.0-0t64, libatk-bridge2.0-0 | libatk-bridge2.0-0t64, libgbm1, libgtk-3-0 | libgtk-3-0t64, libnss3, libxkbfile1, libsecret-1-0, xdg-utils
Description: Vibe Studio IDE
 Distribuição própria baseada no Code - OSS, com ferramentas para .NET,
 integração GitHub e extensões compatíveis com Open VSX.
CONTROL

cat > "\${STAGE}/DEBIAN/postinst" <<'POSTINST'
#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
fi
exit 0
POSTINST
chmod 0755 "\${STAGE}/DEBIAN/postinst"

mkdir -p "\${ROOT}/dist"
dpkg-deb --root-owner-group --build "\${STAGE}" "\${ROOT}/dist/\${PACKAGE}"
echo "Pacote criado: \${ROOT}/dist/\${PACKAGE}"

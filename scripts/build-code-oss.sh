#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UPSTREAM="https://github.com/microsoft/vscode.git"
VERSION_FILE="${ROOT}/distribution/code-oss-version"
WORK_DIR="${ROOT}/.build/code-oss"
VERSION="$(tr -d '[:space:]' < "${VERSION_FILE}")"

if [[ -z "${VERSION}" ]]; then
  echo "Versão do Code - OSS não definida em ${VERSION_FILE}." >&2
  exit 1
fi

for command in git node pnpm; do
  if ! command -v "${command}" >/dev/null 2>&1; then
    echo "Dependência ausente: ${command}" >&2
    exit 1
  fi
done

NODE_VERSION="$(node -p 'process.versions.node')"
if ! node -e 'const [a,b,c] = process.versions.node.split(".").map(Number); process.exit(a > 24 || (a === 24 && (b > 22 || (b === 22 && c >= 3))) ? 0 : 1)'; then
  echo "Node.js 24.22.3 ou superior é necessário para esta versão do Code - OSS (encontrado: ${NODE_VERSION})." >&2
  exit 1
fi

PNPM_VERSION="$(pnpm --version)"
if [[ "${PNPM_VERSION}" != "12.16.0" ]]; then
  echo "Esta versão do Code - OSS fixa pnpm 12.16.0 (encontrado: ${PNPM_VERSION})." >&2
  echo "Instale com: npm install --global pnpm@12.16.0" >&2
  exit 1
fi

mkdir -p "${ROOT}/.build"
if [[ ! -d "${WORK_DIR}/.git" ]]; then
  git clone --depth 1 --branch "${VERSION}" "${UPSTREAM}" "${WORK_DIR}"
else
  CURRENT="$(git -C "${WORK_DIR}" describe --tags --exact-match 2>/dev/null || true)"
  if [[ "${CURRENT}" != "${VERSION}" ]]; then
    echo "A pasta ${WORK_DIR} já contém outra versão (${CURRENT:-sem tag})." >&2
    echo "Remova essa pasta para baixar a versão fixada ${VERSION}." >&2
    exit 1
  fi
fi

echo "Compilando a extensão nativa do Vibe Studio..."
(
  cd "${ROOT}/extensions/vibe-studio-tools"
  npm install --no-package-lock --ignore-scripts --no-audit --no-fund
  npm run compile
)

export VIBE_STUDIO_ROOT="${ROOT}"
node <<'NODE'
const fs = require('node:fs');
const path = require('node:path');

const root = process.env.VIBE_STUDIO_ROOT;
const workDir = path.join(root, '.build', 'code-oss');
const upstreamPath = path.join(workDir, 'product.json');
const overlayPath = path.join(root, 'distribution', 'product.json');

const upstream = JSON.parse(fs.readFileSync(upstreamPath, 'utf8'));
const overlay = JSON.parse(fs.readFileSync(overlayPath, 'utf8'));
const merged = { ...upstream, ...overlay };

fs.writeFileSync(upstreamPath, JSON.stringify(merged, null, 2) + '\n');
console.log('Identidade Vibe Studio e galeria Open VSX aplicadas ao product.json.');
NODE

if ! command -v rsvg-convert >/dev/null 2>&1; then
  echo "Dependência ausente: rsvg-convert (pacote librsvg2-bin)." >&2
  exit 1
fi
rsvg-convert --width=512 --height=512 --output="${WORK_DIR}/resources/linux/code.png" "${ROOT}/assets/vibe-studio.svg"

cd "${WORK_DIR}"
echo "Instalando dependências do Code - OSS ${VERSION}..."
pnpm install --frozen-lockfile

echo "Compilando Vibe Studio para Linux x64..."
pnpm run gulp vscode-linux-x64

echo
APP_DIR="${ROOT}/.build/VSCode-linux-x64"
EXTENSION_DIR="${APP_DIR}/resources/app/extensions/vibe-studio-tools"
if [[ ! -d "${APP_DIR}" ]]; then
  echo "Diretório de saída não encontrado: ${APP_DIR}" >&2
  exit 1
fi
mkdir -p "${EXTENSION_DIR}"
cp "${ROOT}/extensions/vibe-studio-tools/package.json" "${EXTENSION_DIR}/"
cp "${ROOT}/extensions/vibe-studio-tools/README.md" "${EXTENSION_DIR}/"
cp -R "${ROOT}/extensions/vibe-studio-tools/out" "${EXTENSION_DIR}/out"
cp -R "${ROOT}/extensions/vibe-studio-tools/media" "${EXTENSION_DIR}/media"
cp -R "${ROOT}/extensions/vibe-studio-tools/themes" "${EXTENSION_DIR}/themes"
cp "${ROOT}/docs/LEGAL-NOTICES.md" "${APP_DIR}/VIBE-STUDIO-NOTICES.md"

echo "Extensão Ferramentas do Vibe Studio instalada como extensão integrada."
echo "Compilação concluída em ${APP_DIR}."
echo "A compilação não instala o aplicativo no sistema."

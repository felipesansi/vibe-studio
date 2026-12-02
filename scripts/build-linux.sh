#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${ROOT}/build"

if ! command -v cmake >/dev/null 2>&1; then
    echo "CMake is required. Install cmake and a C++20 compiler." >&2
    exit 1
fi

cmake -S "${ROOT}" -B "${BUILD_DIR}" -DCMAKE_BUILD_TYPE=Release
cmake --build "${BUILD_DIR}" --parallel
cmake --build "${BUILD_DIR}" --target package

echo "Build completed: ${BUILD_DIR}/vibe-studio"
echo "Debian package:"
find "${BUILD_DIR}" -maxdepth 1 -type f -name '*.deb' -print

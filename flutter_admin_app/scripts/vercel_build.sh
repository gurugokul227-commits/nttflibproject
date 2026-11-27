#!/usr/bin/env bash
set -euo pipefail

echo "[BookSphere Vercel Build] Starting Flutter Web + PWA build..."

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${APP_DIR}"

FLUTTER_VERSION="3.47.9"
FLUTTER_DIR="${FLUTTER_DIR:-/tmp/flutter-sdk}"

if command -v flutter >/dev/null 2>&1; then
  echo "[BookSphere Vercel Build] Using preinstalled Flutter: $(command -v flutter)"
else
  if [ ! -x "${FLUTTER_DIR}/bin/flutter" ]; then
    echo "[BookSphere Vercel Build] Installing Flutter SDK (${FLUTTER_VERSION}) into ${FLUTTER_DIR}..."
    rm -rf "${FLUTTER_DIR}"
    if ! git clone --depth 1 --branch "${FLUTTER_VERSION}" https://github.com/flutter/flutter.git "${FLUTTER_DIR}"; then
      echo "[BookSphere Vercel Build] Exact tag ${FLUTTER_VERSION} unavailable, falling back to stable branch..."
      git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
    fi
  fi
  export PATH="${FLUTTER_DIR}/bin:${PATH}"
  git config --global --add safe.directory "${FLUTTER_DIR}" || true
fi

export PUB_CACHE="${PUB_CACHE:-/tmp/.pub-cache}"

flutter --version
flutter config --enable-web --no-analytics
flutter pub get
flutter build web --release

if command -v node >/dev/null 2>&1; then
  node scripts/generate_sw_manifest.mjs
else
  echo "[BookSphere Vercel Build] Warning: Node.js not found; using default sw.js precache manifest."
fi

echo "[BookSphere Vercel Build] Build completed at ${APP_DIR}/build/web"


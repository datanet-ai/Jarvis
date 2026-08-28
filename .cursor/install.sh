#!/usr/bin/env bash
# Idempotent repository bootstrap for the OpenJarvis Cloud Agent environment.
#
# The base snapshot already provides the toolchain (uv, Rust 1.88, Node 22 with
# npm 11.19.0, and a uv-managed CPython 3.12). This script only refreshes
# repository-derived state after checkout: Python deps, the native PyO3
# extension, and the frontend. It is safe to run repeatedly.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

# uv installs to ~/.local/bin (also symlinked into /usr/local/bin in the
# snapshot); make sure it resolves even on a minimal PATH.
export PATH="$HOME/.local/bin:$PATH"

# Match CI: use a uv-managed CPython 3.12 (the system 3.12.3 has an older
# generator-finalization behavior that fails one IMAP connector test; CI's
# actions/setup-python "3.12" uses a newer patch where it passes).
export UV_PYTHON_PREFERENCE=only-managed
uv python install 3.12

echo "==> Syncing Python dependencies (uv sync)"
uv sync --python 3.12 --extra dev --extra framework-comparison --extra server

echo "==> Building the openjarvis_rust PyO3 extension (maturin develop)"
uv run maturin develop --manifest-path rust/crates/openjarvis-python/Cargo.toml

echo "==> Installing and building the frontend chat UI (npm ci + build)"
# corepack provides a working npm 11.19.0 (the version pinned in
# frontend/package.json "packageManager"); the download prompt is disabled so
# the shim is non-interactive.
export COREPACK_ENABLE_DOWNLOAD_PROMPT=0
(
  cd frontend
  npm ci
  # Build into src/openjarvis/server/static so `jarvis serve` serves the UI.
  npm run build
)

echo "==> OpenJarvis environment install complete"

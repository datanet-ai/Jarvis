#!/usr/bin/env bash
# Per-boot startup for the OpenJarvis Cloud Agent environment.
#
# OpenJarvis is a local-first personal AI stack, so the environment ships with
# Ollama and a small pre-pulled model (qwen2.5:0.5b). This runs the Ollama
# daemon so `jarvis ask`, `jarvis chat`, and `jarvis serve` work out of the box.
#
# The daemon is run in the FOREGROUND (attached) so the platform keeps it alive
# for the lifetime of the agent — backgrounding here would let the process be
# reaped once the start command returns. Best-effort: if Ollama is unavailable
# the script exits 0 so it never blocks a boot (build/lint/test do not need it).
set -uo pipefail

if ! command -v ollama >/dev/null 2>&1; then
  echo "ollama not found; skipping local model daemon (build/test unaffected)"
  exit 0
fi

# If a daemon is already listening (e.g. start re-invoked), don't start a second.
if curl -fsS http://127.0.0.1:11434/api/version >/dev/null 2>&1; then
  echo "Ollama already running at http://127.0.0.1:11434"
  exit 0
fi

echo "Starting Ollama daemon (foreground) at http://127.0.0.1:11434 ..."
exec ollama serve

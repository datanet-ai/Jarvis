#!/usr/bin/env bash
# Per-boot startup for the OpenJarvis Cloud Agent environment.
#
# OpenJarvis is a local-first personal AI stack, so the environment ships with
# Ollama and a small pre-pulled model (qwen2.5:0.5b). This starts the Ollama
# daemon so `jarvis ask`, `jarvis chat`, and `jarvis serve` work out of the box.
#
# Best-effort by design: never fail the boot if Ollama is unavailable — the
# build/lint/test workflow does not depend on it.
set -uo pipefail

if ! command -v ollama >/dev/null 2>&1; then
  echo "ollama not found; skipping local model daemon (build/test unaffected)"
  exit 0
fi

# Already reachable? Don't start a duplicate.
if curl -fsS http://127.0.0.1:11434/api/version >/dev/null 2>&1; then
  echo "Ollama already running"
  exit 0
fi

echo "Starting Ollama daemon..."
nohup ollama serve >/tmp/ollama.log 2>&1 &

# Wait briefly for readiness so downstream `jarvis` calls succeed.
for _ in $(seq 1 20); do
  if curl -fsS http://127.0.0.1:11434/api/version >/dev/null 2>&1; then
    echo "Ollama is ready at http://127.0.0.1:11434"
    exit 0
  fi
  sleep 0.5
done

echo "Ollama did not report ready in time; see /tmp/ollama.log (non-fatal)"
exit 0

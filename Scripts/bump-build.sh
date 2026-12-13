#!/bin/bash
# Incrementa o build number (CURRENT_PROJECT_VERSION) no project.yml e
# regenera o projeto. Use antes de arquivar um novo build para o
# App Store Connect, que exige build numbers sempre crescentes.
set -euo pipefail

cd "$(dirname "$0")/.."

current=$(sed -nE 's/^[[:space:]]*CURRENT_PROJECT_VERSION: ([0-9]+)[[:space:]]*$/\1/p' project.yml | head -1)

if [ -z "$current" ]; then
  echo "❌ CURRENT_PROJECT_VERSION não encontrado no project.yml"
  exit 1
fi

next=$((current + 1))
sed -i '' -E "s/^([[:space:]]*)CURRENT_PROJECT_VERSION: [0-9]+/\1CURRENT_PROJECT_VERSION: $next/" project.yml

echo "🔢 Build number: $current → $next"
echo "ℹ️ Rode 'just generate' para aplicar ao projeto antes de arquivar"

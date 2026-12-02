#!/usr/bin/env bash
# push-and-build.sh — padroniza identidade, commita pendências, push para o
# remote github e roda a bateria de build/validação do flake.
#
# Uso: ./scripts/push-and-build.sh [mensagem-do-commit]
#
# Se nenhuma mensagem for dada, usa "feat: sync pending changes" com a
# linha de atribuição exigida pelo repositório.
set -Eeuo pipefail

cd "$(dirname "$0")/.."

# --- Identidade padronizada ------------------------------------------------
git config user.name "joaoferraz4986-dot"
git config user.email "joaoferaz4986@gmail.com"

# --- O que será commitado --------------------------------------------------
# .research/ são clones temporários de pesquisa: nunca entram no commit.
# O resto (flake.lock, applications.nix, flatpak.nix, etc.) entra.
git add -- ':!*.research*' ':!/.research' ':!/.claude/settings.json'

if ! git diff --cached --quiet; then
  MSG="${1:-feat: sync pending changes}"
  git commit -m "$MSG" -m "Co-Authored-By: Claude Code <noreply@anthropic.com>"
  echo "commit criado: $(git log --oneline -1)"
else
  echo "sem alterações para commitar"
fi

# --- Push ------------------------------------------------------------------
echo "fazendo push para o remote github..."
git push origin HEAD:main

# --- Build / validação -----------------------------------------------------
echo "rodando nix flake check..."
nix flake check --no-update-lock-file

echo "rodando build do toplevel latitude..."
nix build .#nixosConfigurations.latitude.config.system.build.toplevel

echo "rodando build do toplevel myMachine..."
nix build .#nixosConfigurations.myMachine.config.system.build.toplevel

echo "tudo concluído com sucesso."

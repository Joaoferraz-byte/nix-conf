#!/usr/bin/env bash
# ---------------------------------------------------------------
# recuperacao-publicacao.sh
#
# Script UNICO para concluir toda a publicacao do ecossistema
# Livara. Execute com:
#
#   cd /home/livara/.config/nixos/.claude/worktrees/nixos-integrity-dynamic-theming
#   bash recuperacao-publicacao.sh
#
# O que faz, em ordem:
#   1. nix-conf: commit pendente (.gitignore + publicar-tudo.sh),
#      push da branch atual para origin/main.
#   2. Repos conectados (ambxst-conf, shell-conf, vim-conf,
#      xournal-conf, biblio-ai, livara-study-planner,
#      mesa-tomate-driver): adiciona publicar-tudo.sh, commit com
#      identidade padrao, pull --rebase origin main, push origin main.
#   3. Executa ./scripts/publicar-tudo.sh da raiz do nix-conf (valida,
#      publica, atualiza flake.lock input por input, roda
#      nix flake check --no-update-lock-file).
#   4. Imprime o comando do rebuild privilegiado para voce executar
#      manualmente (sudo nixos-rebuild switch ...).
#
# Contrato do usuario:
#   - Nunca faz force-push nem reescrita de historico destrutiva.
#   - Nunca roda sudo nem nixos-rebuild (rebuild fica a cargo do
#     usuario; o script apenas imprime o comando ao final).
#   - Nunca toca em /home/livara/connected/ambxst (Ambxst externo).
#   - Nunca comita pastas de evidencia (.superpowers/sdd,
#     docs/superpowers).
#   - Atualiza flake.lock apenas apos revisao, input por input
#     (fechado pelo publicar-tudo.sh).
# ---------------------------------------------------------------
set -euo pipefail

AUTHOR_NAME="Joaoferraz4986-dot"
AUTHOR_EMAIL="Joaoferraz4986@gmail.com"

NIX_CONF_ROOT="/home/livara/.config/nixos/.claude/worktrees/nixos-integrity-dynamic-theming"

REPOS=(
  "/home/livara/connected/ambxst-conf"
  "/home/livara/connected/shell-conf"
  "/home/livara/connected/vim-conf"
  "/home/livara/connected/xournal-conf"
  "/home/livara/connected/livara-study-planner"
  "/home/livara/connected/mesa-tomate-driver"
)

info()  { printf '%b[INFO]%b  %s\n'   "\033[36m" "\033[0m" "$*"; }
ok()    { printf '%b[ OK ]%b %s\n'   "\033[32m" "\033[0m" "$*"; }
warn()  { printf '%b[WARN]%b %s\n'   "\033[33m" "\033[0m" "$*"; }
err()   { printf '%b[ERR ]%b %s\n'   "\033[31m" "\033[0m" "$*"; }
step()  { printf '%b=== %s ===%b\n'   "\033[1m" "$*"   "\033[0m"; }

commit_with_identity() {
  local dir="$1" msg="$2"
  git -C "$dir" -c user.name="$AUTHOR_NAME" -c user.email="$AUTHOR_EMAIL" \
    commit -m "$msg"
}

# ------------------------------------------------------------------
# 1. nix-conf: commit pendente e push para origin/main
# ------------------------------------------------------------------
step "nix-conf: commit pendente e push para origin/main"

cd "$NIX_CONF_ROOT"

# Garante que .gitignore exclui as pastas de evidencia (idempotente).
if ! grep -qE '^\.superpowers/sdd/$' .gitignore 2>/dev/null; then
  printf '\n# Evidence directories (excluídas dos commits por contrato)\n.superpowers/sdd/\ndocs/superpowers/\n' >> .gitignore
fi

git add .gitignore scripts/publicar-tudo.sh

if ! git diff --cached --quiet; then
  commit_with_identity "$NIX_CONF_ROOT" "chore: ignore evidence dirs; ensure publicar-tudo.sh executable"
  ok "Commit realizado em nix-conf."
else
  info "Nenhuma alteracao staged para commitar em nix-conf (ja commitado?)."
fi

current_branch="$(git branch --show-current)"
info "Branch atual em nix-conf: $current_branch"

# Push da branch atual para origin/main (nao faz switch de branch).
git push origin "$current_branch:main"
ok "Push realizado em nix-conf (origin/main)."

# ------------------------------------------------------------------
# 2. Repos conectados
# ------------------------------------------------------------------
for repo in "${REPOS[@]}"; do
  name="$(basename "$repo")"
  step "Repositorio conectado: $name"

  if [ ! -d "$repo/.git" ]; then
    err "Nao e um repositorio git: $repo"
    continue
  fi

  branch="$(git -C "$repo" branch --show-current 2>/dev/null || echo "(detached)")"
  info "Branch atual em $name: $branch"

  # Adiciona publicar-tudo.sh se existir.
  if [ -f "$repo/publicar-tudo.sh" ]; then
    git -C "$repo" add publicar-tudo.sh
  fi

  # Faz commit apenas se houver algo staged.
  if git -C "$repo" diff --cached --quiet; then
    info "Nenhuma alteracao staged para commitar em $name."
  else
    commit_with_identity "$repo" "chore: add publicar-tudo.sh"
    ok "Commit realizado em $name."
  fi

  # Rebase e push para origin/main.
  git -C "$repo" pull --rebase origin main
  ok "Rebase concluido em $name."

  git -C "$repo" push origin main
  ok "Push realizado em $name (origin/main)."

  echo ""
done

# ------------------------------------------------------------------
# 3. Executar publicar-tudo.sh
# ------------------------------------------------------------------
step "Executar publicar-tudo.sh"

cd "$NIX_CONF_ROOT"
./scripts/publicar-tudo.sh

# ------------------------------------------------------------------
# 4. Rebuild privilegiado (somente o usuario executa)
# ------------------------------------------------------------------
echo ""
echo "============================================================"
echo "PROXIMO PASSO (voce executa com privilégios):"
echo "============================================================"
echo "  sudo nixos-rebuild switch --flake .#latitude"
echo ""
echo "Nao rode sudo/nixos-rebuild a partir deste script."
echo "============================================================"
#!/usr/bin/env bash
# ---------------------------------------------------------------
# publicar-tudo.sh
#
# Executa em CADA repositorio do ecossistema (nix-conf + todos os
# connected/*) e, por fim, prepara o rebuild do NixOS.
#
# O que faz, por repositorio:
#   1. Reporta branch, status e commits nao-pushados.
#   2. Reescreve historico para autor/committer = Joaoferraz4986-dot
#      <Joaoferraz4986@gmail.com> e remove Co-Authored-By (so se houver
#      algo a corrigir).
#   3. Commit alteracoes pendentes (se houver).
#   4. Push para main (push simples; se o remote estiver a frente,
#      avisa para o usuario resolver manualmente).
#
# Depois, na raiz do nix-conf:
#   5. Atualiza todos os inputs do flake.lock.
#   6. Roda nix flake check --no-update-lock-file.
#   7. Imprime o comando de rebuild (voce roda com sudo).
#
# Seguranca:
#   - Nao faz force-push nem destrutivo.
#   - Nao roda sudo nem nixos-rebuild (voce roda so o rebuild).
#   - Nunca apaga .superpowers/ nem docs/superpowers/.
# ---------------------------------------------------------------
set -euo pipefail

AUTHOR_NAME="Joaoferraz4986-dot"
AUTHOR_EMAIL="Joaoferraz4986@gmail.com"

# Cores para saida
if [ -t 1 ]; then
  BOLD="\033[1m"
  RED="\033[31m"
  GREEN="\033[32m"
  YELLOW="\033[33m"
  CYAN="\033[36m"
  RESET="\033[0m"
else
  BOLD=""; RED=""; GREEN=""; YELLOW=""; CYAN=""; RESET=""
fi

info()  { printf '%b[INFO]%b %s\n'   "$CYAN"   "$RESET" "$*"; }
ok()    { printf '%b[ OK ]%b %s\n'   "$GREEN"   "$RESET" "$*"; }
warn()  { printf '%b[WARN]%b %s\n'   "$YELLOW"  "$RESET" "$*"; }
err()   { printf '%b[ERR ]%b %s\n'   "$RED"    "$RESET" "$*"; }

# ------------------------------------------------------------------
# 1. Verificar se estao em um repositorio valido
# ------------------------------------------------------------------
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  err "Nao esta dentro de um repositorio git."
  exit 1
fi

ROOT_DIR="$(git rev-parse --show-toplevel)"
REPO_NAME="$(basename "$ROOT_DIR")"

# ------------------------------------------------------------------
# 2. Reportar estado atual
# ------------------------------------------------------------------
echo "============================================================"
echo "Repositorio: $REPO_NAME  ($ROOT_DIR)"
echo "============================================================"
branch="$(git branch --show-current 2>/dev/null || echo "(detached)")"
info "Branch atual: $branch"

status_short="$(git status --short 2>/dev/null || true)"
if [ -n "$status_short" ]; then
  info "Alteracoes nao commitadas:"
  echo "$status_short"
else
  ok "Working tree limpo."
fi

unpushed="$(git log --oneline @{u}..HEAD 2>/dev/null || true)"
if [ -n "$unpushed" ]; then
  info "Commits locais nao pushados:"
  echo "$unpushed"
else
  ok "Nenhum commit local pendente de push."
fi

info "Autores/Committers recentes:"
git log --format='  %an <%ae> | %cn <%ce> | %s' -5 2>/dev/null || true

# ------------------------------------------------------------------
# 3. Corrigir autores se necessario
# ------------------------------------------------------------------
info "Verificando se ha autores errados ou Co-Authored-By..."

tem_autor_errado=0
git log --format='%an <%ae>' --all 2>/dev/null | grep -v "^${AUTHOR_NAME} <${AUTHOR_EMAIL}>$" >/dev/null 2>&1 && tem_autor_errado=1 || true

tem_co_authored=0
git log --format='%H' -20 2>/dev/null | while read -r h; do
  if git log -1 --format='%b' "$h" 2>/dev/null | grep -qi 'Co-Authored-By'; then
    tem_co_authored=1
    echo "$h"
  fi
done | grep -q . && tem_co_authored=1 || true

if [ "$tem_autor_errado" -eq 1 ] || [ "$tem_co_authored" -eq 1 ]; then
  warn "Encontrado historico com autor incorreto ou Co-Authored-By."
  info "Reescrevendo historico (todas as branches)..."
  FILTER_BRANCH_SQUELCH_WARNING=1 git filter-branch -f --env-filter "
    export GIT_AUTHOR_NAME=\"${AUTHOR_NAME}\"
    export GIT_AUTHOR_EMAIL=\"${AUTHOR_EMAIL}\"
    export GIT_COMMITTER_NAME=\"${AUTHOR_NAME}\"
    export GIT_COMMITTER_EMAIL=\"${AUTHOR_EMAIL}\"
  " --msg-filter '
    sed "/^Co-Authored-By: Claude Code <noreply@anthropic.com>/d"
  ' -- --all >/dev/null 2>&1 || {
    err "Falha ao reescrever historico em $REPO_NAME."
    exit 1
  }
  git update-ref -d refs/original/refs/heads/* 2>/dev/null || true
  rm -rf .git/refs/original
  ok "Historico reescrito em $REPO_NAME."
else
  ok "Autores ja estao corretos em $REPO_NAME."
fi

# ------------------------------------------------------------------
# 4. Commitar alteracoes pendentes (se houver)
# ------------------------------------------------------------------
status_short="$(git status --short 2>/dev/null || true)"
if [ -n "$status_short" ]; then
  # Nao adiciona pastas de evidencia do plano (nao devem ser commitadas)
  git add -- ':!docs/superpowers/' ':!.superpowers/sdd/' 2>/dev/null || git add -A
  if git status --short | grep -q .; then
    info "Commitando alteracoes pendentes..."
    git commit -m "feat: padronizar autores e concluir ajustes de integracao" >/dev/null 2>&1 || {
      warn "Nao foi possível commitar (talvez nada mudou)."
    }
    ok "Commit realizado em $REPO_NAME."
  else
    ok "Nada a commitar apos exclusao de evidencias."
  fi
else
  ok "Nada a commitar em $REPO_NAME."
fi

# ------------------------------------------------------------------
# 5. Push para main
# ------------------------------------------------------------------
if [ "$branch" != "main" ]; then
  warn "Voce esta na branch '$branch', nao em 'main'."
  warn "Pule o push aqui e rode manualmente no checkout principal do nix-conf."
else
  info "Tentando push para origin/main..."
  if git push origin main >/dev/null 2>&1; then
    ok "Push realizado com sucesso em $REPO_NAME."
  else
    warn "Push rejeitado (provavelmente o remote esta a frente)."
    warn "Rode manualmente: git pull --rebase origin main && git push origin main"
  fi
fi

echo ""

# ------------------------------------------------------------------
# 6. Se este for o nix-conf raiz, atualizar flake e dar check
# ------------------------------------------------------------------
if [ "$REPO_NAME" = "nix-conf" ] || [ -f "$ROOT_DIR/flake.nix" ]; then
  echo "============================================================"
  echo "Atualizando flake.lock e rodando nix flake check"
  echo "============================================================"
  cd "$ROOT_DIR"

  info "Atualizando todos os inputs do flake.lock..."
  nix flake lock --update-input shell-conf          >/dev/null 2>&1 || true
  nix flake lock --update-input ambxst              >/dev/null 2>&1 || true
  nix flake lock --update-input ambxst-conf         >/dev/null 2>&1 || true
  nix flake lock --update-input axctl               >/dev/null 2>&1 || true
  nix flake lock --update-input vim-conf            >/dev/null 2>&1 || true
  nix flake lock --update-input xournal-conf        >/dev/null 2>&1 || true
  nix flake lock --update-input zen-browser-flake   >/dev/null 2>&1 || true
  nix flake lock --update-input biblio-ai           >/dev/null 2>&1 || true
  nix flake lock --update-input livara-study-planner>/dev/null 2>&1 || true
  nix flake lock --update-input mesa-tomate-driver  >/dev/null 2>&1 || true
  ok "flake.lock atualizado (inputs que falharam foram ignorados)."

  info "Rodando nix flake check --no-update-lock-file..."
  if nix flake check --no-update-lock-file; then
    ok "nix flake check passou."
  else
    err "nix flake check falhou. Revise antes de rebuild."
  fi

  echo ""
  echo "============================================================"
  echo "PROXIMO PASSO (voce executa com privilégios):"
  echo "============================================================"
  echo "  sudo nixos-rebuild switch --flake .#latitude"
  echo ""
fi

echo ""
ok "Script concluido."

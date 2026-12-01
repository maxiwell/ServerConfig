# Funções comuns do git-worktree-add e do git-worktree-remove (carregado com "source").
#
# Cada projeto "ensina" o que fazer com hooks, procurados nesta ordem (roda todos os que existirem):
#   <repo>/.worktree-hooks/<hook>              versionado no projeto (vale pra quem clonar)
#   ~/.config/git-worktree/<projeto>/<hook>    pessoal, distribuído pelo ServerConfig
# <projeto> é o nome do repositório no remote (o clone pode ter outro nome de pasta); sem remote, o da pasta.
# Hooks: post-add (depois de criar o worktree) e pre-remove (antes de removê-lo).
# Rodam dentro do worktree, com REPO_ROOT, WT_PATH e WT_NAME no ambiente. Sem bit de execução, rodam com bash.

GIT_WORKTREE_HOOKS_HOME="${GIT_WORKTREE_HOOKS_HOME:-$HOME/.config/git-worktree}"

# Raiz do checkout principal: de dentro de um worktree, o show-toplevel apontaria pra ele
wt_repo_root() {
    dirname "$(git rev-parse --path-format=absolute --git-common-dir)"
}

wt_project_name() {
    local url
    url=$(git -C "$1" remote get-url origin 2>/dev/null \
        || git -C "$1" remote get-url "$(git -C "$1" remote | head -n1)" 2>/dev/null)
    url=${url%/}
    url=${url%.git}
    basename "${url:-$1}"
}

# wt_run_hooks <hook>: precisa de REPO_ROOT, WT_PATH e WT_NAME definidos. Falha de um hook só avisa.
wt_run_hooks() {
    local hook=$1 f status
    for f in "$REPO_ROOT/.worktree-hooks/$hook" \
             "$GIT_WORKTREE_HOOKS_HOME/$(wt_project_name "$REPO_ROOT")/$hook"; do
        [ -f "$f" ] || continue
        echo "==> $hook: ${f/#$HOME/\~}"
        (
            cd "$WT_PATH" 2>/dev/null || cd "$REPO_ROOT" || exit 1
            export REPO_ROOT WT_PATH WT_NAME
            if [ -x "$f" ]; then "$f"; else bash "$f"; fi
        )
        status=$?
        [ "$status" -eq 0 ] || echo "Hook $f terminou com erro ($status)" >&2
    done
}

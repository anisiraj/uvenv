# uvenv - conda-like named environments for uv
# Stores envs in $UV_VENV_HOME (default ~/.uv_venvs). A project's local .venv
# becomes a symlink into the store, so the exact (compiled) env lives in one
# place, is reusable across projects, and survives `rm -rf` of a project dir.
# See: man uvenv  |  https://github.com/anisiraj/uvenv

UV_VENV_HOME="${UV_VENV_HOME:-$HOME/.uv_venvs}"

uvenv() {
    local cmd="$1"; shift 2>/dev/null
    local store="$UV_VENV_HOME"
    mkdir -p "$store"

    case "$cmd" in
    create|new)
        local name="$1"; shift 2>/dev/null
        [ -z "$name" ] && { echo "usage: uvenv create <name> [uv args]"; return 1; }
        local target="$store/$name"
        if [ -e "$target" ]; then
            echo "uvenv: '$name' already exists at $target"; return 1
        fi
        if [ -f pyproject.toml ]; then
            echo "uvenv: building '$name' from ./pyproject.toml"
            UV_PROJECT_ENVIRONMENT="$target" uv sync "$@" || return 1
        else
            echo "uvenv: no pyproject.toml; creating bare env '$name'"
            uv venv "$@" "$target" || return 1
        fi
        echo "uvenv: created $target  (use 'uvenv load $name' or 'uvenv link $name')"
        ;;
    save)
        local name="$1"
        [ -z "$name" ] && { echo "usage: uvenv save <name>"; return 1; }
        local src="$PWD/.venv"
        local target="$store/$name"
        if [ ! -d "$src" ] && [ ! -L "$src" ]; then
            echo "uvenv: no ./.venv in $PWD"; return 1
        fi
        if [ -L "$src" ]; then
            echo "uvenv: ./.venv is already a symlink (-> $(readlink "$src")); nothing to save"; return 1
        fi
        if [ -e "$target" ]; then
            echo "uvenv: '$name' already exists at $target"; return 1
        fi
        local oldpath; oldpath="$(cd "$src" && pwd -P)"
        echo "uvenv: moving $src -> $target"
        mv "$src" "$target" || return 1
        # Rewrite hardcoded absolute paths in text files under bin/ (shebangs,
        # activate scripts). Binaries (python, *.so) are skipped via grep -I.
        grep -rIl --null -F "$oldpath" "$target/bin" 2>/dev/null \
            | xargs -0 -r sed -i "s|$oldpath|$target|g"
        ln -s "$target" "$src"
        echo "uvenv: saved '$name' and linked ./.venv -> $target"
        ;;
    link)
        local name="$1"
        [ -z "$name" ] && { echo "usage: uvenv link <name>"; return 1; }
        local target="$store/$name"
        [ -d "$target" ] || { echo "uvenv: no stored env '$name'"; return 1; }
        if [ -e "$PWD/.venv" ] || [ -L "$PWD/.venv" ]; then
            echo "uvenv: ./.venv already exists; remove it first"; return 1
        fi
        ln -s "$target" "$PWD/.venv"
        echo "uvenv: linked ./.venv -> $target"
        ;;
    load|activate|use)
        local name="$1"
        [ -z "$name" ] && { echo "usage: uvenv load <name>"; return 1; }
        local target="$store/$name"
        [ -f "$target/bin/activate" ] || { echo "uvenv: no stored env '$name'"; return 1; }
        # shellcheck disable=SC1090
        source "$target/bin/activate"
        echo "uvenv: activated '$name'"
        ;;
    deactivate|off)
        if type deactivate >/dev/null 2>&1; then deactivate; echo "uvenv: deactivated";
        else echo "uvenv: no active env"; fi
        ;;
    list|ls)
        local found= d
        for d in "$store"/*/; do
            [ -d "$d" ] || continue
            found=1; break
        done
        if [ -z "$found" ]; then
            echo "uvenv: no stored envs in $store"; return 0
        fi
        echo "Stored envs in $store:"
        for d in "$store"/*/; do
            [ -d "$d" ] || continue
            local n; n="$(basename "$d")"
            local sz; sz="$(du -sh "$d" 2>/dev/null | cut -f1)"
            printf "  %-24s %s\n" "$n" "$sz"
        done
        ;;
    path)
        local name="$1"
        [ -z "$name" ] && { echo "usage: uvenv path <name>"; return 1; }
        echo "$store/$name"
        ;;
    rm|remove|delete)
        local name="$1"
        [ -z "$name" ] && { echo "usage: uvenv rm <name>"; return 1; }
        local target="$store/$name"
        [ -d "$target" ] || { echo "uvenv: no stored env '$name'"; return 1; }
        printf "uvenv: delete %s (%s)? [y/N] " "$target" "$(du -sh "$target" 2>/dev/null | cut -f1)"
        local ans; read -r ans
        case "$ans" in
            y|Y|yes) rm -rf "$target"; echo "uvenv: removed '$name'";;
            *) echo "uvenv: aborted";;
        esac
        ;;
    which|current)
        if [ -n "$VIRTUAL_ENV" ]; then echo "$VIRTUAL_ENV"; else echo "uvenv: no active env"; fi
        ;;
    ""|help|-h|--help)
        cat <<'EOF'
uvenv - conda-like named environments for uv  (see: man uvenv)

  uvenv create <name> [uv args]   build a stored env from ./pyproject.toml or bare
  uvenv save <name>               move ./.venv into the store, symlink it back
  uvenv load <name>               activate a stored env in this shell
  uvenv deactivate                deactivate current env
  uvenv link <name>               symlink ./.venv -> stored env
  uvenv list                      list stored envs with sizes
  uvenv path <name>               print path of a stored env
  uvenv rm <name>                 delete a stored env (asks first)
  uvenv which                     show the active env
EOF
        ;;
    *)
        echo "uvenv: unknown command '$cmd' (try 'uvenv help')"; return 1
        ;;
    esac
}

# Bash tab-completion for stored env names (skipped under non-bash shells).
if [ -n "$BASH_VERSION" ]; then
    _uvenv_complete() {
        local cur="${COMP_WORDS[COMP_CWORD]}"
        local prev="${COMP_WORDS[COMP_CWORD-1]}"
        if [ "$COMP_CWORD" -eq 1 ]; then
            COMPREPLY=( $(compgen -W "save create load activate deactivate link list path rm which help" -- "$cur") )
        elif [[ "$prev" =~ ^(load|activate|use|link|path|rm|remove|delete)$ ]]; then
            local names; names="$(cd "$UV_VENV_HOME" 2>/dev/null && ls -d */ 2>/dev/null | sed 's:/$::')"
            COMPREPLY=( $(compgen -W "$names" -- "$cur") )
        fi
    }
    complete -F _uvenv_complete uvenv
fi

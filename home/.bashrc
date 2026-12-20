# ======================================================================
# ~/.bashrc
# ----------------------------------------------------------------------
# Loader only. Owner: this repository. Do not append to this file:
# installers that want to add lines belong in ~/.bashrc.local instead.
#
# Behaviour lives in ~/.config/bash/ (config/bash/ in the repo):
#   env.sh      PATH and exported variables, sourced first, every bash
#   rc.d/*.sh   interactive modules, sourced in lexical order
#   ~/.bashrc.local   machine-local overrides, always last (not versioned)
#
# Set DOTFILES_TRACE=1 to print each module as it is sourced.
# ======================================================================

_dotfiles_bash_dir="${XDG_CONFIG_HOME:-$HOME/.config}/bash"

# ----------------------------------------------------------------------
# 1. Environment (every bash, interactive or not)
# ----------------------------------------------------------------------
# Sourced before the guard so `ssh host cmd` and non-login terminals see
# the same PATH as a login shell. Must stay silent.

if [[ -r "$_dotfiles_bash_dir/env.sh" ]]; then
    # shellcheck source=/dev/null
    . "$_dotfiles_bash_dir/env.sh"
fi

# ----------------------------------------------------------------------
# 2. Interactive shell guard
# ----------------------------------------------------------------------

case $- in
    *i*) ;;
      *)
        unset _dotfiles_bash_dir
        return
        ;;
esac

# ----------------------------------------------------------------------
# 3. Modules
# ----------------------------------------------------------------------
# Collected with a known glob state: rc.d/10-shell.sh enables failglob and
# dotglob, which would break this loop when ~/.bashrc is sourced again
# (rebash) or when the directory is empty.

_dotfiles_glob_state="$(shopt -p nullglob failglob dotglob)"
shopt -s nullglob
shopt -u failglob dotglob
_dotfiles_modules=("$_dotfiles_bash_dir"/rc.d/*.sh)
eval "$_dotfiles_glob_state"

for _dotfiles_module in "${_dotfiles_modules[@]}"; do
    if [[ -n "${DOTFILES_TRACE:-}" ]]; then
        printf 'rc.d: %s\n' "${_dotfiles_module##*/}" >&2
    fi
    # shellcheck source=/dev/null
    . "$_dotfiles_module"
done

# ----------------------------------------------------------------------
# 4. Machine-local overrides (never commit; see bashrc.local.example)
# ----------------------------------------------------------------------

if [[ -r "$HOME/.bashrc.local" ]]; then
    if [[ -n "${DOTFILES_TRACE:-}" ]]; then
        printf 'rc.d: %s\n' '.bashrc.local' >&2
    fi
    # shellcheck source=/dev/null
    . "$HOME/.bashrc.local"
fi

unset _dotfiles_bash_dir _dotfiles_glob_state _dotfiles_modules _dotfiles_module

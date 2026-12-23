# rc.d: owner=portable scope=interactive phase=toolchains
# ======================================================================
# rc.d/60-toolchains.sh
# ----------------------------------------------------------------------
# Optional toolchain hooks (pyenv, nvm, direnv, Kiro). Safe on fresh
# machines: missing installs are skipped. No secrets — use ~/.bashrc.local.
# PATH entries and PYENV_ROOT/NVM_DIR live in ~/.config/bash/env.sh.
# ======================================================================


# ======================================================================
# Python version management (pyenv)
# ======================================================================

if command -v pyenv >/dev/null 2>&1; then
    eval "$(pyenv init -)"
fi

# ======================================================================
# Node version management (nvm)
# ======================================================================

[ -s "${NVM_DIR:-$HOME/.nvm}/nvm.sh" ] && \. "${NVM_DIR:-$HOME/.nvm}/nvm.sh"
[ -s "${NVM_DIR:-$HOME/.nvm}/bash_completion" ] && \. "${NVM_DIR:-$HOME/.nvm}/bash_completion"

# ======================================================================
# Kiro env
# ======================================================================

if [[ "${TERM_PROGRAM:-}" == "kiro" ]] && command -v kiro >/dev/null 2>&1; then
    source "$(kiro --locate-shell-integration-path bash)"
fi

# ======================================================================
# DIRENV
# ======================================================================

# Load `.envrc` on cd. Behaviour lives in ~/.config/direnv (direnv.toml, direnvrc).
if command -v direnv >/dev/null 2>&1; then
    eval "$(direnv hook bash)"
fi

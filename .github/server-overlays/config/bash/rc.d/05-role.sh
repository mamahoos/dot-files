# rc.d: owner=role scope=interactive phase=role-facts
# ==============================================================================
# Server profile overlay
# ------------------------------------------------------------------------------
# On the server branch this file is installed as config/bash/rc.d/05-role.sh.
# It lives under .github/server-overlays here so main never loads it.
# Phase 05 on purpose: it exports facts (PROMPT_SHOW_HOST, TERM) that
# 10-shell.sh and 40-prompt.sh read when they load, so it must come first.
# ==============================================================================

export PROMPT_SHOW_HOST=1

# Ghostty may send a terminfo name unavailable on a remote host.
if [[ "${TERM:-}" == *ghostty* ]] &&
    (! command -v infocmp >/dev/null 2>&1 || ! infocmp "${TERM}" &>/dev/null); then
    export TERM=xterm-256color
fi

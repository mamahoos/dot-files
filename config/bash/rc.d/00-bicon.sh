# rc.d: owner=terminal scope=interactive phase=pre-exec
# ======================================================================
# rc.d/00-bicon.sh
# ----------------------------------------------------------------------
# Persian BiDi support through BiCon, Ghostty only.
# No-op in other terminals, over SSH, or if bicon.bin is not installed.
# ======================================================================

# bicon.bin (the documented converter) instead of the bicon wrapper: under
# Ghostty the wrapper's keymap/font setup is a no-op (it matches TERM=linux
# and TERM=xterm exactly) and it only adds "BiCon started"/"BiCon done"
# banners.
# BICON_ACTIVE tells the child shell started by bicon.bin that BiDi is
# already active, so this file does not exec again (no recursion).
# exec replaces this shell instead of nesting another one.
if [[ -n "${GHOSTTY_RESOURCES_DIR:-}" &&
      -z "${BICON_ACTIVE:-}" ]] &&
    command -v bicon.bin >/dev/null 2>&1; then

    export BICON_ACTIVE=1
    exec bicon.bin "$BASH" -i
fi

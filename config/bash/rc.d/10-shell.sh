# rc.d: owner=portable scope=interactive phase=shell-behavior
# ======================================================================
# 2. Bash history behavior
# ======================================================================

# Ignore duplicates and commands starting with space
HISTCONTROL=ignoreboth

# Append to history instead of overwriting
shopt -s histappend

# History sizes
HISTSIZE=5000
HISTFILESIZE=10000

# ======================================================================
# 3. Shell behavior tweaks
# ======================================================================

# Update LINES and COLUMNS after each command
shopt -s checkwinsize

# Enable ** globbing (optional)
shopt -s globstar

# Enable extended globbing (optional)
shopt -s extglob

# Enable programmable completion (optional)
shopt -s progcomp

# Enable command history (optional)
shopt -s cmdhist

# Append to history instead of overwriting
shopt -s histappend

# Enable failglob to prevent globbing from matching no files
# NOTE: failglob makes an unmatched glob an error, so nullglob (below) never
# takes effect; dotglob makes `*` match dotfiles, so `rm -rf *` also removes
# .git. Both are interactive-only; scripts keep default glob semantics.
shopt -s failglob

# Enable dotglob to include hidden files in globbing
shopt -s dotglob

# Enable nullglob to match no files
shopt -s nullglob

# Enable complete_fullquote to complete quoted arguments
shopt -s complete_fullquote

# Vi editing (matches ~/.inputrc editing-mode)
set -o vi

# ======================================================================
# 4. Color support
# ======================================================================

if command -v dircolors >/dev/null 2>&1; then
    test -r ~/.dircolors \
        && eval "$(dircolors -b ~/.dircolors)" \
        || eval "$(dircolors -b)"
fi

# ======================================================================
# 5. GCC diagnostics coloring
# ======================================================================

export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'

# pre-commit paints Passed/Skipped with hardcoded ANSI backgrounds that clash
# with the terminal theme. A property of this terminal, so it applies to every
# repository rather than being set in one project's .envrc.
export PRE_COMMIT_COLOR=never

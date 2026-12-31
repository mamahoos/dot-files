# rc.d: owner=portable scope=interactive phase=fzf
#
# FZF — Ghostty Green / Bash + Readline
# ------------------------------------------------------------------------------
# Main shortcuts:
#   Ctrl-R         Interactive history picker; selected command replaces prompt
#   Ctrl-T         File/directory picker; selected paths are inserted safely
#   ff             Standalone file picker; prints shell-escaped selected paths
#   Ctrl-X Ctrl-T  Alternate file-picker shortcut
#
# Selection never executes a command. Enter inserts the selection; Esc cancels.

# ==============================================================================
# 1. Terminal and dependencies
# ==============================================================================

if [[ $- == *i* ]]; then
    # Let Ctrl-S reach fzf instead of triggering terminal XOFF.
    stty -ixon 2>/dev/null
fi

# Resolve an executable path, not a Bash alias/function. On Debian, users often
# define "fd" as an alias for "fdfind"; command -v would return that alias text.
_FZF_FD="$(type -P fd || type -P fdfind || true)"

# ==============================================================================
# 2. Shared appearance — Ghostty Green
# ==============================================================================

export FZF_DEFAULT_OPTS='
--no-mouse
--height=80%
--layout=reverse
--info=inline
--border=rounded
--margin=1
--padding=1
--scroll-off=3
--cycle
--color=fg:#B8E8BC,bg:#020603,fg+:#E0F5E2,bg+:#102A16
--color=hl:#4ED66D,hl+:#4ED66D
--color=border:#145C25,separator:#145C25
--color=info:#6F9B76,prompt:#4ED66D,pointer:#4ED66D
--color=marker:#4ED66D,spinner:#4ED66D,header:#6F9B76
'

# ==============================================================================
# 3. History picker — Ctrl-R
# ==============================================================================

# Source order is newest-first. awk removes duplicate commands while keeping
# their newest occurrence. The picker is deliberately read-only.
#
# History shortcuts:
#   Enter       Replace the current prompt with the selected command
#   Esc/Ctrl-C  Cancel; preserve the current prompt
#   Ctrl-R      Toggle fzf sorting (chronological input vs relevance)
#   Ctrl-N/P    Move down/up
#   Ctrl-D/U    Half-page down/up
#   Ctrl-Y      Copy selected command to X11 clipboard (requires xclip)
#   F2/F5       Toggle preview
#   F3          Cycle preview position and size
#
# Preview displays the command as Bash source. It never runs it.
__fzf_history() {
    local selected
    local -a history_items

    mapfile -t history_items < <(
        builtin history |
            sed -E 's/^ *[0-9]+ +//' |
            tac |
            awk 'NF && !seen[$0]++'
    )

    (("${#history_items[@]}")) || return 0

    selected="$(
        printf '%s\n' "${history_items[@]}" |
            fzf \
                --no-sort \
                --no-multi \
                --prompt=' history ❯ ' \
                --header='Enter: insert · Ctrl-R: sort · F2: preview · Esc: cancel' \
                --preview='printf "%s\\n" {} | (batcat --language=bash --style=plain --color=always 2>/dev/null || bat --language=bash --style=plain --color=always 2>/dev/null || cat)' \
                --preview-window='down,35%,wrap,border-top' \
                --bind='ctrl-r:toggle-sort' \
                --bind='ctrl-d:half-page-down,ctrl-u:half-page-up' \
                --bind='ctrl-y:execute-silent(printf "%s" {} | xclip -selection clipboard 2>/dev/null)' \
                --bind='f2:toggle-preview' \
                --bind='f3:change-preview-window(down,35%,wrap,border-top|right,55%,wrap,border-left|right,70%,wrap,border-left)' \
                --bind='f5:toggle-preview'
    )" || return 0

    # Replace the command line; never execute history automatically.
    READLINE_LINE=$selected
    READLINE_POINT=${#READLINE_LINE}
}

# ==============================================================================
# 4. File picker — Ctrl-T / Ctrl-X Ctrl-T
# ==============================================================================

# Candidate source (streamed into fzf — never mapfile the whole tree first):
#   fd/fdfind: respects ignore rules, includes hidden entries, skips .git.
#   find: portable fallback; excludes .git but does not read ignore files.
# Do not pass --follow: from $HOME it walks symlink farms (Steam, toolchains)
# and the picker appears to hang with a blank screen.
#
# File shortcuts:
#   Enter       Insert selected path(s), shell-escaped; does not execute
#   Tab         Mark/unmark an item for multi-selection
#   Ctrl-A      Select all (press Enter to confirm)
#   Ctrl-O      Open current item in Neovim
#   Ctrl-Y      Copy selected path(s) to X11 clipboard (requires xclip)
#   Ctrl-S      Toggle sorting
#   Ctrl-D/U    Half-page down/up
#   F2/F5       Toggle preview
#   F3          Cycle preview position and size
#   F4          Switch right/bottom preview
#   Ctrl-Right  Increase right-side preview width
#   Esc/Ctrl-C  Cancel without changing the command line
#
# Preview:
#   Directories -> eza tree (or ls fallback)
#   Text        -> bat/batcat with line numbers (or sed fallback)
#   Images      -> chafa when installed; otherwise file metadata
#   Binary      -> file metadata; never dump binary bytes into the terminal
#
# %q quoting protects spaces and shell metacharacters in selected filenames.
# Shared selector: returns the selected raw paths, one per line.
# Keeping selection separate lets both ff and the Readline widget reuse one UI.
#
# Preview sits below the list (same as Ctrl-R). A right-side pane plus BiCon
# RTL rewriting can leave the file list at width 0 — fzf still accepts keys
# but draws nothing. F3/F4 still cycle to a right preview.
__fzf_files_select() {
    local preview
    preview='if [[ -d {} ]]; then if command -v eza >/dev/null 2>&1; then command eza --tree --level=2 --color=always --icons=never -- {}; else ls -lah -- {}; fi; elif [[ -f {} ]]; then mime=$(file --mime-type -b -- {} 2>/dev/null); case "$mime" in image/*) if command -v chafa >/dev/null 2>&1; then chafa --size="${FZF_PREVIEW_COLUMNS}x${FZF_PREVIEW_LINES}" -- {}; else file -- {}; fi ;; text/*|application/json|application/xml|application/javascript|application/x-shellscript) if command -v batcat >/dev/null 2>&1; then batcat --style=numbers,changes --color=always --paging=never -- {}; elif command -v bat >/dev/null 2>&1; then bat --style=numbers,changes --color=always --paging=never -- {}; else sed -n "1,300p" -- {}; fi ;; *) file -- {} ;; esac; else printf "No preview available\n"; fi 2>/dev/null | head -300'

    if [[ -n $_FZF_FD ]]; then
        "$_FZF_FD" --hidden --type f --type d \
            --exclude .git --exclude .cache . 2>/dev/null
    else
        find . -path './.git' -prune -o \
            \( -type f -o -type d \) -print 2>/dev/null
    fi | fzf \
        --multi \
        --prompt=' files ❯ ' \
        --header='Tab: select · Enter: confirm · Ctrl-O: nvim · F2: preview' \
        --preview="$preview" \
        --preview-window='down,40%,wrap,border-top' \
        --bind='ctrl-a:select-all' \
        --bind='ctrl-o:execute(nvim -- {})' \
        --bind='ctrl-s:toggle-sort' \
        --bind='ctrl-d:half-page-down,ctrl-u:half-page-up' \
        --bind='ctrl-y:execute-silent(printf "%s\\n" {+} | xclip -selection clipboard 2>/dev/null)' \
        --bind='f2:toggle-preview' \
        --bind='f3:change-preview-window(down,40%,wrap,border-top|right,55%,wrap,border-left|right,70%,wrap,border-left)' \
        --bind='f4:change-preview-window(down,40%,wrap,border-top|right,55%,wrap,border-left)' \
        --bind='f5:toggle-preview' \
        --bind='ctrl-right:change-preview-window(right,55%,wrap,border-left|right,65%,wrap,border-left|right,75%,wrap,border-left)'
}

# Standalone file picker.
# Prints shell-escaped selections for safe copy/paste into a Bash command.
# For paths containing newlines, use the Readline widget instead.
ff() {
    local selected path quoted

    selected="$(__fzf_files_select)" || return 0
    [[ -n $selected ]] || return 0

    while IFS= read -r path; do
        [[ -n $path ]] || continue
        printf -v quoted '%q' "$path"
        printf '%s\n' "$quoted"
    done <<< "$selected"
}

# Readline widget: insert selected paths at the cursor without executing them.
__fzf_files() {
    local selected path quoted insertion left right

    selected="$(__fzf_files_select)" || return 0
    [[ -n $selected ]] || return 0

    insertion=''
    while IFS= read -r path; do
        [[ -n $path ]] || continue
        printf -v quoted '%q' "$path"
        insertion+="$quoted "
    done <<< "$selected"

    [[ -n $insertion ]] || return 0

    left=${READLINE_LINE:0:READLINE_POINT}
    right=${READLINE_LINE:READLINE_POINT}
    READLINE_LINE="${left}${insertion}${right}"
    READLINE_POINT=$((${#left} + ${#insertion}))
}
# ==============================================================================
# 5. Readline bindings
# ==============================================================================

# After ~/.inputrc (vi-insert still has C-t = transpose-chars, C-r =
# reverse-search-history). bind without -m only hits the emacs map, so
# vi-mode Ghostty never saw these. Apply to every map we actually use.
for _fzf_map in emacs vi-insert vi-command; do
    bind -m "$_fzf_map" -x '"\C-r": __fzf_history'
    bind -m "$_fzf_map" -x '"\C-t": __fzf_files'
    bind -m "$_fzf_map" -x '"\C-x\C-t": __fzf_files'
done
unset _fzf_map

# ==============================================================================
# 6. Cleanup
# ==============================================================================

# Keep _FZF_FD available: the picker resolves its candidate source when invoked.

# ==============================================================================
# END
# ==============================================================================

# rc.d: owner=portable scope=interactive phase=prompt
# ============================================================
# Bash Prompt
# ============================================================
# Sourced from ~/.bashrc (rc.d). Rebuilds PS1 each prompt via PROMPT_COMMAND.
# Readline owns vim-mode (`N` in ~/.inputrc). Later slices: SSH host.
# This slice: adaptive paths (pluggable strategies, never abbreviated), red ❯
# on failure, * for dirty worktrees, operation markers, and ↑/↓ vs upstream.
# ============================================================

# Reset
_RESET='\[\e[0m\]'

# Colors (256-color). Kept even if unused yet — later segments reuse them.
_GREEN='\[\e[38;5;114m\]'
_BRIGHT_GREEN='\[\e[38;5;120m\]'
_DIM_GREEN='\[\e[38;5;71m\]'
_GOLD='\[\e[38;5;179m\]'
_RED='\[\e[38;5;203m\]'
_WHITE='\[\e[38;5;252m\]'
_DIM='\[\e[38;5;245m\]'

# Keep virtualenv from prepending its own `(.venv)` segment to PS1.
export VIRTUAL_ENV_DISABLE_PROMPT=1

# Server overlays can enable the host segment without replacing this prompt.
PROMPT_SHOW_HOST="${PROMPT_SHOW_HOST:-0}"

# Workspace root: root and its first level render as ~/dev[/leaf];
# deeper children render as ./relative/to/root. Override to retarget.
_PROMPT_PATH_DEV_ROOT="${HOME}/dev"

# --- Path strategies (first match wins) --------------------------------------
# Each strategy prints a display path and returns 0 on match, else 1.
# Return via stdout only — callers capture with $(…) and test $?.

# $HOME → ~ ; $HOME/… → ~/… ; anything else prints unchanged.
_prompt_path_tilde() {
    local path="$1"

    if [[ "$path" == "$HOME" ]]; then
        printf '~'
    elif [[ "$path" == "$HOME/"* ]]; then
        printf '~/%s' "${path#"$HOME"/}"
    else
        printf '%s' "$path"
    fi
}

# ~/dev → ~/dev ; ~/dev/leaf → ~/dev/leaf ; deeper → ./relative/to/root
_prompt_path_strategy_dev() {
    local path="$1"
    local root="${_PROMPT_PATH_DEV_ROOT}"
    local relative

    if [[ "$path" == "$root" ]]; then
        _prompt_path_tilde "$root"
        return 0
    fi
    if [[ "$path" == "$root/"* ]]; then
        relative="${path#"$root"/}"
        if [[ "$relative" == */* ]]; then
            printf './%s' "$relative"
        else
            _prompt_path_tilde "$path"
        fi
        return 0
    fi
    return 1
}

# $HOME → ~ ; $HOME/… → ~/…
_prompt_path_strategy_home() {
    local path="$1"

    if [[ "$path" == "$HOME" ]]; then
        _prompt_path_tilde "$path"
        return 0
    fi
    if [[ "$path" == "$HOME/"* ]]; then
        _prompt_path_tilde "$path"
        return 0
    fi
    return 1
}

# Ordered registry: strategy fn names, first match wins.
# Append another root/alias by adding a strategy fn + one entry here.
_PROMPT_PATH_STRATEGIES=(
    '_prompt_path_strategy_dev'
    '_prompt_path_strategy_home'
)

# Resolve via strategies; unmatched paths print unchanged.
_prompt_path() {
    local path="$PWD"
    local display_path=''
    local entry

    for entry in "${_PROMPT_PATH_STRATEGIES[@]}"; do
        if display_path=$("$entry" "$path"); then
            printf '%s' "$display_path"
            return
        fi
    done
    printf '%s' "$path"
}

_prompt_git_branch() {
    local branch

    branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null) || return 0
    printf '%s' "$branch"
}

_prompt_git_status() {
    local index_status
    local worktree_status
    local staged=0
    local unstaged=0
    local untracked=0
    local segment=''

    while IFS= read -r status_line; do
        [[ -n "$status_line" ]] || continue
        index_status="${status_line:0:1}"
        worktree_status="${status_line:1:1}"

        if [[ "$index_status" == '?' && "$worktree_status" == '?' ]]; then
            ((untracked += 1))
            continue
        fi
        [[ "$index_status" == ' ' ]] || ((staged += 1))
        [[ "$worktree_status" == ' ' ]] || ((unstaged += 1))
    done < <(git status --porcelain=v1 --untracked-files=normal 2>/dev/null)

    if ((staged > 0)); then
        segment+=" +${staged}"
    fi
    if ((unstaged > 0)); then
        segment+=" ~${unstaged}"
    fi
    if ((untracked > 0)); then
        segment+=" ?${untracked}"
    fi

    printf '%s' "$segment"
}

_prompt_git_operation() {
    local git_dir

    git_dir=$(git rev-parse --git-dir 2>/dev/null) || return 0
    if [[ -f "$git_dir/MERGE_HEAD" ]]; then
        printf '⇄'
    elif [[ -d "$git_dir/rebase-merge" || -d "$git_dir/rebase-apply" ]]; then
        printf '↻'
    elif [[ -f "$git_dir/CHERRY_PICK_HEAD" ]]; then
        printf '✚'
    elif [[ -f "$git_dir/REVERT_HEAD" ]]; then
        printf '↩'
    fi
}

# ↑/↓ vs upstream; ∅ when the branch tracks nothing yet.
_prompt_git_upstream() {
    local counts
    local ahead
    local behind
    local segment=''

    counts=$(git rev-list --left-right --count 'HEAD...@{upstream}' 2>/dev/null) || {
        printf '∅'
        return 0
    }
    ahead="${counts%%	*}"
    behind="${counts##*	}"

    if ((ahead > 0)); then
        segment+="↑${ahead}"
    fi
    if ((behind > 0)); then
        [[ -n "$segment" ]] && segment+=' '
        segment+="↓${behind}"
    fi

    printf '%s' "$segment"
}

_prompt_virtualenv() {
    local environment

    [[ -n "${VIRTUAL_ENV:-}" ]] || return 0
    environment="${VIRTUAL_ENV##*/}"
    printf '[%s]' "$environment"
}

# PS0 is expanded by Bash after it reads a command and immediately
# before executing it. Unlike DEBUG, it does not fire for prompt hooks,
# functions, or each simple command inside a compound command.
#
# Bash 5.0+ exposes EPOCHREALTIME, so store seconds and microseconds
# separately without spawning an external process. Bash 4.4 gets a lower-resolution fallback.
_PROMPT_COMMAND_START=-1
_PROMPT_COMMAND_START_USEC=0
_PROMPT_COMMAND_CLOCK=none

if ((BASH_VERSINFO[0] >= 5)); then
    _PROMPT_COMMAND_CLOCK=epoch
    if [[ "${PS0-}" != *'_PROMPT_COMMAND_START=10#'* ]]; then
        # Keep seconds and microseconds separate: a combined epoch-microsecond
        # integer is unnecessary and makes the arithmetic harder to audit.
        # The zero-length substring evaluates both assignments without output.
        # shellcheck disable=SC2016
        PS0="${PS0-}"'${BASH_VERSION:0:$((_PROMPT_COMMAND_START=10#${EPOCHREALTIME%.*},_PROMPT_COMMAND_START_USEC=10#${EPOCHREALTIME#*.},0))}'
    fi
elif ((BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 4))); then
    _PROMPT_COMMAND_CLOCK=seconds
    if [[ "${PS0-}" != *'_PROMPT_COMMAND_START=SECONDS'* ]]; then
        # shellcheck disable=SC2016
        PS0="${PS0-}"'${BASH_VERSION:0:$((_PROMPT_COMMAND_START=SECONDS,0))}'
    fi
fi

# Snapshot $? first, then restore it so later PROMPT_COMMAND hooks
# (Ghostty __ghostty_hook) still see the command status.
_prompt_build() {
    local last_status=$?
    local chevron_color="${_BRIGHT_GREEN}"
    local git_branch
    local git_status
    local git_operation
    local git_upstream
    local git_segment=''
    local prompt_identity="${_GREEN}\u "
    local virtualenv
    local virtualenv_segment=''
    local prompt_path
    local command_duration=0
    local duration_segment=''
    local now
    local now_usec
    local elapsed_usec

    if ((last_status != 0)); then
        chevron_color="${_RED}"
    fi

    git_branch="$(_prompt_git_branch)"
    git_operation="$(_prompt_git_operation)"
    prompt_path="$(_prompt_path)"
    virtualenv="$(_prompt_virtualenv)"
    if [[ -n "$virtualenv" ]]; then
        virtualenv_segment=" ${_DIM}${virtualenv}${_RESET}"
    fi
    if ((_PROMPT_COMMAND_START >= 0)); then
        case "$_PROMPT_COMMAND_CLOCK" in
            epoch)
                now="${EPOCHREALTIME%.*}"
                now_usec="${EPOCHREALTIME#*.}"
                elapsed_usec=$(((10#$now - _PROMPT_COMMAND_START) * 1000000 + 10#$now_usec - _PROMPT_COMMAND_START_USEC))
                command_duration=$((elapsed_usec / 1000000))
                ;;
            seconds)
                command_duration=$((SECONDS - _PROMPT_COMMAND_START))
                ;;
        esac
        _PROMPT_COMMAND_START=-1
    fi
    if ((command_duration >= 1)); then
        duration_segment=" ${_DIM}${command_duration}s${_RESET}"
    fi
    if [[ -n "$git_branch" ]]; then
        git_status="$(_prompt_git_status)"
        git_upstream="$(_prompt_git_upstream)"
        git_segment=" ${_GOLD}${git_branch}${_RESET}"
        if [[ -n "$git_status" ]]; then
            git_segment+=" ${_RED}${git_status}${_RESET}"
        fi
        if [[ -n "$git_upstream" ]]; then
            if [[ "$git_upstream" == '∅' ]]; then
                git_segment+=" ${_RED}${git_upstream}${_RESET}"
            else
                git_segment+=" ${_DIM}${git_upstream}${_RESET}"
            fi
        fi
    fi
    if [[ -n "$git_operation" ]]; then
        git_segment+=" ${_RED}${git_operation}${_RESET}"
    fi

    if [[ "$PROMPT_SHOW_HOST" == 1 ]]; then
        prompt_identity="${_GREEN}\u${_GOLD}@\h "
    fi

    # \u and \h expand when bash draws the prompt.
    PS1="${prompt_identity}${_DIM_GREEN}${prompt_path}${_RESET}${virtualenv_segment}${git_segment}${duration_segment} ${chevron_color}❯${_RESET} "

    return "${last_status}"
}

# Prepend so we snapshot $? before other hooks. Idempotent on re-source.
if [[ ";${PROMPT_COMMAND[*]:-};" != *";_prompt_build;"* ]]; then
    if [[ -z "${PROMPT_COMMAND[*]:-}" ]]; then
        if ((BASH_VERSINFO[0] > 5 || (BASH_VERSINFO[0] == 5 && BASH_VERSINFO[1] >= 1))); then
            PROMPT_COMMAND=(_prompt_build)
        else
            PROMPT_COMMAND=_prompt_build
        fi
    elif [[ $(builtin declare -p PROMPT_COMMAND 2>/dev/null) == "declare -a "* ]]; then
        PROMPT_COMMAND=(_prompt_build "${PROMPT_COMMAND[@]}")
    else
        PROMPT_COMMAND="_prompt_build; ${PROMPT_COMMAND}"
    fi
fi

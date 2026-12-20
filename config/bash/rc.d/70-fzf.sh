# rc.d: owner=portable scope=interactive phase=fzf

# ==============================================================================
# FZF CONFIGURATION — Ghostty Green Theme
# ==============================================================================

# ------------------------------------------------------------------------------
# Terminal
# ------------------------------------------------------------------------------

if [[ $- == *i* ]]; then
    # Allow Ctrl+S to reach fzf instead of triggering terminal XOFF.
    stty -ixon 2>/dev/null
fi

# ------------------------------------------------------------------------------
# Global options
# ------------------------------------------------------------------------------


export FZF_DEFAULT_OPTS='
--no-mouse
--height=75%
--select-1
--reverse
--multi
--info=inline
--border=rounded
--padding=0,1

--color=fg:#95C099,bg:-1,fg+:#ACE3AE,bg+:#23442B,hl:#70B480,hl+:#6ACD73,border:#2E3A30,info:#70B480,prompt:#6ACD73,pointer:#5AC870,marker:#9EA660,spinner:#5AC870,header:#79B2B2

--preview="if file --mime-encoding -b -- {} | grep -qx binary; then file -- {}; else batcat --style=numbers --color=always -- {}; fi 2>/dev/null | head -300"
--preview-window=right:50%:wrap

--bind="f2:toggle-preview"
--bind="f3:change-preview-window(right,50%,border-left|right,70%,border-left|down,70%,border-top)"
--bind="f4:change-preview-window(down,90%,border-top|right,50%,border-left)"
--bind="f5:change-preview-window(hidden|right,99%,border-left)"

--bind="ctrl-right:change-preview-window(right,60%,border-left|right,70%,border-left|right,80%,border-left)"
--bind="ctrl-s:toggle-sort"
--bind="ctrl-o:execute(nvim {})"

--bind="ctrl-d:half-page-down"
--bind="ctrl-u:half-page-up"
--bind="ctrl-a:select-all+accept"
--bind="ctrl-y:execute-silent(echo {+} | xclip -selection clipboard)"
'

# ==============================================================================
# END
# ==============================================================================


# rc.d: owner=portable scope=interactive phase=readline
# Ghostty starts bash via GHOSTTY_BASH_INJECT (POSIX, then this file).
# Readline is already initialized with library defaults, so ~/.inputrc
# never applied: bind -v showed show-mode-in-prompt off and (cmd)/(ins).
if [ -f "$HOME/.inputrc" ]; then
    bind -f "$HOME/.inputrc"
fi
# Ghostty sends kich1 (\e[2~). Force it on the vi-command map after bind -f;
# a new shell otherwise keeps command-mode Insert as a no-op.
bind -m vi-command '"\e[2~": vi-insertion-mode'

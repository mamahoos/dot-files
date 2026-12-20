# shellcheck shell=sh
# ==============================================================================
# ~/.config/bash/env.sh
# ------------------------------------------------------------------------------
# owner: portable (repo)   scope: every bash + login sh   side effects: none
#
# Single owner of PATH and exported environment variables.
#
# Sourced by:
#   ~/.profile  login shells and the display-manager session
#   ~/.bashrc   before the interactive guard, so non-login terminals and
#               `ssh host cmd` resolve the same PATH
#
# Contract (checked by .github/scripts/test-install-shell-startup.sh):
#   - POSIX sh only: ~/.profile is read by dash, not bash, at session start
#   - silent: any output breaks scp/rsync/ssh command execution
#   - idempotent: sourcing twice leaves the environment unchanged
# Convention: no subprocesses ($(...), external commands) so every shell
# starts fast; no secrets (use direnv .envrc.local or ~/.bashrc.local).
# ==============================================================================

# path_prepend DIR: put DIR first in PATH when it exists and is not there yet.
# One directory per call; the last call has the highest priority.
path_prepend() {
  [ -d "$1" ] || return 0
  case ":$PATH:" in
  *":$1:"*) ;;
  *) PATH="$1:$PATH" ;;
  esac
  export PATH
}

# path_append DIR: same, but lowest priority.
path_append() {
  [ -d "$1" ] || return 0
  case ":$PATH:" in
  *":$1:"*) ;;
  *) PATH="$PATH:$1" ;;
  esac
  export PATH
}

# ------------------------------------------------------------------------------
# Tool locations (read by rc.d/60-toolchains.sh)
# ------------------------------------------------------------------------------

export PYENV_ROOT="$HOME/.pyenv"
export NVM_DIR="$HOME/.nvm"

# ------------------------------------------------------------------------------
# PATH, lowest priority first
# ------------------------------------------------------------------------------

path_append /usr/sbin
path_append "${GOPATH:-$HOME/go}/bin"

path_prepend "$HOME/.cargo/bin"
path_prepend "$PYENV_ROOT/bin"
path_prepend "$HOME/.bun/bin"
path_prepend "$HOME/.opencode/bin"
path_prepend "$HOME/.kilo/bin"
path_prepend "$HOME/bin"
path_prepend "$HOME/.local/bin"

# ------------------------------------------------------------------------------
# Environment
# ------------------------------------------------------------------------------

# Readline Esc-v and CLI tools use $VISUAL, then $EDITOR.
export EDITOR=nvim
export VISUAL=nvim

# Recipient alias in gpg.conf (`group me`) and the exported public key.
export GPG_KEY=me
export GPG_KEY_FILE="$HOME/gpg-public-key.asc"

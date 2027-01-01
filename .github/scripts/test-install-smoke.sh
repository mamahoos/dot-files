#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# CONFIG
# ==============================================================================

readonly SCRIPT_NAME="${0##*/}"
readonly REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly INSTALL_SH="$REPO_ROOT/install.sh"

FAKE_ROOT=''
LOCAL_PROBE=''

# ==============================================================================
# LOGGING
# ==============================================================================

_smoke_error() {
  printf '[%s] %s\n' "$SCRIPT_NAME" "$*" >&2
}

# ==============================================================================
# HELPERS
# ==============================================================================

_smoke_cleanup() {
  if [[ -n "$FAKE_ROOT" && -d "$FAKE_ROOT" ]]; then
    rm -rf "$FAKE_ROOT"
  fi
  if [[ -n "$LOCAL_PROBE" ]]; then
    rm -f -- "$LOCAL_PROBE"
  fi
}

_smoke_assert_link() {
  local dest="$1"
  local expected="$2"
  local actual

  if [[ ! -L "$dest" ]]; then
    _smoke_error "expected symlink: $dest"
    return 1
  fi

  actual="$(readlink "$dest")"
  if [[ "$actual" != "$expected" ]]; then
    _smoke_error "bad link $dest: got $actual, want $expected"
    return 1
  fi
}

# config/bash is linked file by file (env.sh, bashrc.local.example, every
# rc.d/*.sh), not as one directory symlink, so a generated, non-symlinked
# rc.d/05-identity.sh can sit alongside them. show=1 is the --shell-only
# profiles (friends, servers, sudo); show=0 is the full profile.
_smoke_assert_bash_tree() {
  local config_dest="$1"
  local show="$2"
  local entry identity="$config_dest/bash/rc.d/05-identity.sh"

  _smoke_assert_link "$config_dest/bash/env.sh" "$REPO_ROOT/config/bash/env.sh"
  _smoke_assert_link "$config_dest/bash/bashrc.local.example" "$REPO_ROOT/config/bash/bashrc.local.example"
  _smoke_assert_link "$config_dest/bash/phosphor-print" "$REPO_ROOT/config/bash/phosphor-print"

  shopt -s nullglob
  for entry in "$REPO_ROOT/config/bash/rc.d"/*.sh; do
    _smoke_assert_link "$config_dest/bash/rc.d/$(basename "$entry")" "$entry"
  done
  shopt -u nullglob

  if ((show)); then
    if [[ -L "$identity" || ! -f "$identity" ]]; then
      _smoke_error "expected a generated (non-symlink) file: $identity"
      return 1
    fi
    if ! grep -qF 'PROMPT_SHOW_HOST=1' "$identity"; then
      _smoke_error "$identity does not enable PROMPT_SHOW_HOST"
      return 1
    fi
  elif [[ -e "$identity" ]]; then
    _smoke_error "full profile must not have $identity"
    return 1
  fi
}

# ==============================================================================
# MAIN
# ==============================================================================

main() {
  local dest_home dest_config dest_shell dest_shell_git cursor_child config_child config_entry
  local config_name
  local cursor_entries=() config_entries=()

  if [[ ! -x "$INSTALL_SH" ]]; then
    _smoke_error "install script missing or not executable: $INSTALL_SH"
    return 1
  fi

  FAKE_ROOT="$(mktemp -d)"
  trap _smoke_cleanup EXIT

  dest_home="$FAKE_ROOT/home"
  dest_config="$dest_home/.config"
  mkdir -p "$dest_home"

  export DOTFILES_HOME="$dest_home"
  export XDG_CONFIG_HOME="$dest_config"

  # A machine-local file inside the repo (ignored via *.local) must not be linked.
  LOCAL_PROBE="$REPO_ROOT/home/.smoke-test.local"
  if [[ -e "$LOCAL_PROBE" ]]; then
    _smoke_error "refusing to overwrite $LOCAL_PROBE"
    LOCAL_PROBE=''
    return 1
  fi
  : >"$LOCAL_PROBE"

  "$INSTALL_SH"

  if [[ -e "$dest_home/.smoke-test.local" ]]; then
    _smoke_error "install linked a *.local file"
    return 1
  fi

  _smoke_assert_link "$dest_home/.bashrc" "$REPO_ROOT/home/.bashrc"
  _smoke_assert_bash_tree "$dest_config" 0
  _smoke_assert_link "$dest_home/.inputrc" "$REPO_ROOT/home/.inputrc"
  _smoke_assert_link "$dest_home/.gitconfig" "$REPO_ROOT/home/.gitconfig"
  _smoke_assert_link "$dest_home/.gitmessage" "$REPO_ROOT/home/.gitmessage"
  # Full profile only: the file home/.gitconfig's own [include] reads.
  _smoke_assert_link "$dest_home/.gitconfig.identity" "$REPO_ROOT/home/.gitconfig.identity"
  _smoke_assert_link "$dest_home/gpg-public-key.asc" "$REPO_ROOT/home/gpg-public-key.asc"
  if [[ -L "$dest_home/.gnupg" ]]; then
    _smoke_error "linked entire .gnupg directory"
    return 1
  fi
  _smoke_assert_link "$dest_home/.gnupg/gpg.conf" "$REPO_ROOT/home/.gnupg/gpg.conf"
  _smoke_assert_link "$dest_config/gtk" "$REPO_ROOT/config/gtk"
  _smoke_assert_link "$dest_config/gtk-3.0/gtk.css" "$REPO_ROOT/config/gtk/overlay/gtk-3.0.css"
  _smoke_assert_link "$dest_config/gtk-4.0/gtk.css" "$REPO_ROOT/config/gtk/overlay/gtk-4.0.css"

  # Links an older layout left behind are pruned; foreign dangling links stay.
  ln -s "$REPO_ROOT/home/.bash_aliases" "$dest_home/.bash_aliases"
  ln -s "$REPO_ROOT/config/bash/rc.d/00-does-not-exist.sh" "$dest_config/bash/rc.d/99-retired.sh"
  ln -s "$dest_home/not-ours" "$dest_home/.foreign-dangling"
  "$INSTALL_SH" >/dev/null
  if [[ -L "$dest_home/.bash_aliases" ]]; then
    _smoke_error "stale link into the repo was not pruned"
    return 1
  fi
  if [[ -L "$dest_config/bash/rc.d/99-retired.sh" ]]; then
    _smoke_error "stale rc.d link into the repo was not pruned"
    return 1
  fi
  if [[ ! -L "$dest_home/.foreign-dangling" ]]; then
    _smoke_error "pruned a dangling link that does not point into the repo"
    return 1
  fi

  dest_shell="$FAKE_ROOT/shell-home"
  mkdir -p "$dest_shell"
  DOTFILES_HOME="$dest_shell" XDG_CONFIG_HOME="$dest_shell/.config" "$INSTALL_SH" --shell-only >/dev/null
  _smoke_assert_link "$dest_shell/.inputrc" "$REPO_ROOT/home/.inputrc"
  _smoke_assert_link "$dest_shell/.bashrc" "$REPO_ROOT/home/.bashrc"
  _smoke_assert_bash_tree "$dest_shell/.config" 1
  if [[ -e "$dest_shell/.gitconfig" ]]; then
    _smoke_error "--shell-only linked .gitconfig"
    return 1
  fi
  if [[ -e "$dest_shell/.gitmessage" ]]; then
    _smoke_error "--shell-only linked .gitmessage"
    return 1
  fi
  if [[ -e "$dest_shell/.gitconfig.identity" ]]; then
    _smoke_error "--shell-only linked .gitconfig.identity"
    return 1
  fi
  if [[ -e "$dest_shell/.cursor" ]]; then
    _smoke_error "--shell-only linked .cursor"
    return 1
  fi
  if [[ -e "$dest_shell/gpg-public-key.asc" ]]; then
    _smoke_error "--shell-only linked gpg-public-key.asc"
    return 1
  fi
  if [[ -e "$dest_shell/.gnupg" ]]; then
    _smoke_error "--shell-only linked .gnupg"
    return 1
  fi

  dest_shell_git="$FAKE_ROOT/shell-git-home"
  mkdir -p "$dest_shell_git"
  DOTFILES_HOME="$dest_shell_git" XDG_CONFIG_HOME="$dest_shell_git/.config" \
    "$INSTALL_SH" --shell-only --with-git >/dev/null
  _smoke_assert_link "$dest_shell_git/.gitconfig" "$REPO_ROOT/home/.gitconfig"
  _smoke_assert_link "$dest_shell_git/.gitmessage" "$REPO_ROOT/home/.gitmessage"
  _smoke_assert_link "$dest_shell_git/.bashrc" "$REPO_ROOT/home/.bashrc"
  _smoke_assert_bash_tree "$dest_shell_git/.config" 1
  if [[ -e "$dest_shell_git/.gitconfig.identity" ]]; then
    _smoke_error "--shell-only --with-git linked .gitconfig.identity"
    return 1
  fi
  if [[ -e "$dest_shell_git/.gnupg" ]]; then
    _smoke_error "--shell-only --with-git linked .gnupg"
    return 1
  fi

  shopt -s nullglob
  cursor_entries=("$REPO_ROOT/home/.cursor"/*)
  config_entries=("$REPO_ROOT/config"/*)
  shopt -u nullglob

  if ((${#cursor_entries[@]} == 0)); then
    _smoke_error "no children under home/.cursor"
    return 1
  fi
  cursor_child="${cursor_entries[0]}"
  _smoke_assert_link "$dest_home/.cursor/$(basename "$cursor_child")" "$cursor_child"

  if ((${#config_entries[@]} == 0)); then
    _smoke_error "no children under config/"
    return 1
  fi
  # bash is linked file by file (see _smoke_assert_bash_tree), not as one
  # directory symlink, so pick a different representative child here.
  for config_entry in "${config_entries[@]}"; do
    if [[ "$(basename "$config_entry")" != "bash" ]]; then
      config_child="$config_entry"
      break
    fi
  done
  if [[ -z "${config_child:-}" ]]; then
    _smoke_error "config/ has no directory-symlinked child besides bash"
    return 1
  fi
  _smoke_assert_link "$dest_config/$(basename "$config_child")" "$config_child"

  for config_entry in "${config_entries[@]}"; do
    config_name="$(basename "$config_entry")"
    # config/bash is asserted separately above (_smoke_assert_bash_tree).
    if [[ "$config_name" == "bash" || "$config_name" == "ghostty" || "$config_name" == "vscode" || "$config_name" == "gtk" ]]; then
      continue
    fi
    _smoke_assert_link "$dest_shell/.config/$config_name" "$config_entry"
  done
  if [[ -e "$dest_shell/.config/ghostty" ]]; then
    _smoke_error "--shell-only linked Ghostty config"
    return 1
  fi
  if [[ -e "$dest_shell/.config/gtk" || -e "$dest_shell/.config/gtk-3.0/gtk.css" ]]; then
    _smoke_error "--shell-only linked GTK overlays"
    return 1
  fi
  if [[ -e "$dest_shell/.config/vscode" || -e "$dest_shell/.config/Code" ]]; then
    _smoke_error "--shell-only linked VS Code config"
    return 1
  fi

  _smoke_assert_link \
    "$dest_config/Code/User/settings.json" \
    "$REPO_ROOT/config/vscode/settings.json"
  _smoke_assert_link \
    "$dest_config/Code/User/keybindings.json" \
    "$REPO_ROOT/config/vscode/keybindings.json"
  if [[ -e "$dest_config/vscode" ]]; then
    _smoke_error "linked config/vscode as ~/.config/vscode"
    return 1
  fi

  _smoke_assert_link \
    "$dest_home/.local/share/icons/hicolor/1024x1024/apps/com.mitchellh.ghostty.png" \
    "$REPO_ROOT/config/ghostty/icons/com.mitchellh.ghostty.png"
  _smoke_assert_link \
    "$dest_home/.local/share/icons/hicolor/48x48/apps/com.mitchellh.ghostty.png" \
    "$REPO_ROOT/config/ghostty/icons/com.mitchellh.ghostty.png"
  if [[ -e "$dest_shell/.local/share/icons/hicolor/1024x1024/apps/com.mitchellh.ghostty.png" ]]; then
    _smoke_error "--shell-only linked Ghostty icon"
    return 1
  fi

  printf 'install smoke ok\n'
}

main "$@"

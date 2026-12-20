#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# CONFIG
# ==============================================================================

readonly SCRIPT_NAME="${0##*/}"
readonly REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly HOME_SRC="$REPO_ROOT/home"
readonly CONFIG_SRC="$REPO_ROOT/config"
readonly TARGET_HOME="${DOTFILES_HOME:-$HOME}"
readonly TARGET_CONFIG="${XDG_CONFIG_HOME:-$TARGET_HOME/.config}"
readonly TARGET_DATA="${XDG_DATA_HOME:-$TARGET_HOME/.local/share}"
readonly STAMP="$(date +%Y%m%d-%H%M%S)"
readonly BACKUP_DIR="$TARGET_HOME/.dotfiles-backup/$STAMP"
# Shell behaviour itself lives in config/bash (env.sh + rc.d/), which the
# config tree links in every mode.
readonly SHELL_ONLY_FILES=(
  .bashrc
  .inputrc
  .nanorc
)
# Identity / signing — full install or --shell-only --with-git only.
readonly GIT_IDENTITY_FILES=(
  .gitconfig
  .gitmessage
)

SHELL_ONLY=0
WITH_GIT=0

# ==============================================================================
# LOGGING
# ==============================================================================

_link_error() {
  printf '[%s] %s\n' "$SCRIPT_NAME" "$*" >&2
}

# ==============================================================================
# SYMLINK HELPERS
# ==============================================================================

_link_backup_path() {
  local dest="$1"
  local relative="${dest#"$TARGET_HOME"/}"
  printf '%s/%s\n' "$BACKUP_DIR" "$relative"
}

_link_one() {
  local src="$1"
  local dest="$2"
  local current backup_path

  if [[ -e "$dest" || -L "$dest" ]]; then
    if [[ -L "$dest" ]]; then
      current="$(readlink "$dest")"
      if [[ "$current" == "$src" ]]; then
        return 0
      fi
    fi

    backup_path="$(_link_backup_path "$dest")"
    mkdir -p "$(dirname "$backup_path")"
    mv "$dest" "$backup_path"
  fi

  mkdir -p "$(dirname "$dest")"
  ln -s "$src" "$dest"
}

_link_children() {
  local src_dir="$1"
  local dest_dir="$2"
  local entry

  shopt -s nullglob dotglob
  for entry in "$src_dir"/*; do
    _link_one "$entry" "$dest_dir/$(basename "$entry")"
  done
  shopt -u nullglob dotglob
}

_link_home_tree() {
  local entry name

  if [[ ! -d "$HOME_SRC" ]]; then
    _link_error "home source not found: $HOME_SRC"
    return 1
  fi

  shopt -s nullglob dotglob
  for entry in "$HOME_SRC"/*; do
    name="$(basename "$entry")"

    if [[ "$name" == ".cursor" || "$name" == ".ssh" || "$name" == ".gnupg" ]]; then
      continue
    fi

    # Machine-local files (ignored via *.local) are never installed.
    if [[ "$name" == *.local ]]; then
      continue
    fi

    _link_one "$entry" "$TARGET_HOME/$name"
  done
  shopt -u nullglob dotglob

  if [[ -d "$HOME_SRC/.cursor" ]]; then
    mkdir -p "$TARGET_HOME/.cursor"
    _link_children "$HOME_SRC/.cursor" "$TARGET_HOME/.cursor"
  fi

  if [[ -d "$HOME_SRC/.gnupg" ]]; then
    mkdir -p "$TARGET_HOME/.gnupg"
    chmod 700 "$TARGET_HOME/.gnupg"
    if [[ -e "$HOME_SRC/.gnupg/gpg.conf" ]]; then
      _link_one "$HOME_SRC/.gnupg/gpg.conf" "$TARGET_HOME/.gnupg/gpg.conf"
    fi
  fi

}

_link_config_tree() {
  local entry name

  if [[ ! -d "$CONFIG_SRC" ]]; then
    return 0
  fi

  mkdir -p "$TARGET_CONFIG"
  shopt -s nullglob dotglob
  for entry in "$CONFIG_SRC"/*; do
    name="$(basename "$entry")"
    # VS Code settings go to ~/.config/Code/User via _link_vscode.
    if [[ "$name" == "vscode" ]]; then
      continue
    fi

    _link_one "$entry" "$TARGET_CONFIG/$name"
  done
  shopt -u nullglob dotglob
}

_link_config_tree_shell_only() {
  local entry name

  if [[ ! -d "$CONFIG_SRC" ]]; then
    return 0
  fi

  mkdir -p "$TARGET_CONFIG"
  shopt -s nullglob dotglob
  for entry in "$CONFIG_SRC"/*; do
    name="$(basename "$entry")"
    if [[ "$name" == "ghostty" || "$name" == "vscode" ]]; then
      continue
    fi
    _link_one "$entry" "$TARGET_CONFIG/$name"
  done
  shopt -u nullglob dotglob
}

# GNOME/GTK look up Icon=com.mitchellh.ghostty in hicolor, not ~/.config/ghostty.
# Do not symlink all of ~/.local — only this app icon.
_link_ghostty_icon() {
  local src dest name sz
  src="$CONFIG_SRC/ghostty/icons/com.mitchellh.ghostty.png"
  if [[ ! -f "$src" ]]; then
    return 0
  fi

  name="com.mitchellh.ghostty.png"
  for sz in 48 256 512 1024; do
    dest="$TARGET_DATA/icons/hicolor/${sz}x${sz}/apps/$name"
    _link_one "$src" "$dest"
  done
}

# VS Code reads ~/.config/Code/User/{settings,keybindings}.json (honors
# XDG_CONFIG_HOME), not ~/.config/vscode — link the files, never the dir.
_link_vscode() {
  local name src dest

  for name in settings.json keybindings.json; do
    src="$CONFIG_SRC/vscode/$name"
    dest="$TARGET_CONFIG/Code/User/$name"

    if [[ ! -f "$src" ]]; then
      _link_error "source missing: $src"
      return 1
    fi

    _link_one "$src" "$dest"
  done
}

_link_shell_only() {
  local name

  for name in "${SHELL_ONLY_FILES[@]}"; do
    if [[ ! -e "$HOME_SRC/$name" ]]; then
      _link_error "source missing: $HOME_SRC/$name"
      return 1
    fi
    _link_one "$HOME_SRC/$name" "$TARGET_HOME/$name"
  done
}

_link_git_identity() {
  local name

  for name in "${GIT_IDENTITY_FILES[@]}"; do
    if [[ ! -e "$HOME_SRC/$name" ]]; then
      _link_error "source missing: $HOME_SRC/$name"
      return 1
    fi
    _link_one "$HOME_SRC/$name" "$TARGET_HOME/$name"
  done
}

# Remove links an older layout left behind: symlinks that point into this
# repository but whose target no longer exists. Links to anywhere else, and
# links that still resolve, are never touched.
_prune_stale_links() {
  local dir link target

  for dir in "$TARGET_HOME" "$TARGET_CONFIG" "$TARGET_HOME/.cursor"; do
    [[ -d "$dir" ]] || continue
    while IFS= read -r -d '' link; do
      target="$(readlink "$link")"
      case "$target" in
      "$REPO_ROOT"/*)
        if [[ ! -e "$link" ]]; then
          rm -- "$link"
          printf 'pruned: %s\n' "$link"
        fi
        ;;
      esac
    done < <(find "$dir" -maxdepth 1 -type l -print0)
  done
}

_parse_args() {
  while (($#)); do
    case "$1" in
    --shell-only)
      SHELL_ONLY=1
      shift
      ;;
    --with-git)
      WITH_GIT=1
      shift
      ;;
    *)
      _link_error "unknown option: $1 (try --shell-only and/or --with-git)"
      return 1
      ;;
    esac
  done

  if ((WITH_GIT)) && ! ((SHELL_ONLY)); then
    _link_error "--with-git requires --shell-only (full install already links git identity)"
    return 1
  fi
}

# ==============================================================================
# MAIN
# ==============================================================================

main() {
  _parse_args "$@" || return 1

  mkdir -p "$BACKUP_DIR"

  if ((SHELL_ONLY)); then
    _link_shell_only
    _link_config_tree_shell_only
    if ((WITH_GIT)); then
      _link_git_identity
      printf 'linked shell + git identity from %s\n' "$REPO_ROOT"
    else
      printf 'linked shell dotfiles from %s (no git identity)\n' "$REPO_ROOT"
    fi
    _prune_stale_links
  else
    mkdir -p "$TARGET_CONFIG"
    _link_home_tree
    _link_config_tree
    _link_ghostty_icon
    _link_vscode
    _prune_stale_links
    printf 'linked dotfiles from %s\n' "$REPO_ROOT"
  fi

  printf 'backup: %s\n' "$BACKUP_DIR"
}

main "$@"

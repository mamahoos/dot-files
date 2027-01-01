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
# Portable git config — safe for anyone, no identity or signing inside.
# home/.gitconfig.identity (name/email/signing key) is never in this list:
# it is linked only by the full profile's generic home-tree walk below, and
# home/.gitconfig's own [include] skips it where it is absent, so
# --shell-only (with or without --with-git) never gets an identity it
# cannot use.
readonly GIT_SHARED_FILES=(
  .gitconfig
  .gitmessage
)

SHELL_ONLY=0
WITH_GIT=0
WITH_GIT_IDENTITY=0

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
    # config/bash is linked file by file: see _link_bash_tree.
    # VS Code settings go to ~/.config/Code/User via _link_vscode.
    # config/gtk is the overlay repo dir (~/.config/gtk). gtk-3.0/gtk.css
    # is linked separately by _link_gtk_overlays so bookmarks stay local.
    if [[ "$name" == "bash" || "$name" == "vscode" ]]; then
      continue
    fi

    _link_one "$entry" "$TARGET_CONFIG/$name"
  done
  shopt -u nullglob dotglob
  _link_bash_tree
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
    # config/bash is linked file by file: see _link_bash_tree.
    if [[ "$name" == "bash" || "$name" == "ghostty" || "$name" == "vscode" || "$name" == "gtk" ]]; then
      continue
    fi
    _link_one "$entry" "$TARGET_CONFIG/$name"
  done
  shopt -u nullglob dotglob
  _link_bash_tree
}

# Overlay only: do not replace ~/.config/gtk-3.0 (bookmarks, KDE ColorReload).
_link_gtk_overlays() {
  local gtk3_css="$CONFIG_SRC/gtk/overlay/gtk-3.0.css"
  local gtk4_css="$CONFIG_SRC/gtk/overlay/gtk-4.0.css"

  if [[ -f "$gtk3_css" ]]; then
    _link_one "$gtk3_css" "$TARGET_CONFIG/gtk-3.0/gtk.css"
  fi
  if [[ -f "$gtk4_css" ]]; then
    _link_one "$gtk4_css" "$TARGET_CONFIG/gtk-4.0/gtk.css"
  fi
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

_link_git_shared() {
  local name

  for name in "${GIT_SHARED_FILES[@]}"; do
    if [[ ! -e "$HOME_SRC/$name" ]]; then
      _link_error "source missing: $HOME_SRC/$name"
      return 1
    fi
    _link_one "$HOME_SRC/$name" "$TARGET_HOME/$name"
  done
}

# Personal Git identity is opt-in for shell-only installs. It contains the
# account name/email and GPG signing key, so it must never be linked implicitly
# onto shared servers or another person's account.
_link_git_identity() {
  local src="$HOME_SRC/.gitconfig.identity"
  local dest="$TARGET_HOME/.gitconfig.identity"

  if [[ ! -f "$src" ]]; then
    _link_error "identity source missing: $src"
    return 1
  fi

  _link_one "$src" "$dest"
}

# config/bash is linked file by file, not as one directory symlink, so
# install.sh can also drop a generated (non-symlink) identity module next
# to the tracked rc.d modules. Called by both config-tree linkers.
_link_bash_tree() {
  local dest="$TARGET_CONFIG/bash"
  local entry

  mkdir -p "$dest/rc.d"
  _link_one "$CONFIG_SRC/bash/env.sh" "$dest/env.sh"
  _link_one "$CONFIG_SRC/bash/bashrc.local.example" "$dest/bashrc.local.example"
  _link_one "$CONFIG_SRC/bash/phosphor-print" "$dest/phosphor-print"

  shopt -s nullglob
  for entry in "$CONFIG_SRC/bash/rc.d"/*.sh; do
    _link_one "$entry" "$dest/rc.d/$(basename "$entry")"
  done
  shopt -u nullglob
}

# Generated, not a symlink: config/bash/rc.d/*.sh are this repo's own
# modules, but who is logged in is a fact about the account, not the repo.
# show=1 makes 40-prompt.sh render user@host; show=0 (full profile) leaves
# today's bare \u. Re-running install.sh is how this file is changed;
# hand edits are lost on the next install.
_write_prompt_identity() {
  local show="$1"
  local dest="$TARGET_CONFIG/bash/rc.d/05-identity.sh"

  if ((show)); then
    mkdir -p "$(dirname "$dest")"
    cat >"$dest" <<EOF
# rc.d: owner=role scope=interactive phase=identity
# Generated by install.sh for this profile. Re-run install.sh to change it;
# a hand edit is overwritten on the next install, not merged.
export PROMPT_SHOW_HOST=1
EOF
  else
    rm -f "$dest"
  fi
}

# Remove links an older layout left behind: symlinks that point into this
# repository but whose target no longer exists. Links to anywhere else, and
# links that still resolve, are never touched.
_prune_stale_links() {
  local dir link target

  for dir in "$TARGET_HOME" "$TARGET_CONFIG" "$TARGET_HOME/.cursor" \
    "$TARGET_CONFIG/bash" "$TARGET_CONFIG/bash/rc.d"; do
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
    --with-git-identity)
      WITH_GIT_IDENTITY=1
      shift
      ;;
    *)
      _link_error "unknown option: $1 (try --shell-only, --with-git, and/or --with-git-identity)"
      return 1
      ;;
    esac
  done

  if ((WITH_GIT)) && ! ((SHELL_ONLY)); then
    _link_error "--with-git requires --shell-only (full install already links git identity)"
    return 1
  fi

  if ((WITH_GIT_IDENTITY)) && ! ((WITH_GIT)); then
    _link_error "--with-git-identity requires --shell-only --with-git"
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
    _write_prompt_identity 1
    if ((WITH_GIT)); then
      _link_git_shared
      if ((WITH_GIT_IDENTITY)); then
        _link_git_identity
        printf 'linked standard profile (shell + git aliases + personal identity) from %s\n' "$REPO_ROOT"
      else
        printf 'linked standard profile (shell + git aliases, no identity) from %s\n' "$REPO_ROOT"
      fi
    else
      printf 'linked minimal profile (shell only) from %s\n' "$REPO_ROOT"
    fi
    _prune_stale_links
  else
    mkdir -p "$TARGET_CONFIG"
    _link_home_tree
    _link_config_tree
    _link_gtk_overlays
    _link_ghostty_icon
    _link_vscode
    _write_prompt_identity 0
    _prune_stale_links
    printf 'linked full profile from %s\n' "$REPO_ROOT"
  fi

  printf 'backup: %s\n' "$BACKUP_DIR"
}

main "$@"

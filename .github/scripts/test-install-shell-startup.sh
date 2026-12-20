#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# CONFIG
# ==============================================================================
# Enforces the shell startup contract documented in README.md ("Shell startup"):
#   - env.sh is POSIX sh, silent and idempotent
#   - rc.d modules are named NN-name.sh, have unique prefixes and an owner line
#   - ~/.bashrc loads env.sh first, rc.d in order, ~/.bashrc.local last
#   - re-sourcing ~/.bashrc works under failglob and with an empty rc.d

readonly SCRIPT_NAME="${0##*/}"
readonly REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly INSTALL_SH="$REPO_ROOT/install.sh"
readonly BASH_SRC="$REPO_ROOT/config/bash"
readonly SAFE_PATH='/usr/local/bin:/usr/bin:/bin'
readonly HEADER_RE='^# rc\.d: owner=(portable|terminal|role) scope=interactive phase=[a-z-]+$'

FAKE_ROOT=''

# ==============================================================================
# LOGGING
# ==============================================================================

_startup_error() {
  printf '[%s] %s\n' "$SCRIPT_NAME" "$*" >&2
}

# ==============================================================================
# HELPERS
# ==============================================================================

_startup_cleanup() {
  if [[ -n "$FAKE_ROOT" && -d "$FAKE_ROOT" ]]; then
    rm -rf "$FAKE_ROOT"
  fi
}

# Run bash with an empty environment so the developer's own shell never leaks in.
# DOTFILES_TRACE is the one variable passed through, for the load-order test.
_startup_bash() {
  local home="$1"
  local extra=()
  shift
  if [[ -n "${DOTFILES_TRACE:-}" ]]; then
    extra+=(DOTFILES_TRACE="$DOTFILES_TRACE")
  fi
  env -i HOME="$home" XDG_CONFIG_HOME="$home/.config" PATH="$SAFE_PATH" TERM=dumb \
    "${extra[@]}" bash "$@" </dev/null
}

# Interactive bash without a tty always prints these two lines; nothing else is expected.
_startup_filter_tty_noise() {
  grep -vE '^bash: (cannot set terminal process group|no job control in this shell)' || true
}

# ==============================================================================
# TESTS
# ==============================================================================

_startup_test_module_contract() {
  local file name prefix
  local -A seen=()

  for file in "$BASH_SRC"/rc.d/*.sh; do
    name="${file##*/}"
    if [[ ! "$name" =~ ^([0-9]{2})-[a-z0-9-]+\.sh$ ]]; then
      _startup_error "rc.d module name must be NN-name.sh: $name"
      return 1
    fi
    prefix="${BASH_REMATCH[1]}"
    if [[ -n "${seen[$prefix]:-}" ]]; then
      _startup_error "rc.d prefix $prefix used twice: ${seen[$prefix]} and $name"
      return 1
    fi
    seen[$prefix]="$name"
    if ! grep -qE "$HEADER_RE" < <(head -n 3 "$file"); then
      _startup_error "missing '# rc.d: owner=... scope=interactive phase=...' header: $name"
      return 1
    fi
    bash -n "$file" || return 1
  done
  bash -n "$REPO_ROOT/home/.bashrc"
}

_startup_test_env_sh() {
  local home first second out

  home="$FAKE_ROOT/env-home"
  mkdir -p "$home"/{.local/bin,bin,.cargo/bin}

  if command -v dash >/dev/null 2>&1; then
    dash -n "$BASH_SRC/env.sh" || return 1
    out="$(env -i HOME="$home" PATH="$SAFE_PATH" dash -c ". '$BASH_SRC/env.sh'" 2>&1)"
    if [[ -n "$out" ]]; then
      _startup_error "env.sh printed output under dash: $out"
      return 1
    fi
    first="$(env -i HOME="$home" PATH="$SAFE_PATH" dash -c ". '$BASH_SRC/env.sh'; printf %s \"\$PATH\"")"
    second="$(env -i HOME="$home" PATH="$SAFE_PATH" dash -c ". '$BASH_SRC/env.sh'; . '$BASH_SRC/env.sh'; printf %s \"\$PATH\"")"
  else
    _startup_error "dash not found: POSIX check skipped"
    first="$(env -i HOME="$home" PATH="$SAFE_PATH" sh -c ". '$BASH_SRC/env.sh'; printf %s \"\$PATH\"")"
    second="$(env -i HOME="$home" PATH="$SAFE_PATH" sh -c ". '$BASH_SRC/env.sh'; . '$BASH_SRC/env.sh'; printf %s \"\$PATH\"")"
  fi

  if [[ "$first" != "$second" ]]; then
    _startup_error "env.sh is not idempotent: '$first' vs '$second'"
    return 1
  fi
  if [[ "$first" != "$home/.local/bin:$home/bin:$home/.cargo/bin:"* ]]; then
    _startup_error "unexpected PATH order from env.sh: $first"
    return 1
  fi
  if [[ "$(tr ':' '\n' <<<"$first" | sort | uniq -d)" != "" ]]; then
    _startup_error "env.sh left duplicate PATH entries: $first"
    return 1
  fi
}

_startup_test_loader() {
  local home out expected modules=() file

  home="$FAKE_ROOT/loader-home"
  mkdir -p "$home"/{.local/bin,.config}
  DOTFILES_HOME="$home" XDG_CONFIG_HOME="$home/.config" "$INSTALL_SH" >/dev/null
  : >"$home/.bashrc.local"

  # Non-interactive: PATH is set, nothing is printed.
  out="$(_startup_bash "$home" -c 'source "$HOME/.bashrc"; printf "%s" "$PATH"' 2>&1)"
  if [[ "$out" != "$home/.local/bin:"* ]]; then
    _startup_error "non-interactive bash did not get env.sh PATH, or printed output: $out"
    return 1
  fi

  # Interactive: modules load in lexical order, ~/.bashrc.local last.
  for file in "$BASH_SRC"/rc.d/*.sh; do
    modules+=("rc.d: ${file##*/}")
  done
  modules+=('rc.d: .bashrc.local')
  expected="$(printf '%s\n' "${modules[@]}")"
  out="$(DOTFILES_TRACE=1 _startup_bash "$home" -i -c 'exit 0' 2>&1 >/dev/null | grep '^rc\.d: ' || true)"
  if [[ "$out" != "$expected" ]]; then
    _startup_error "rc.d load order differs"
    diff <(printf '%s\n' "$expected") <(printf '%s\n' "$out") >&2 || true
    return 1
  fi

  # Modules did their job.
  out="$(_startup_bash "$home" -i -c '
    type -t gen-completion
    alias ....
    declare -p PROMPT_COMMAND
  ' 2>&1 | _startup_filter_tty_noise)"
  for expected in 'function' "alias ....='cd ../../..'" '_prompt_build'; do
    if [[ "$out" != *"$expected"* ]]; then
      _startup_error "interactive shell is missing: $expected"
      return 1
    fi
  done

  # Re-sourcing (rebash) under failglob/dotglob is stable and keeps PATH idempotent.
  out="$(_startup_bash "$home" -i -c '
    before=$PATH
    source "$HOME/.bashrc"
    source "$HOME/.bashrc"
    [[ $before == "$PATH" ]] && echo SAME || echo "DIFF: $PATH"
  ' 2>&1 | _startup_filter_tty_noise)"
  if [[ "$out" != 'SAME' ]]; then
    _startup_error "re-sourcing ~/.bashrc changed the shell: $out"
    return 1
  fi
}

_startup_test_empty_rcd() {
  local home out

  home="$FAKE_ROOT/empty-rcd-home"
  mkdir -p "$home/.config/bash/rc.d"
  cp "$BASH_SRC/env.sh" "$home/.config/bash/env.sh"
  cp "$REPO_ROOT/home/.bashrc" "$home/.bashrc"

  out="$(_startup_bash "$home" -i -c '
    shopt -s failglob dotglob
    source "$HOME/.bashrc" && echo OK
  ' 2>&1 | _startup_filter_tty_noise)"
  if [[ "$out" != 'OK' ]]; then
    _startup_error "loader failed with an empty rc.d under failglob: $out"
    return 1
  fi
}

# ==============================================================================
# MAIN
# ==============================================================================

main() {
  if [[ ! -x "$INSTALL_SH" ]]; then
    _startup_error "install script missing or not executable: $INSTALL_SH"
    return 1
  fi

  FAKE_ROOT="$(mktemp -d)"
  trap _startup_cleanup EXIT

  _startup_test_module_contract
  _startup_test_env_sh
  _startup_test_loader
  _startup_test_empty_rcd

  printf 'shell startup ok\n'
}

main "$@"

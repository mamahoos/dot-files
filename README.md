# dot-files

**My dotfiles & environment setup**

Versioned Linux configs I use day to day.

## What's in here

| Path | Contents |
| --- | --- |
| `home/` | Bash loader, Vim, git, Cursor (rules, agents, skills) |
| `config/` | bash (env + modules), bat, btop, htop, tmux, ghostty, glow, bash-completion, vscode |
| `install.sh` | Symlink `home/` and `config/` into place |

## Structure

```text
.
├── home/
│   ├── .bashrc, .profile, .inputrc
│   ├── .vimrc, .gitconfig, .gitmessage
│   └── .cursor/
│       ├── agents/
│       ├── rules/
│       └── skills/
├── config/
│   ├── bash/
│   │   ├── env.sh            # PATH + exported env (POSIX sh)
│   │   ├── rc.d/             # interactive modules, NN-name.sh, loaded in order
│   │   └── bashrc.local.example
│   ├── bash-completion/
│   │   └── completions/
│   ├── bat/
│   ├── btop/
│   ├── glow/
│   │   ├── glow.yml
│   │   └── styles/ghostty-green.json
│   ├── htop/
│   ├── tmux/
│   ├── vscode/
│   │   ├── settings.json     # → ~/.config/Code/User/settings.json
│   │   └── keybindings.json  # → ~/.config/Code/User/keybindings.json
│   └── ghostty/
├── install.sh
├── Makefile          # local stand-ins for CI (`make help`)
└── .github/          # CI & repo scripts (not installed)
```

## Setup

> [!WARNING]
> This symlinks configs into your home directory. Anything replaced is moved to `~/.dotfiles-backup/`. Use at your own risk.

```bash
make install
```

| Command | What it links |
| --- | --- |
| `make install` | Full tree (including your git identity + gpg.conf) |
| `make install-shell-only` | Shell + most `config/` — **no** `.gitconfig` / `.gitmessage` (safe for shared hosts / friends) |
| `make install-shell-with-git` | Shell-only **plus** your git identity (machine that should commit as you) |

`.cursor` children link individually into `~/.cursor/` so Cursor-managed paths are not replaced wholesale. `config/vscode/` is never linked as a directory — only `settings.json` and `keybindings.json` → `~/.config/Code/User/`, because those are the paths VS Code actually reads.

## Shell startup

The shell is split by **who owns a line and when it runs**, not by topic. `~/.bashrc` is a loader and nothing else:

| Step | What | Runs for | Owner |
| --- | --- | --- | --- |
| 1 | `config/bash/env.sh` (from `~/.profile` and from `~/.bashrc`) | login shells, the desktop session, every bash including `ssh host cmd` | repo |
| 2 | interactive guard in `~/.bashrc` | stops non-interactive shells here | repo |
| 3 | `config/bash/rc.d/*.sh`, in lexical order | interactive shells | repo |
| 4 | `~/.bashrc.local` | interactive shells, always last | this machine, not versioned |

| Module | Owner | Why it sits here |
| --- | --- | --- |
| `00-bicon` | terminal | BiCon `exec`s a child shell that re-reads `~/.bashrc`, so it must run before anything else |
| `05-role` | role | `server` branch only; exports facts (`PROMPT_SHOW_HOST`, `TERM`) that `10` and `40` read as they load |
| `10-shell` | portable | history, `shopt`, vi mode, colors |
| `20-aliases`, `30-functions` | portable | |
| `40-prompt` | portable | owns `PROMPT_COMMAND`; later hooks are ordered around it |
| `50-completion` | portable | bash-completion with the repo-managed user directory |
| `60-toolchains` | portable | pyenv, nvm, direnv, Kiro hooks: the only slow module, because it forks |
| `70-fzf` | portable | options and theme |
| `80-terminal-ghostty` | terminal | Ghostty shell integration wraps `PROMPT_COMMAND`, so it follows the prompt |
| `85-readline` | portable | re-applies `~/.inputrc`, which Ghostty's injected start-up ignores; must follow `80` |

Rules, and what enforces them (`make startup`):

- A module is `NN-name.sh` with a unique two-digit prefix; the prefix is the load order. Gaps leave room to insert one.
- Its first lines carry `# rc.d: owner=<portable|terminal|role> scope=interactive phase=<name>`.
- `env.sh` is POSIX sh (the display manager reads `~/.profile` with dash), prints nothing, and can be sourced twice with no effect. Use `path_prepend DIR` / `path_append DIR`; both skip missing and already-present directories.
- One writer per file. Installers that offer to append to `~/.bashrc` should be pointed at `~/.bashrc.local` instead.

Where does a new line go?

1. Does `ssh host cmd`, cron or a desktop app need it (PATH, `EDITOR`)? `env.sh`.
2. Is it true only on this machine, or a secret? `~/.bashrc.local`. For secrets prefer direnv (`.envrc.local`, see [direnv](#direnv)): an exported token reaches every child process. Start from `config/bash/bashrc.local.example`; `install.sh` never links `*.local` files.
3. Does it belong to one terminal or to the server role? `80-terminal-ghostty` or `05-role`.
4. Otherwise it goes in the module whose phase matches. Add a module only for a new phase.

Debugging: `DOTFILES_TRACE=1 bash -i` prints each module as it loads, and `bash --norc` gives a clean shell. `install.sh` removes links an older layout left behind (`pruned: <path>`).

Known sharp edges, documented in `10-shell.sh` and not changed here: `failglob` makes the `nullglob` line inert, `dotglob` makes `rm -rf *` remove `.git`, and vi mode and history size are set in both `10-shell.sh` and `~/.inputrc` (Ghostty's injected start-up needs both).

### direnv

The same ownership rule applies to direnv: one file per kind of content.

| File | Owner | Holds |
| --- | --- | --- |
| `config/direnv/direnv.toml` | user (repo) | behaviour of direnv itself; `log_filter = "^$"` hides status, loading and diff lines while errors still show |
| `config/direnv/direnvrc` | user (repo) | helpers every project shares: `check_tools`, `check_git_hook`. Sourced **without** `direnv allow`, so it is trusted code; review it like `~/.bashrc` |
| `.envrc` | project (repo) | project facts only: the tools the Makefile needs, the pre-commit hook check |
| `.envrc.local` | this machine | local overrides and secrets for this project; ignored via `*.local` |

Rules: an `.envrc` runs on every `cd`, so it is fast, warns instead of acting, and never installs or writes anything. Personal preferences (colours, log noise) belong to the user config, not to a project. Setting `DIRENV_LOG_FORMAT` inside an `.envrc` does not silence its own load, which is why that setting lives in `direnv.toml`. `.envrc` guards its helper calls with `declare -F`, so a fresh clone loads cleanly before `make install` has linked `direnvrc`. If direnv warns that the `pre-commit` hook is missing, run `pre-commit install`; without it, local secret scanning is off until CI.

## Shell completions

`rc.d/50-completion.sh` points `BASH_COMPLETION_USER_DIR` at `~/.config/bash-completion` (keeping `~/.local/share/bash-completion` as a fallback), so bash-completion loads each script lazily on the first TAB instead of parsing all of them at startup. Scripts live in `config/bash-completion/completions/`, one file per command named after that command, and are symlinked with the rest of `config/`.

`opencode`, `poetry`, and `glow` are generated snapshots and go stale after an upgrade. Regenerate them with the `gen-completion` shell function (`config/bash/rc.d/30-functions.sh`). It writes into `~/.config/bash-completion/completions/`, which is the symlinked repo directory, and only rewrites a file when its content changed:

```bash
opencode completion      | gen-completion opencode
poetry completions bash  | gen-completion poetry
glow completion bash     | gen-completion glow
```

`poe` is vendored as-is because it has no stable generator.

## Glow

Glow's configuration lives in `config/glow/` and is linked to `~/.config/glow/` by the normal config-tree installer.

The custom Glamour stylesheet, `styles/ghostty-green.json`, follows the terminal palette without turning Markdown into monochrome green: muted forest and mint tones carry structure, amber and gold distinguish emphasis and syntax, and aqua, blue, and lavender provide restrained secondary accents. Code blocks use an explicit syntax palette; no external theme or remote image loading is required.

The config keeps Glow keyboard-first, uses the system pager for individual Markdown files, lets the terminal determine the wrapping width, and disables image rendering and remote image fetching.

## Local checks

Same commands CI runs locally. `make` prints targets; `make check` runs the full set (ShellCheck, shfmt, install smoke/idempotent, shell startup contract, skills drift).

```bash
make check
```

### pre-commit

CI already runs [Gitleaks](https://github.com/gitleaks/gitleaks) on every push/PR, plus ShellCheck/shfmt in Lint. Locally [pre-commit](https://pre-commit.com/) runs those engines (and actionlint) on staged files:

```bash
# once per clone (pre-commit package required: apt/pip/brew)
make pre-commit-install   # or: pre-commit install
```

After that, every `git commit` runs the configured hooks on **staged** changes (Gitleaks, ShellCheck `-S error` except `home/.cursor/skills/`, shfmt `-d -i 2` on `install.sh` and `.github/scripts/`, actionlint on `.github/workflows/`). Skip one hook with `SKIP=gitleaks git commit …`. Manual full-tree scan: `make gitleaks` or `pre-commit run <hook> --all-files`.

## Cursor skills

Skills under `home/.cursor/skills/` come from versioned upstreams (see `.github/upstreams/`) plus any local-only dirs you add by hand. Sync with `./.github/scripts/sync-upstreams.sh --pull`.

| Skill dirs | Upstream | Path in upstream | Local overlay |
| --- | --- | --- | --- |
| `home/.cursor/skills/*` (default set) | [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) ([MIT](https://github.com/addyosmani/agent-skills/blob/main/LICENSE)) | `skills/` | `disable-model-invocation: true`, idea-refine path fix |
| `home/.cursor/skills/ui-ux-pro-max/` | [nextlevelbuilder/ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) ([MIT](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill/blob/main/LICENSE)) | `.claude/skills/ui-ux-pro-max/` | search.py path rewritten to `$HOME/.cursor/skills/...` (`scripts/` vendored for linguist) |
| `home/.cursor/skills/i-have-adhd/` | [ayghri/i-have-adhd](https://github.com/ayghri/i-have-adhd) ([MIT](https://github.com/ayghri/i-have-adhd/blob/main/LICENSE)) | `.cursor/skills/i-have-adhd/` | none (`disable-model-invocation` already in upstream) |
| `home/.cursor/skills/resume-builder/` | [dabydat/resume-builder-skill](https://github.com/dabydat/resume-builder-skill) ([MIT](https://github.com/dabydat/resume-builder-skill/blob/master/LICENSE)) | `skill/` | `disable-model-invocation: true` |
| `home/.cursor/skills/find-skills/` | [vercel-labs/skills](https://github.com/vercel-labs/skills) ([MIT](https://github.com/vercel-labs/skills/blob/main/LICENSE)) | `skills/find-skills/` | `disable-model-invocation: true` |
| `home/.cursor/skills/*` (mattpocock set) | [mattpocock/skills](https://github.com/mattpocock/skills) ([MIT](https://github.com/mattpocock/skills/blob/main/LICENSE)) | `skills/engineering/`, `skills/productivity/` | `disable-model-invocation: true` |
| `home/.cursor/skills/*` (anthropics example set) | [anthropics/skills](https://github.com/anthropics/skills) ([Apache 2.0](https://github.com/anthropics/skills/blob/main/skills/frontend-design/LICENSE.txt)) | `skills/` | `disable-model-invocation: true`; skip `docx`/`pdf`/`pptx`/`xlsx` (source-available, not OSS) |
| `home/.cursor/skills/k6*` | [grafana/skills](https://github.com/grafana/skills) ([Apache 2.0](https://github.com/grafana/skills/blob/main/LICENSE)) | `skills/grafana-k6/` | `disable-model-invocation: true` |

Rules and any skill dirs not listed above are mine (unmanaged by sync).

## License

This repository is [MIT licensed](LICENSE). Synced Cursor skills remain under their upstream licenses (see table above).

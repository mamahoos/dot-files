# dot-files

**My dotfiles & environment setup**

Versioned Linux configs I use day to day.

## What's in here

| Path | Contents |
| --- | --- |
| `home/` | Bash, Vim, git, Cursor (rules, agents, skills) |
| `config/` | bat, btop, htop, tmux, ghostty, glow, bash-completion, vscode |
| `install.sh` | Symlink `home/` and `config/` into place |

## Structure

```text
.
├── home/
│   ├── .bashrc, .bashrc.bicon, .bashrc.tools, .bashrc.ghostty, .bash_prompt, .bash_aliases, .bash_functions, .inputrc
│   ├── .vimrc, .gitconfig, .gitmessage
│   └── .cursor/
│       ├── agents/
│       ├── rules/
│       └── skills/
├── config/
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

## Shell completions

`.bashrc` points `BASH_COMPLETION_USER_DIR` at `~/.config/bash-completion` (keeping `~/.local/share/bash-completion` as a fallback), so bash-completion loads each script lazily on the first TAB instead of parsing all of them at startup. Scripts live in `config/bash-completion/completions/`, one file per command named after that command, and are symlinked with the rest of `config/`.

`opencode`, `poetry`, and `glow` are generated snapshots and go stale after an upgrade. Regenerate them with the `gen-completion` shell function (`home/.bash_functions`). It writes into `~/.config/bash-completion/completions/`, which is the symlinked repo directory, and only rewrites a file when its content changed:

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

Same commands CI runs locally. `make` prints targets; `make check` runs the full set (ShellCheck, shfmt, install smoke/idempotent, skills drift).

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

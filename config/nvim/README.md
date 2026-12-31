# Neovim — mamahoos

A modular, VS Code-inspired Neovim setup built on the existing `lazy.nvim` foundation.

The goal is familiar editor ergonomics (file tabs, quick open, command palette, file explorer, diagnostics, snippets, formatting and integrated terminal) without turning Neovim into a heavy distribution or hiding its native editing model.

## Requirements

- Neovim 0.10+ (recommended: current stable)
- Git, a C compiler and `make`
- `ripgrep` and `fd` / `fdfind` for Telescope
- `xclip` or `xsel` for X11 clipboard integration
- Language tools are installed separately; see below
- A Nerd Font is optional; the UI intentionally avoids mandatory icon glyphs

On Debian:

```bash
sudo apt install git make gcc ripgrep fd-find xclip
```

Check the editor version before launching:

```bash
nvim --version
```

## Install

The repository's normal config-tree installer already links `config/nvim` to `~/.config/nvim`:

```bash
make install
nvim
```

On first launch, `lazy.nvim` installs plugins. Then run `:Lazy`, `:Mason` and `:checkhealth`.

Mason installs language servers configured in `lua/plugins/lsp.lua`. Formatters are external executables and are not installed automatically by Conform.

## VS Code-style shortcuts

| Shortcut | Action |
| --- | --- |
| `Ctrl+P` | Quick Open — find files |
| `Ctrl+Shift+P` (if terminal sends it) / `Space p` | Command Palette |
| `Ctrl+Shift+F` (if terminal sends it) / `Space fg` | Search across files |
| `Space fs` | Document symbols (terminal-safe; do not use Ctrl+Shift+O because Ghostty owns it) |
| `Ctrl+B` | Toggle file explorer |
| `[b` / `]b` | Previous / next editor buffer (terminal-safe) |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Next / previous editor buffer (when terminal forwards them) |
| `Ctrl+W` | Close current editor buffer |
| `Ctrl+S` | Save |
| `Ctrl+Space` | Trigger completion |
| `Tab` / `Shift+Tab` | Navigate completion items / snippet placeholders |
| `F2` | Rename symbol |
| `F12` | Go to definition |
| `Shift+F12` | Find references |
| `Ctrl+.` / `Space ca` | Code action |
| `Ctrl+\\` / `Space tt` | Toggle integrated terminal |
| `Space th` / `Space tv` | Horizontal / vertical terminal |
| `Alt+Left` / `Alt+Right` | Navigate location history |
| `Alt+Up` / `Alt+Down` | Move line |

Ghostty owns `Ctrl+Shift+O` (split right) and `Ctrl+Shift+E` (split down), so Neovim deliberately does not bind either key.

The top row is a **bufferline**, not Vim tabpages: each open file is a buffer, like an editor tab in VS Code. This avoids mixing file navigation with Neovim window layouts.

## Vim-native shortcuts

| Shortcut | Action |
| --- | --- |
| `Space ff` | Find files |
| `Space p` | Command palette (terminal-safe fallback) |
| `Space fg` | Live grep |
| `Space fs` | Document symbols |
| `Space fb` | Open buffers |
| `Space fr` | Recent files |
| `Space e` | Toggle file explorer |
| `Space bd` | Close buffer |
| `Space ca` | Code action |
| `Space cf` | Format file / selection |
| `Space cF` | Toggle format on save |
| `Space tt` / `Space th` / `Space tv` | Integrated terminal |
| `Space q` | Database UI (dadbod) |
| `Space re` | Explain regex (Hypersonic) |
| `gd`, `gr`, `gi`, `K` | Definition, references, implementation, hover |
| `[d` / `]d` | Previous / next diagnostic |

`Ctrl+W` is intentionally reassigned from Vim window-prefix navigation to closing the current buffer. Use `Space wv` / `Space ws` for Neovim splits. Ghostty split management remains separate. Leader-key groups are discoverable through which-key after a short delay. Git hunk actions are under `Space g` (preview, stage, reset, blame).

## Language support

Configured LSP servers:
- Python: Pyright (`standard` types + import/framework completion; uses `.venv`) and Ruff (lint)
- Go: gopls
- Bash: bash-language-server
- YAML: yaml-language-server
- JSON: json-lsp
- Dockerfile: docker-langserver
- Terraform: terraform-ls
- Helm: helm_ls
- Lua: lua-language-server
- SQL: postgres_lsp (Postgres; optional `postgres-language-server.jsonc` in the project root)

Optional Python type check: `mypy` via nvim-lint when `mypy` is on PATH, in `.venv`, or installed by Mason. Pyright is the in-editor type checker; mypy is the project-strict second pass.

`mason-tool-installer` installs `ruff`, `mypy`, `stylua`, `sqlfluff` and `postgres-language-server` on start. Pyright inlay hints show partial call argument names (muted italic). `:` and `/` use nvim-cmp (`cmp-cmdline`).

SQL buffers: Treesitter `sql`, sqlfluff (Postgres dialect) for lint/format, dadbod UI (`Space q`) for live queries. Connections are stored under Neovim's data dir, not this repo. Regex: Treesitter `regex`; `Space re` / `:Hypersonic` explains the pattern.

Configured formatters:
- Python: Ruff
- Go: gofumpt + goimports
- Bash: shfmt
- Lua: StyLua
- JSON / YAML / Markdown / web: Prettier
- Terraform / HCL: terraform fmt
- SQL: sqlfluff (`--dialect postgres`)

Mason installs `ruff` / `mypy` / `stylua` / `sqlfluff` / `postgres-language-server`. Other formatters still come from the system PATH; missing ones are reported by `:ConformInfo`.

## Snippets

LuaSnip loads the community VS Code snippet collection and local JSON snippets from `snippets/`.

Local snippets cover:
- Python entry point, logger and pytest Arrange/Act/Assert
- Bash strict-mode script and error trap
- Go main and error handling
- Kubernetes Deployment and Docker Compose service
- Terraform resource and variable
- Multi-stage Dockerfile

Add more VS Code-compatible snippet JSON files in `snippets/`; they are loaded automatically.

## Design

The editor keeps the Ghostty Green identity but evolves it into a warm forest palette: muted green for functions and structure, amber for strings and emphasis, aqua for operators and properties, lavender for keywords and constants, and a soft neutral foreground. The terminal palette remains untouched.

No notification framework, dashboard, animated UI, or icon-heavy interface is added. Buffer tabs, file explorer, picker and statusline stay compact.

## Updating

```vim
:Lazy sync
:TSUpdate
:Mason
```

The lockfile is tracked. Commit `lazy-lock.json` after the first successful plugin sync so exact plugin revisions are reproducible.

## Upstream inspiration and licenses

This is an independently authored configuration. It borrows high-level workflow ideas and configuration patterns—not copied source files—from Kickstart.nvim, LazyVim, NvChad and AstroNvim. See [UPSTREAMS.md](UPSTREAMS.md) and the license texts under `licenses/`.

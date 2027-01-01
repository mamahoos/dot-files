# Local stand-ins for CI. Recipes match .github/workflows/README.md (Local).
# `make` with no target prints help. CI still calls the scripts directly.

.DEFAULT_GOAL := help

.PHONY: help install install-standard install-minimal lint shellcheck shfmt smoke idempotent startup phosphor skills-drift check pre-commit-install gitleaks

help:
	@printf '%s\n' \
	  'install                 ./install.sh (full profile: this is your machine)' \
	  'install-standard        ./install.sh --shell-only --with-git (your servers, sudo)' \
	  'install-minimal         ./install.sh --shell-only (friends: shell only, no git)' \
	  'lint                    ShellCheck + shfmt (actionlint is pre-commit + CI)' \
	  'shellcheck              ShellCheck on install.sh, CI scripts, config/bash, config/direnv, .envrc and the shell dotfiles' \
	  'shfmt                   shfmt -d -i 2 install.sh .github/scripts' \
	  'smoke                   ./.github/scripts/test-install-smoke.sh' \
	  'idempotent              ./.github/scripts/test-install-idempotent.sh' \
	  'startup                 ./.github/scripts/test-install-shell-startup.sh' \
	  'phosphor                ./.github/scripts/test-phosphor-print.sh' \
	  'skills-drift            ./.github/scripts/sync-upstreams.sh --check --pull' \
	  'pre-commit-install      pre-commit install (Gitleaks, ShellCheck, shfmt, actionlint)' \
	  'gitleaks                pre-commit run gitleaks --all-files' \
	  'check                   lint + smoke + idempotent + startup + skills-drift'

install:
	./install.sh

install-standard:
	./install.sh --shell-only --with-git

install-minimal:
	./install.sh --shell-only

lint: shellcheck shfmt

shellcheck:
	shellcheck -S error install.sh .github/scripts/*.sh config/bash/env.sh config/bash/rc.d/*.sh home/.bashrc home/.profile .envrc config/direnv/direnvrc

shfmt:
	shfmt -d -i 2 install.sh .github/scripts

smoke:
	./.github/scripts/test-install-smoke.sh

idempotent:
	./.github/scripts/test-install-idempotent.sh

startup:
	./.github/scripts/test-install-shell-startup.sh

phosphor:
	./.github/scripts/test-phosphor-print.sh

skills-drift:
	./.github/scripts/sync-upstreams.sh --check --pull

check: lint smoke idempotent startup phosphor skills-drift

pre-commit-install:
	pre-commit install

gitleaks:
	pre-commit run gitleaks --all-files

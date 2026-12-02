# gitignore.io templates that `make gitignore` writes to .gitignore, separated by spaces.
GITIGNORE_TEMPLATES := macos
GITIGNORE_API := https://www.toptal.com/developers/gitignore/api

empty :=
space := $(empty) $(empty)
comma := ,

.PHONY: gitignore hooks lint

# Writes the sorted templates followed by .gitignore.override, and replaces
# .gitignore only when every command succeeds.
gitignore:
	@set -e; \
	tmp=$$(mktemp .gitignore.XXXXXX); \
	trap 'rm -f "$$tmp"' EXIT HUP INT TERM; \
	curl --fail --silent --show-error --location \
		'$(GITIGNORE_API)/$(subst $(space),$(comma),$(sort $(GITIGNORE_TEMPLATES)))' > "$$tmp"; \
	printf '\n' >> "$$tmp"; \
	cat .gitignore.override >> "$$tmp"; \
	chmod 644 "$$tmp"; \
	mv "$$tmp" .gitignore

# Installs the Git hook that runs `make lint` before each commit.
hooks:
	uv run --locked pre-commit install

# Lints only the files Git tracks, since the hook sets aside unstaged changes
# but not untracked files.
lint:
	git ls-files -z -- '*.yml' '*.yaml' .yamllint | xargs -0 uv run --locked yamllint --strict

# gitignore.io templates that `make gitignore` writes to .gitignore, separated by spaces.
GITIGNORE_TEMPLATES := macos
GITIGNORE_API := https://www.toptal.com/developers/gitignore/api

empty :=
space := $(empty) $(empty)
comma := ,

.PHONY: gitignore hooks lint

# Writes the sorted templates followed by .gitignore.override, and the SHA-256
# of .gitignore and .gitignore.override that `make lint` checks. Replaces
# .gitignore and .gitignore.sha256 only when every command succeeds.
gitignore:
	@set -e; \
	tmp=; sum=; \
	trap 'rm -f "$$tmp" "$$sum"' EXIT HUP INT TERM; \
	tmp=$$(mktemp .gitignore.XXXXXX); \
	sum=$$(mktemp .gitignore.sha256.XXXXXX); \
	curl --fail --silent --show-error --location \
		'$(GITIGNORE_API)/$(subst $(space),$(comma),$(sort $(GITIGNORE_TEMPLATES)))' > "$$tmp"; \
	printf '\n' >> "$$tmp"; \
	cat .gitignore.override >> "$$tmp"; \
	hash=$$(shasum -a 256 < "$$tmp"); \
	printf '%s  .gitignore\n' "$${hash%% *}" > "$$sum"; \
	shasum -a 256 .gitignore.override >> "$$sum"; \
	chmod 644 "$$tmp" "$$sum"; \
	mv "$$sum" .gitignore.sha256; \
	mv "$$tmp" .gitignore

# Installs the Git hook that runs `make lint` before each commit.
hooks:
	uv run --locked pre-commit install

# Checks that .gitignore and .gitignore.override match the SHA-256 that
# `make gitignore` wrote, then lints only the files Git tracks, since the hook
# sets aside unstaged changes but not untracked files.
lint:
	shasum -a 256 -c .gitignore.sha256
	git ls-files -z -- '*.yml' '*.yaml' .yamllint | xargs -0 uv run --locked yamllint --strict

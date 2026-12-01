# gitignore.io templates that `make gitignore` writes to .gitignore, separated by spaces.
GITIGNORE_TEMPLATES := macos
GITIGNORE_API := https://www.toptal.com/developers/gitignore/api

empty :=
space := $(empty) $(empty)
comma := ,

.PHONY: gitignore lint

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

lint:
	uv run --locked yamllint --strict .

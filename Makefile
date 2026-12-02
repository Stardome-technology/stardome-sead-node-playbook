# gitignore.io templates that `make gitignore` writes to .gitignore, separated by spaces.
GITIGNORE_TEMPLATES := macos
GITIGNORE_API := https://www.toptal.com/developers/gitignore/api

empty :=
space := $(empty) $(empty)
comma := ,

# Binaries outside PyPI: a version and, for each platform the project runs on,
# the SHA-256 of the release asset, from the release's own checksums file.
PLATFORM := $(shell uname -s)_$(shell uname -m)

BETTERLEAKS_VERSION := 1.10.1
BETTERLEAKS_ASSET_Darwin_arm64 := betterleaks_$(BETTERLEAKS_VERSION)_darwin_arm64.tar.gz
BETTERLEAKS_SHA256_Darwin_arm64 := ca91eb3b006f15478411f235b5e2712fb15cea74f6701ebadc2364efe0af1403
BETTERLEAKS_ASSET_Linux_x86_64 := betterleaks_$(BETTERLEAKS_VERSION)_linux_x64.tar.gz
BETTERLEAKS_SHA256_Linux_x86_64 := c174b42d7aa60caf58c0c3e555c0e4bed01fe6b0d99a412bce777b5af4ce913e
BETTERLEAKS_ASSET := $(BETTERLEAKS_ASSET_$(PLATFORM))
BETTERLEAKS_SHA256 := $(BETTERLEAKS_SHA256_$(PLATFORM))
BETTERLEAKS_URL := https://github.com/betterleaks/betterleaks/releases/download/v$(BETTERLEAKS_VERSION)/$(BETTERLEAKS_ASSET)

# The secret scan's flags. With SECRET_SCAN_RANGE set to a base..head range,
# as CI sets it, the scan reads each commit in the range; otherwise it reads
# the staged changes, as the Git hook needs. The shell reads the range from the
# environment, so Make never pastes it into the command. Each finding prints as
# a redacted JSON report, with its rule, file and line.
SECRET_SCAN_FLAGS = $(if $(SECRET_SCAN_RANGE),git --log-opts="$$SECRET_SCAN_RANGE",git --pre-commit --staged) \
	--config .betterleaks.toml --redact --exit-code 2 --report-format json --report-path -

.PHONY: FORCE gitignore hooks lint pr-title secret-scan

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

# Installs the Git hooks: `make lint` and `make secret-scan` before each
# commit, and the commit message check.
hooks:
	uv run --locked pre-commit install

# Checks that .gitignore and .gitignore.override match the SHA-256 that
# `make gitignore` wrote, then lints only the files Git tracks, since the hook
# sets aside unstaged changes but not untracked files.
lint:
	shasum -a 256 -c .gitignore.sha256
	git ls-files -z -- '*.yml' '*.yaml' .yamllint | xargs -0 uv run --locked yamllint --strict

# Checks the pull request title in PR_TITLE against Conventional Commits. The
# shell reads the title from the environment, so Make never pastes it into the
# command.
pr-title:
	@set -e; \
	tmp=; \
	trap 'rm -f "$$tmp"' EXIT HUP INT TERM; \
	tmp=$$(mktemp); \
	printf '%s\n' "$$PR_TITLE" > "$$tmp"; \
	uv run --locked conventional-pre-commit --strict "$$tmp"

# Scans for secrets with betterleaks; see SECRET_SCAN_FLAGS. With a range, it
# first prints how many commits the range holds, since betterleaks reports only
# bytes: a range Git can't resolve fails the target before the scan, and a
# shallow checkout shows fewer commits than the range should hold.
secret-scan: .tools/betterleaks
	$(if $(SECRET_SCAN_RANGE),@set -e; \
	count=$$(git rev-list --count "$$SECRET_SCAN_RANGE"); \
	printf 'Commits in %s: %s\n' "$$SECRET_SCAN_RANGE" "$$count")
	.tools/betterleaks $(SECRET_SCAN_FLAGS)

# Records the pinned version and SHA-256, and changes only when they change, so
# that .tools/betterleaks is downloaded again after a bump.
.tools/betterleaks.pin: FORCE
	@mkdir -p .tools
	@printf '%s %s\n' '$(BETTERLEAKS_VERSION)' '$(BETTERLEAKS_SHA256)' | cmp -s - $@ || \
		printf '%s %s\n' '$(BETTERLEAKS_VERSION)' '$(BETTERLEAKS_SHA256)' > $@

# Downloads the release asset for this platform and checks its SHA-256 before
# it extracts anything.
.tools/betterleaks: .tools/betterleaks.pin
	$(if $(BETTERLEAKS_SHA256),,$(error betterleaks has no pinned release asset for $(PLATFORM)))
	@set -e; \
	tmp=; \
	trap 'rm -rf "$$tmp"' EXIT HUP INT TERM; \
	tmp=$$(mktemp -d .tools/betterleaks.XXXXXX); \
	curl --fail --silent --show-error --location --output "$$tmp/$(BETTERLEAKS_ASSET)" '$(BETTERLEAKS_URL)'; \
	(cd "$$tmp" && printf '%s  %s\n' '$(BETTERLEAKS_SHA256)' '$(BETTERLEAKS_ASSET)' | shasum -a 256 -c -); \
	tar -xzf "$$tmp/$(BETTERLEAKS_ASSET)" -C "$$tmp" betterleaks; \
	touch "$$tmp/betterleaks"; \
	mv "$$tmp/betterleaks" $@

FORCE:

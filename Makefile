# gitignore.io templates that `make gitignore` writes to .gitignore, separated by spaces.
GITIGNORE_TEMPLATES := ansible macos vagrant
GITIGNORE_API := https://www.toptal.com/developers/gitignore/api

empty :=
space := $(empty) $(empty)
comma := ,

# Binaries outside PyPI: a version and, for each platform the project runs on,
# the SHA-256 of the release asset, from the release's own checksums file.
# Renovate reads the `# renovate:` comment above each version to look up new
# releases, but doesn't update the SHA-256 values: set them by hand in its PR.
PLATFORM := $(shell uname -s)_$(shell uname -m)

# renovate: datasource=github-releases depName=betterleaks/betterleaks
BETTERLEAKS_VERSION := 1.10.1
BETTERLEAKS_ASSET_Darwin_arm64 := betterleaks_$(BETTERLEAKS_VERSION)_darwin_arm64.tar.gz
BETTERLEAKS_SHA256_Darwin_arm64 := ca91eb3b006f15478411f235b5e2712fb15cea74f6701ebadc2364efe0af1403
BETTERLEAKS_ASSET_Linux_x86_64 := betterleaks_$(BETTERLEAKS_VERSION)_linux_x64.tar.gz
BETTERLEAKS_SHA256_Linux_x86_64 := c174b42d7aa60caf58c0c3e555c0e4bed01fe6b0d99a412bce777b5af4ce913e
BETTERLEAKS_ASSET := $(BETTERLEAKS_ASSET_$(PLATFORM))
BETTERLEAKS_SHA256 := $(BETTERLEAKS_SHA256_$(PLATFORM))
BETTERLEAKS_URL := https://github.com/betterleaks/betterleaks/releases/download/v$(BETTERLEAKS_VERSION)/$(BETTERLEAKS_ASSET)

# renovate: datasource=github-releases depName=mikefarah/yq
YQ_VERSION := 4.54.3
YQ_ASSET_Darwin_arm64 := yq_darwin_arm64
YQ_SHA256_Darwin_arm64 := a2aebb93b5bdcb61bb76f630e42a0ef6a3ee10842a6516cd7b9e4080786ec593
YQ_ASSET_Linux_x86_64 := yq_linux_amd64
YQ_SHA256_Linux_x86_64 := 129534601871538efe0ba4c5e62a34fb1d5f469bcb975c4fddeb467d82974973
YQ_ASSET := $(YQ_ASSET_$(PLATFORM))
YQ_SHA256 := $(YQ_SHA256_$(PLATFORM))
YQ_URL := https://github.com/mikefarah/yq/releases/download/v$(YQ_VERSION)/$(YQ_ASSET)

# renovate: datasource=github-releases depName=editorconfig-checker/editorconfig-checker
EDITORCONFIG_CHECKER_VERSION := 4.0.2
EDITORCONFIG_CHECKER_ASSET_Darwin_arm64 := editorconfig-checker-darwin-all.tar.gz
EDITORCONFIG_CHECKER_SHA256_Darwin_arm64 := ff59f57717d95fc62b8e372c8051dbbb766f7d660942409a85d027b0feb2422c
EDITORCONFIG_CHECKER_ASSET_Linux_x86_64 := editorconfig-checker-linux-amd64.tar.gz
EDITORCONFIG_CHECKER_SHA256_Linux_x86_64 := 44efaef3ed14c6ab52eb87481d78e5e5c204796dccf26e2f4598a61ba17f8003
EDITORCONFIG_CHECKER_ASSET := $(EDITORCONFIG_CHECKER_ASSET_$(PLATFORM))
EDITORCONFIG_CHECKER_SHA256 := $(EDITORCONFIG_CHECKER_SHA256_$(PLATFORM))
EDITORCONFIG_CHECKER_URL := https://github.com/editorconfig-checker/editorconfig-checker/releases/download/v$(EDITORCONFIG_CHECKER_VERSION)/$(EDITORCONFIG_CHECKER_ASSET)

# renovate: datasource=github-releases depName=errata-ai/vale
VALE_VERSION := 3.29.0
VALE_ASSET_Darwin_arm64 := vale_$(VALE_VERSION)_macOS_arm64.tar.gz
VALE_SHA256_Darwin_arm64 := 62b0eb911aa9255ad4520afa5284d0b8a27f11eea5ffe40390a1eaaca9baab73
VALE_ASSET_Linux_x86_64 := vale_$(VALE_VERSION)_Linux_64-bit.tar.gz
VALE_SHA256_Linux_x86_64 := 00356ae1bacd1160aa415664f3ed0d34ce9ef5319c61d31123a97366ea1a2f64
VALE_ASSET := $(VALE_ASSET_$(PLATFORM))
VALE_SHA256 := $(VALE_SHA256_$(PLATFORM))
VALE_URL := https://github.com/errata-ai/vale/releases/download/v$(VALE_VERSION)/$(VALE_ASSET)

# Vale's Google style, one asset for every platform. Its release has no
# checksums file, so the SHA-256 is the one GitHub records for the asset.
# renovate: datasource=github-releases depName=errata-ai/Google
VALE_GOOGLE_VERSION := 0.7.2
VALE_GOOGLE_SHA256 := c1f61ae1c4cee3f2c2ffb2912fbbdff48a02c0e47e114dfd6435b15438171d97
VALE_GOOGLE_URL := https://github.com/errata-ai/Google/releases/download/v$(VALE_GOOGLE_VERSION)/Google.zip

# Vagrant runs the Molecule scenarios' VMs. CI installs the pinned package,
# whose SHA-256 comes from HashiCorp's signed SHA256SUMS; on the Mac, you
# install the same version yourself, and `make test` checks it.
# renovate: datasource=custom.hashicorp depName=vagrant
VAGRANT_VERSION := 2.4.9
VAGRANT_DEB := vagrant_$(VAGRANT_VERSION)-1_amd64.deb
VAGRANT_DEB_SHA256 := 42d830d05e6e9e647f8a5c854d9f5295e319dac74edd37d54b97b4f29cbbd70d
VAGRANT_URL := https://releases.hashicorp.com/vagrant/$(VAGRANT_VERSION)/$(VAGRANT_DEB)
# renovate: datasource=rubygems depName=vagrant-libvirt
VAGRANT_LIBVIRT_VERSION := 0.12.2

# The Vagrant provider for each system: VirtualBox on the Mac, libvirt on Linux.
VAGRANT_PROVIDER_Darwin := virtualbox
VAGRANT_PROVIDER_Linux := libvirt
VAGRANT_PROVIDER := $(VAGRANT_PROVIDER_$(shell uname -s))

# The packages the libvirt provider needs on Ubuntu, from Ubuntu's archive,
# unpinned: the runner image fixes the release.
LIBVIRT_PACKAGES := build-essential libvirt-daemon-system libvirt-dev libxml2-dev \
	libxslt-dev ovmf pkg-config qemu-system-x86 qemu-utils zlib1g-dev
# With APT_ARCHIVES set, as CI sets it to a cached directory, apt keeps the
# packages it downloads there.
APT_FLAGS = -y -qq $(if $(APT_ARCHIVES),-o Dir::Cache::Archives="$$APT_ARCHIVES")

# The secret scan's flags. With SECRET_SCAN_RANGE set to a base..head range,
# as CI sets it, the scan reads each commit in the range; otherwise it reads
# the staged changes, as the Git hook needs. The shell reads the range from the
# environment, so Make never pastes it into the command. Each finding prints as
# a redacted JSON report, with its rule, file and line.
SECRET_SCAN_FLAGS = $(if $(SECRET_SCAN_RANGE),git --log-opts="$$SECRET_SCAN_RANGE",git --pre-commit --staged) \
	--config .betterleaks.toml --redact --exit-code 2 --report-format json --report-path -

# The shell test that a scenario needs the SEAD_CI_KEYS secret, which it
# declares by naming ci_sead_keys in its molecule.yml. The shell reads ROLE from
# the environment, so Make never pastes it into the command.
CI_KEYS_NEEDED = grep -q -w ci_sead_keys "molecule/$$ROLE/molecule.yml"

# The fields of SEAD_CI_KEYS that hold a secret key, which CI masks and the log
# check searches for.
CI_KEYS_SECRET_FIELDS := org_secret_key edge_secret_key

# Prints the value of the SEAD_CI_KEYS field named by $$field, or nothing. yq's
# errors go to /dev/null, since they could quote part of the secret.
CI_KEYS_FIELD = printf '%s' "$$SEAD_CI_KEYS" | \
	.tools/yq --input-format json --unwrapScalar ".$$field // \"\"" 2> /dev/null || true

.PHONY: FORCE ci-keys-check ci-keys-mask ci-keys-needed fmt gitignore hooks install-libvirt \
	install-vagrant lint pr-title scenarios secret-scan test

# Fails when the file LOG names is missing or empty, or holds a secret key from
# SEAD_CI_KEYS, naming the field and never the value. CI runs it on the saved
# verbose output of a scenario that needs the secret, where a mask would hide a
# leaked key in the job log. With SEAD_CI_KEYS empty, as on a pull request from
# a fork, it searches for nothing, since an empty pattern matches every line.
# The shell reads LOG from the environment, so Make never pastes it into the
# command.
ci-keys-check: .tools/yq
	$(if $(LOG),,$(error Set LOG to the file to search, such as make ci-keys-check LOG=molecule.log))
	@set -e; \
	if [ ! -s "$$LOG" ]; then \
		printf '%s: missing or empty, so there is no output to search\n' "$$LOG" >&2; \
		exit 1; \
	fi; \
	if [ -z "$$SEAD_CI_KEYS" ]; then \
		printf 'SEAD_CI_KEYS is empty: no key to search for\n'; \
		exit 0; \
	fi; \
	fail=0; \
	for field in $(CI_KEYS_SECRET_FIELDS); do \
		value=$$($(CI_KEYS_FIELD)); \
		if [ -z "$$value" ]; then \
			printf 'SEAD_CI_KEYS: %s is missing\n' "$$field" >&2; \
			fail=1; \
			continue; \
		fi; \
		status=0; \
		grep -q -F -e "$$value" "$$LOG" || status=$$?; \
		case "$$status" in \
			0) printf '%s: found in %s\n' "$$field" "$$LOG" >&2; fail=1 ;; \
			1) printf '%s: not in %s\n' "$$field" "$$LOG" ;; \
			*) printf 'grep failed with status %s\n' "$$status" >&2; fail=1 ;; \
		esac; \
	done; \
	exit "$$fail"

# Prints a GitHub Actions mask for each secret key in SEAD_CI_KEYS, since
# GitHub masks only a secret's whole value, not a key inside it. Fails, naming
# the field, when one is missing or shorter than 64 characters. With
# SEAD_CI_KEYS empty and SEAD_CI_KEYS_REQUIRED not true, as on a pull request
# from a fork, it has nothing to mask.
ci-keys-mask: .tools/yq
	@set -e; \
	if [ -z "$$SEAD_CI_KEYS" ] && [ "$$SEAD_CI_KEYS_REQUIRED" != true ]; then \
		printf 'SEAD_CI_KEYS is empty: nothing to mask\n'; \
		exit 0; \
	fi; \
	for field in $(CI_KEYS_SECRET_FIELDS); do \
		value=$$($(CI_KEYS_FIELD)); \
		if [ "$${#value}" -lt 64 ]; then \
			printf 'SEAD_CI_KEYS: %s is missing or shorter than 64 characters\n' "$$field" >&2; \
			exit 1; \
		fi; \
		printf '::add-mask::%s\n' "$$value"; \
	done

# Prints true when the scenario that ROLE names needs the SEAD_CI_KEYS secret,
# and false otherwise, for CI to pass the secret only to the steps that need it.
ci-keys-needed:
	$(if $(ROLE),,$(error Set ROLE to a scenario under molecule/, such as make ci-keys-needed ROLE=install))
	@set -e; \
	if [ ! -f "molecule/$$ROLE/molecule.yml" ]; then \
		printf 'molecule/%s/molecule.yml: no such scenario\n' "$$ROLE" >&2; \
		exit 1; \
	fi; \
	if $(CI_KEYS_NEEDED); then echo true; else echo false; fi


# Formats the YAML files that Git tracks with ansible-lint's fixes. Read the
# diff: the fixes can change more than formatting.
fmt:
	git ls-files -z -- '*.yml' '*.yaml' .yamllint | xargs -0 uv run --locked ansible-lint --fix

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

# Installs the libvirt provider's packages on Ubuntu, opens /dev/kvm and the
# libvirt socket to every user, and makes the directory that each VM's NVRAM
# file goes in, which create.yml writes to, so every user can reach and write
# it. Then it defines and starts the network that Vagrant puts each VM on, with
# an IPv6 prefix, so the scenarios can probe the VM over IPv6. For a CI runner,
# which nobody else uses.
install-libvirt:
	$(if $(filter Linux,$(shell uname -s)),,$(error install-libvirt runs only on Linux))
	$(if $(APT_ARCHIVES),mkdir -p "$$APT_ARCHIVES/partial")
	sudo apt-get update -qq
	sudo apt-get install $(APT_FLAGS) $(LIBVIRT_PACKAGES)
	echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | \
		sudo tee /etc/udev/rules.d/99-kvm.rules
	sudo udevadm control --reload-rules
	sudo udevadm trigger --name-match=kvm
	sudo chmod 666 /var/run/libvirt/libvirt-sock
	sudo chmod o+x /var/lib/libvirt/qemu
	sudo install -d -m 0777 /var/lib/libvirt/qemu/nvram
	sudo virsh --connect qemu:///system net-define molecule/shared/vagrant-libvirt.xml
	sudo virsh --connect qemu:///system net-start vagrant-libvirt

# Installs the pinned Vagrant package on Linux x86-64 after checking its
# SHA-256, then the pinned vagrant-libvirt plugin. Run install-libvirt first,
# since the plugin builds against libvirt's headers.
install-vagrant: .tools/$(VAGRANT_DEB)
	cd .tools && printf '%s  %s\n' '$(VAGRANT_DEB_SHA256)' '$(VAGRANT_DEB)' | shasum -a 256 -c -
	sudo apt-get install $(APT_FLAGS) ./.tools/$(VAGRANT_DEB)
	vagrant plugin install vagrant-libvirt --plugin-version '$(VAGRANT_LIBVIRT_VERSION)'

# Checks that .gitignore and .gitignore.override match the SHA-256 that
# `make gitignore` wrote, then lints only the files Git tracks, since the hook
# sets aside unstaged changes but not untracked files: every file's layout
# against .editorconfig with editorconfig-checker, the YAML files with
# ansible-lint, and the JSON files by parsing each one with yq. Then it fails on
# each Molecule scenario whose verify.yml is missing or holds no assertion.
# Last, it checks the workflows with actionlint, which runs the locked
# shellcheck on each `run:` script and ignores only the unknown ubuntu-26.04
# runner label until a release knows it, and with zizmor offline, so its result
# doesn't depend on a GitHub token; the Markdown files with rumdl; and their
# prose with Vale's Google style. Last, it fails on each line in examples/ or
# README.md that holds a lookup or a query without register_secret, so that
# Ansible masks every secret those files show how to read.
lint: .tools/editorconfig-checker .tools/styles/Google .tools/vale .tools/yq
	shasum -a 256 -c .gitignore.sha256
	git ls-files -z | xargs -0 .tools/editorconfig-checker
	git ls-files -z -- '*.yml' '*.yaml' .yamllint | xargs -0 uv run --locked ansible-lint
	@set -e; \
	fail=0; \
	for file in $$(git ls-files -- '*.json'); do \
		if ! .tools/yq --input-format json '.' "$$file" > /dev/null; then \
			printf '%s: not valid JSON\n' "$$file" >&2; \
			fail=1; \
		fi; \
	done; \
	exit "$$fail"
	@set -e; \
	fail=0; \
	for scenario in $$(git ls-files -- ':(glob)molecule/*/molecule.yml'); do \
		verify="$${scenario%/molecule.yml}/verify.yml"; \
		count=0; \
		if [ -f "$$verify" ]; then \
			count=$$(.tools/yq '[.. | select(tag == "!!map") | keys | .[] | select(. == "ansible.builtin.assert" or . == "assert")] | length' "$$verify"); \
		fi; \
		if [ "$$count" -eq 0 ]; then \
			printf '%s: no ansible.builtin.assert or assert task\n' "$$verify" >&2; \
			fail=1; \
		fi; \
	done; \
	exit "$$fail"
	uv run --locked sh -c 'exec actionlint -shellcheck="$$VIRTUAL_ENV/bin/shellcheck" -pyflakes= \
		-ignore='\''label "ubuntu-26\.04" is unknown'\'''
	uv run --locked zizmor --offline .github/workflows/
	git ls-files -z -- '*.md' | xargs -0 uv run --locked rumdl check
	@set -e; \
	status=0; \
	out=$$(git ls-files -z -- '*.md' | xargs -0 .tools/vale --minAlertLevel=warning --output=JSON) || status=$$?; \
	alerts=$$(printf '%s\n' "$$out" | .tools/yq --input-format json --output-format yaml \
		'to_entries | .[] | .key as $$file | .value[] | $$file + ":" + (.Line | tostring) + ":" + (.Span[0] | tostring) + ": " + .Severity + ": " + .Message + " (" + .Check + ")"') || { \
		printf '%s\n' "$$out" >&2; \
		exit 1; \
	}; \
	if [ -n "$$alerts" ]; then \
		printf '%s\n' "$$alerts" >&2; \
		exit 1; \
	fi; \
	if [ "$$status" -ne 0 ]; then \
		printf '%s\n' "$$out" >&2; \
		exit "$$status"; \
	fi
	@if git grep -n -e 'lookup(' -e 'query(' -- examples README.md | grep -v -F '| register_secret'; then \
		printf 'Wrap each lookup or query above in | register_secret, on one line.\n' >&2; \
		exit 1; \
	fi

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

# Prints the Molecule scenarios as a JSON list, for CI's matrix.
scenarios:
	@set -e; \
	sep=; \
	printf '['; \
	for scenario in $$(git ls-files -- ':(glob)molecule/*/molecule.yml'); do \
		name="$${scenario#molecule/}"; \
		printf '%s"%s"' "$$sep" "$${name%/molecule.yml}"; \
		sep=,; \
	done; \
	printf ']\n'

# Scans for secrets with betterleaks; see SECRET_SCAN_FLAGS. With a range, it
# first prints how many commits the range holds, since betterleaks reports only
# bytes: a range Git can't resolve fails the target before the scan, and a
# shallow checkout shows fewer commits than the range should hold.
secret-scan: .tools/betterleaks
	$(if $(SECRET_SCAN_RANGE),@set -e; \
	count=$$(git rev-list --count "$$SECRET_SCAN_RANGE"); \
	printf 'Commits in %s: %s\n' "$$SECRET_SCAN_RANGE" "$$count")
	.tools/betterleaks $(SECRET_SCAN_FLAGS)

# Runs the Molecule scenario that ROLE names, such as `make test
# ROLE=directories`, after checking that the installed Vagrant is the pinned
# one. The shell reads ROLE from the environment, so Make never pastes it into
# the command.
#
# A scenario that needs the SEAD_CI_KEYS secret is skipped when SEAD_CI_KEYS is
# empty, since GitHub passes no secrets to a pull request from a fork, and such
# a pull request still gets a passing run. With SEAD_CI_KEYS_REQUIRED true, as
# CI sets it on every other run, an empty SEAD_CI_KEYS fails the scenario
# instead. The skip goes once no scenario needs a secret.
test:
	$(if $(ROLE),,$(error Set ROLE to a scenario under molecule/, such as make test ROLE=directories))
	$(if $(VAGRANT_PROVIDER),,$(error make test runs only on macOS and Linux))
	@set -e; \
	if [ -z "$$SEAD_CI_KEYS" ] && $(CI_KEYS_NEEDED); then \
		if [ "$$SEAD_CI_KEYS_REQUIRED" = true ]; then \
			printf 'The %s scenario needs the SEAD_CI_KEYS secret, and SEAD_CI_KEYS is empty\n' "$$ROLE" >&2; \
			exit 1; \
		fi; \
		printf 'Skipping the %s scenario: it needs the SEAD_CI_KEYS secret, and SEAD_CI_KEYS is empty\n' "$$ROLE"; \
		exit 0; \
	fi; \
	found=$$(vagrant --version 2>/dev/null || printf 'no Vagrant'); \
	if [ "$$found" != 'Vagrant $(VAGRANT_VERSION)' ]; then \
		printf 'make test needs Vagrant $(VAGRANT_VERSION), the pinned version; found: %s\n' "$$found" >&2; \
		exit 1; \
	fi; \
	VAGRANT_DEFAULT_PROVIDER='$(VAGRANT_PROVIDER)' uv run --locked molecule test --scenario-name "$$ROLE"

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

# Downloads the pinned Vagrant package; install-vagrant checks it before it
# installs it.
.tools/$(VAGRANT_DEB):
	$(if $(filter Linux_x86_64,$(PLATFORM)),,$(error The pinned Vagrant package is for Linux x86-64; on the Mac, install Vagrant $(VAGRANT_VERSION) yourself))
	@mkdir -p .tools
	@set -e; \
	tmp=; \
	trap 'rm -f "$$tmp"' EXIT HUP INT TERM; \
	tmp=$$(mktemp .tools/vagrant.XXXXXX); \
	curl --fail --silent --show-error --location --output "$$tmp" '$(VAGRANT_URL)'; \
	mv "$$tmp" $@

.tools/yq.pin: FORCE
	@mkdir -p .tools
	@printf '%s %s\n' '$(YQ_VERSION)' '$(YQ_SHA256)' | cmp -s - $@ || \
		printf '%s %s\n' '$(YQ_VERSION)' '$(YQ_SHA256)' > $@

# Downloads the yq binary for this platform and checks its SHA-256 before it
# makes it executable.
.tools/yq: .tools/yq.pin
	$(if $(YQ_SHA256),,$(error yq has no pinned release asset for $(PLATFORM)))
	@set -e; \
	tmp=; \
	trap 'rm -rf "$$tmp"' EXIT HUP INT TERM; \
	tmp=$$(mktemp -d .tools/yq.XXXXXX); \
	curl --fail --silent --show-error --location --output "$$tmp/$(YQ_ASSET)" '$(YQ_URL)'; \
	(cd "$$tmp" && printf '%s  %s\n' '$(YQ_SHA256)' '$(YQ_ASSET)' | shasum -a 256 -c -); \
	chmod 755 "$$tmp/$(YQ_ASSET)"; \
	mv "$$tmp/$(YQ_ASSET)" $@

.tools/editorconfig-checker.pin: FORCE
	@mkdir -p .tools
	@printf '%s %s\n' '$(EDITORCONFIG_CHECKER_VERSION)' '$(EDITORCONFIG_CHECKER_SHA256)' | cmp -s - $@ || \
		printf '%s %s\n' '$(EDITORCONFIG_CHECKER_VERSION)' '$(EDITORCONFIG_CHECKER_SHA256)' > $@

# Downloads the release asset for this platform and checks its SHA-256 before
# it extracts anything.
.tools/editorconfig-checker: .tools/editorconfig-checker.pin
	$(if $(EDITORCONFIG_CHECKER_SHA256),,$(error editorconfig-checker has no pinned release asset for $(PLATFORM)))
	@set -e; \
	tmp=; \
	trap 'rm -rf "$$tmp"' EXIT HUP INT TERM; \
	tmp=$$(mktemp -d .tools/editorconfig-checker.XXXXXX); \
	curl --fail --silent --show-error --location --output "$$tmp/$(EDITORCONFIG_CHECKER_ASSET)" '$(EDITORCONFIG_CHECKER_URL)'; \
	(cd "$$tmp" && printf '%s  %s\n' '$(EDITORCONFIG_CHECKER_SHA256)' '$(EDITORCONFIG_CHECKER_ASSET)' | shasum -a 256 -c -); \
	tar -xzf "$$tmp/$(EDITORCONFIG_CHECKER_ASSET)" -C "$$tmp" editorconfig-checker; \
	touch "$$tmp/editorconfig-checker"; \
	mv "$$tmp/editorconfig-checker" $@

.tools/vale.pin: FORCE
	@mkdir -p .tools
	@printf '%s %s\n' '$(VALE_VERSION)' '$(VALE_SHA256)' | cmp -s - $@ || \
		printf '%s %s\n' '$(VALE_VERSION)' '$(VALE_SHA256)' > $@

# Downloads the release asset for this platform and checks its SHA-256 before
# it extracts anything.
.tools/vale: .tools/vale.pin
	$(if $(VALE_SHA256),,$(error Vale has no pinned release asset for $(PLATFORM)))
	@set -e; \
	tmp=; \
	trap 'rm -rf "$$tmp"' EXIT HUP INT TERM; \
	tmp=$$(mktemp -d .tools/vale.XXXXXX); \
	curl --fail --silent --show-error --location --output "$$tmp/$(VALE_ASSET)" '$(VALE_URL)'; \
	(cd "$$tmp" && printf '%s  %s\n' '$(VALE_SHA256)' '$(VALE_ASSET)' | shasum -a 256 -c -); \
	tar -xzf "$$tmp/$(VALE_ASSET)" -C "$$tmp" vale; \
	touch "$$tmp/vale"; \
	mv "$$tmp/vale" $@

.tools/styles/Google.pin: FORCE
	@mkdir -p .tools/styles
	@printf '%s %s\n' '$(VALE_GOOGLE_VERSION)' '$(VALE_GOOGLE_SHA256)' | cmp -s - $@ || \
		printf '%s %s\n' '$(VALE_GOOGLE_VERSION)' '$(VALE_GOOGLE_SHA256)' > $@

# Downloads Vale's Google style into .tools/styles/, the StylesPath that
# .vale.ini sets, and checks its SHA-256 before it extracts anything. Replaces
# the previous style only when every command succeeds.
.tools/styles/Google: .tools/styles/Google.pin
	@set -e; \
	tmp=; \
	trap 'rm -rf "$$tmp"' EXIT HUP INT TERM; \
	tmp=$$(mktemp -d .tools/styles/Google.XXXXXX); \
	curl --fail --silent --show-error --location --output "$$tmp/Google.zip" '$(VALE_GOOGLE_URL)'; \
	(cd "$$tmp" && printf '%s  %s\n' '$(VALE_GOOGLE_SHA256)' 'Google.zip' | shasum -a 256 -c -); \
	unzip -q "$$tmp/Google.zip" -d "$$tmp"; \
	touch "$$tmp/Google"; \
	rm -rf $@; \
	mv "$$tmp/Google" $@

FORCE:

MAKEFLAGS += --no-builtin-rules
MAKEFLAGS += --warn-undefined-variables
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
ALL_TARGETS := $(shell grep -E -o ^[0-9A-Za-z_-]+: $(MAKEFILE_LIST) | sed 's/://')
.PHONY: $(ALL_TARGETS)
.DEFAULT_GOAL := help

all: check_for_updates format lint build dive trivy pip_licenses test install ## Check for updates, format, lint, build, scan image, check licenses, test, and install

actionlint: ## Lint GitHub Actions workflow files
	@echo -e "\033[36m$@\033[0m"
	@./tools/actionlint.sh

build: ## Build an image from a Dockerfile
	@echo -e "\033[36m$@\033[0m"
	@./tools/build.sh ghcr.io/shakiyam/oci-cli

check_for_action_updates: ## Check for GitHub Actions updates
	@echo -e "\033[36m$@\033[0m"
	@./tools/check_for_action_updates.sh actions/checkout
	@./tools/check_for_action_updates.sh docker/build-push-action
	@./tools/check_for_action_updates.sh docker/login-action
	@./tools/check_for_action_updates.sh docker/setup-buildx-action
	@./tools/check_for_action_updates.sh docker/setup-qemu-action

check_for_library_updates: ## Check for library updates
	@echo -e "\033[36m$@\033[0m"
	@./tools/pip-compile.sh --upgrade --strip-extras

check_for_updates: check_for_action_updates check_for_library_updates ## Check for updates to all dependencies

check_local_image:
	@./tools/check_local_image.sh ghcr.io/shakiyam/oci-cli

dive: build ## Analyze Docker image layers
	@echo -e "\033[36m$@\033[0m"
	@./tools/dive.sh --ci ghcr.io/shakiyam/oci-cli:latest | awk '/Inefficient Files:/{skip=1} /Results:/{skip=0} !skip'

# --space-redirects=false writes redirects like shfmt does (>/dev/null); dockerfmt 1.0 adds a space by default
dockerfmt: ## Format Dockerfile
	@echo -e "\033[36m$@\033[0m"
	@./tools/dockerfmt.sh -i 2 -n --space-redirects=false -w Dockerfile

format: dockerfmt shfmt yamlfmt ## Run all formatting

hadolint: ## Lint Dockerfile
	@echo -e "\033[36m$@\033[0m"
	@./tools/hadolint.sh Dockerfile

help: ## Print this help
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Targets:'
	@awk 'BEGIN {FS = ":.*?## "} /^[0-9A-Za-z_-]+:.*?## / {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

install: ## Install OCI CLI
	@echo -e "\033[36m$@\033[0m"
	@sudo cp oci /usr/local/bin/oci
	@sudo chmod +x /usr/local/bin/oci

lint: actionlint hadolint markdownlint shellcheck zizmor ## Run all linting

markdownlint: ## Lint Markdown files
	@echo -e "\033[36m$@\033[0m"
	@./tools/markdownlint-cli2.sh "*.md"

# Weak copyleft (e.g. MPL 2.0, LGPL) is allowed for unmodified dependencies;
# --with-system keeps pip-licenses' own dependencies, which the application may share, in the check
pip_licenses: check_local_image ## Check licenses of Python dependencies
	@echo -e "\033[36m$@\033[0m"
	@./tools/pip_licenses.sh ghcr.io/shakiyam/oci-cli --with-system --allow-only="Apache License 2.0;Apache Software License;Apache-2.0;Apache-2.0 AND MIT;Apache-2.0 OR BSD-3-Clause;BSD License;BSD-3-Clause;GNU Lesser General Public License v2 or later (LGPLv2+);MIT;MIT License;MIT-0;Mozilla Public License 2.0 (MPL 2.0);PSF-2.0;Python Software Foundation License"

shellcheck: ## Lint shell scripts
	@echo -e "\033[36m$@\033[0m"
	@./tools/shellcheck.sh oci ./*.sh tools/*.sh

shfmt: ## Format shell scripts
	@echo -e "\033[36m$@\033[0m"
	@./tools/shfmt.sh -l -w -i 2 -ci -bn oci ./*.sh tools/*.sh

test: check_local_image ## Test OCI CLI
	@echo -e "\033[36m$@\033[0m"
	@./test_oci_cli.sh

# pip's bundled SBOM lists setuptools 70.3.0 for its vendored pkg_resources, which trivy flags as CVE-2025-47273
# although pip does not ship the vulnerable setuptools/package_index.py; skip the SBOM until pip fixes it
trivy: build ## Scan Docker image for vulnerabilities
	@echo -e "\033[36m$@\033[0m"
	@./tools/trivy.sh image --quiet --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --skip-files /usr/local/lib/python3.12/site-packages/pip/_vendor/bom.cdx.json ghcr.io/shakiyam/oci-cli | sed -n '/^Total:/,$$p'

# --image-src remote skips a same-named local build, which trivy prefers by default
trivy_published: ## Scan published Docker image for vulnerabilities
	@echo -e "\033[36m$@\033[0m"
	@./tools/trivy.sh image --quiet --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --skip-files /usr/local/lib/python3.12/site-packages/pip/_vendor/bom.cdx.json --image-src remote ghcr.io/shakiyam/oci-cli:latest | sed -n '/^Total:/,$$p'

yamlfmt: ## Format YAML files
	@echo -e "\033[36m$@\033[0m"
	@./tools/yamlfmt.sh .github/zizmor.yml .github/workflows/*.yml

zizmor: ## Lint GitHub Actions workflows for security issues
	@echo -e "\033[36m$@\033[0m"
	@./tools/zizmor.sh --strict-collection --persona=auditor .

.PHONY: build help clean _restore-submodule

# Default MATLAB version
MATLAB_VERSION ?= r2025b
# Extract MCR suffix from MATLAB_VERSION (e.g., r2025b -> 2025b)
MCR_SUFFIX ?= $(patsubst r%,%,$(MATLAB_VERSION))
# STRATfinder git ref to checkout: branch (default master), tag, or commit SHA
STRATFINDER_REF ?= master
IMAGE_NAME ?= stratfinder
PATCH_DIR ?= patches

help:
	@echo "STRATfinder Docker Build Targets"
	@echo "=================================="
	@echo ""
	@echo "Usage: make [target] [STRATFINDER_REF=tag|sha] [MATLAB_VERSION=version] [IMAGE_NAME=name]"
	@echo ""
	@echo "Targets:"
	@echo "  build       Checkout STRATFINDER_REF and build Docker image"
	@echo "  clean       Remove built Docker image"
	@echo "  help        Show this help message"
	@echo ""
	@echo "Examples:"
	@echo "  make build                                   # Build with default $(STRATFINDER_REF)"
	@echo "  make build STRATFINDER_REF=master           # Build from current master HEAD"
	@echo "  make build STRATFINDER_REF=v2025.10         # Build with a specific tag"
	@echo "  make build STRATFINDER_REF=e0c6239          # Build with a specific commit SHA"
	@echo "  make build MATLAB_VERSION=r2024b            # Build with MATLAB r2024b"
	@echo ""

_restore-submodule:
	@echo "Restoring submodule branch: stratfinder/master"
	@git -C stratfinder reset --hard HEAD >/dev/null 2>&1 || true
	@git -C stratfinder clean -fd >/dev/null 2>&1 || true
	@git -C stratfinder checkout master >/dev/null
	@git -C stratfinder reset --hard master >/dev/null 2>&1 || true
	@git -C stratfinder clean -fd >/dev/null 2>&1 || true

build:
	@set -e; \
	cleanup() { \
		$(MAKE) --no-print-directory _restore-submodule; \
	}; \
	trap cleanup EXIT; \
	echo "Checking out STRATfinder ref: $(STRATFINDER_REF)"; \
	git -C stratfinder checkout $(STRATFINDER_REF); \
	if [ -d "$(PATCH_DIR)" ]; then \
		patch_files="$$(find "$(PATCH_DIR)" -maxdepth 1 -type f -name '*.patch' -printf '%f\n' | sort -V)"; \
		if [ -n "$$patch_files" ]; then \
			expected=0; \
			for patch_file in $$patch_files; do \
				patch_num="$${patch_file%.patch}"; \
				case "$$patch_num" in ''|*[!0-9]*) \
					echo "Invalid patch filename (must be numeric): $$patch_file"; \
					exit 1; \
					;; \
				esac; \
				if [ "$$patch_num" -ne "$$expected" ]; then \
					echo "Patch numbering must be consecutive starting at 0: expected $$expected.patch, found $$patch_file"; \
					exit 1; \
				fi; \
				expected=$$((expected + 1)); \
			done; \
			for patch_file in $$patch_files; do \
				patch_path="../$(PATCH_DIR)/$$patch_file"; \
				if git -C stratfinder apply --check "$$patch_path"; then \
					git -C stratfinder apply "$$patch_path"; \
				elif git -C stratfinder apply --reverse --check "$$patch_path"; then \
					:; \
				else \
					echo "Failed to apply patch: $$patch_file"; \
					exit 1; \
				fi; \
			done; \
		fi; \
	fi; \
	STRATFINDER_VERSION="$$(git -C stratfinder describe --tags --always 2>/dev/null || echo unknown)"; \
	IMAGE_TAG="$$STRATFINDER_VERSION-$(MATLAB_VERSION)"; \
	echo "Building Docker image: $(IMAGE_NAME):$$IMAGE_TAG"; \
	echo "  STRATfinder ref:     $(STRATFINDER_REF)"; \
	echo "  STRATfinder version: $$STRATFINDER_VERSION"; \
	echo "  MATLAB version:      $(MATLAB_VERSION)"; \
	docker build \
		--build-arg MATLAB_VERSION=$(MATLAB_VERSION) \
		--build-arg MCR_SUFFIX=$(MCR_SUFFIX) \
		--build-arg STRATFINDER_VERSION=$$STRATFINDER_VERSION \
		-t $(IMAGE_NAME):$$IMAGE_TAG \
		-t $(IMAGE_NAME):latest \
		-f Dockerfile \
		.; \
	echo "Build complete: $(IMAGE_NAME):$$IMAGE_TAG"

clean:
	@if [ -n "$(IMAGE_TAG)" ]; then \
		if docker image inspect $(IMAGE_NAME):$(IMAGE_TAG) >/dev/null 2>&1; then \
			echo "Removing Docker image: $(IMAGE_NAME):$(IMAGE_TAG)"; \
			docker rmi $(IMAGE_NAME):$(IMAGE_TAG); \
		else \
			echo "Image not found, skipping: $(IMAGE_NAME):$(IMAGE_TAG)"; \
		fi; \
	else \
		echo "IMAGE_TAG not set; skipping removal of $(IMAGE_NAME):<tag>"; \
	fi
	@if docker image inspect $(IMAGE_NAME):latest >/dev/null 2>&1; then \
		echo "Removing Docker image: $(IMAGE_NAME):latest"; \
		docker rmi $(IMAGE_NAME):latest; \
	else \
		echo "Image not found, skipping: $(IMAGE_NAME):latest"; \
	fi
	@echo "Clean complete"

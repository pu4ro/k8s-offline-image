# Kubernetes Offline Image Manager
# Usage: make download K8S_VERSION=1.28.0

# Load environment variables from .env file
ifneq (,$(wildcard .env))
    include .env
    export
endif

# Load local overrides if exists (this file is gitignored)
ifneq (,$(wildcard .env.local))
    include .env.local
    export
endif

# Directories
SCRIPTS_DIR := scripts
OUTPUT_DIR := output
IMAGES_DIR := $(OUTPUT_DIR)/images

# Output tar file
TAR_FILE := $(OUTPUT_DIR)/k8s-images-v$(K8S_VERSION).tar

.PHONY: all download save retag push clean help

# Default target
all: download save

# Download Kubernetes images
download:
	@echo "Downloading Kubernetes $(K8S_VERSION) images..."
	@mkdir -p $(IMAGES_DIR)
	@bash $(SCRIPTS_DIR)/download-images.sh $(K8S_VERSION)

# Save images to tar file
save:
	@echo "Saving images to tar file..."
	@mkdir -p $(OUTPUT_DIR)
	@bash $(SCRIPTS_DIR)/save-images.sh $(K8S_VERSION) $(TAR_FILE)

# Retag images for private registry
retag:
	@echo "Retagging images for $(PRIVATE_REGISTRY)..."
	@bash $(SCRIPTS_DIR)/retag-images.sh $(K8S_VERSION) $(PRIVATE_REGISTRY)

# Push images to private registry
push:
	@echo "Pushing images to $(PRIVATE_REGISTRY)..."
	@bash $(SCRIPTS_DIR)/push-images.sh $(K8S_VERSION) $(PRIVATE_REGISTRY)

# Clean generated files
clean:
	@echo "Cleaning up..."
	@rm -rf $(OUTPUT_DIR)
	@docker images | grep -E 'k8s.gcr.io|registry.k8s.io|quay.io/coreos/flannel' | awk '{print $$1":"$$2}' | xargs -r docker rmi -f 2>/dev/null || true
	@echo "Cleanup complete"

# Show help
help:
	@echo "========================================================================================================="
	@echo "Kubernetes Offline Image Manager"
	@echo "========================================================================================================="
	@echo ""
	@echo "TARGETS:"
	@echo "  all       - Download images and save to tar file (default K8S version: $(K8S_VERSION))"
	@echo "  download  - Download Kubernetes images from registry"
	@echo "  save      - Save downloaded images to tar file"
	@echo "  retag     - Retag images for private registry"
	@echo "  push      - Push retagged images to private registry"
	@echo "  clean     - Remove generated files and downloaded images"
	@echo "  help      - Show this help message"
	@echo ""
	@echo "VARIABLES:"
	@echo "  K8S_VERSION       - Kubernetes version (default: $(K8S_VERSION))"
	@echo "  PRIVATE_REGISTRY  - Private registry URL (default: $(PRIVATE_REGISTRY))"
	@echo ""
	@echo "BASIC USAGE:"
	@echo "  make all                                            # Use default version $(K8S_VERSION)"
	@echo "  make all K8S_VERSION=1.28.0                         # Specify version"
	@echo "  make download K8S_VERSION=1.29.0                    # Download only"
	@echo "  make save K8S_VERSION=1.29.0                        # Save to tar only"
	@echo ""
	@echo "PRIVATE REGISTRY WORKFLOW:"
	@echo "  make retag K8S_VERSION=1.34.1 PRIVATE_REGISTRY=harbor.company.com/k8s"
	@echo "  make push K8S_VERSION=1.34.1 PRIVATE_REGISTRY=harbor.company.com/k8s"
	@echo ""
	@echo "ENVIRONMENT VARIABLES:"
	@echo "  You can customize component versions by:"
	@echo "  1. Editing .env file"
	@echo "  2. Creating .env.local file (gitignored)"
	@echo "  3. Setting environment variables before make"
	@echo ""
	@echo "  Available environment variables:"
	@echo "    K8S_REGISTRY, FLANNEL_REGISTRY"
	@echo "    PAUSE_VERSION, ETCD_VERSION, COREDNS_VERSION"
	@echo "    FLANNEL_VERSION, FLANNEL_CNI_VERSION"
	@echo "    WEBHOOK_CERTGEN_VERSION, KUBE_STATE_METRICS_VERSION"
	@echo "    METRICS_SERVER_VERSION, NFD_VERSION"
	@echo ""
	@echo "  Example:"
	@echo "    export PAUSE_VERSION=3.9"
	@echo "    export ETCD_VERSION=3.5.10-0"
	@echo "    make all"
	@echo ""
	@echo "INCLUDED IMAGES:"
	@echo "  Core: kube-apiserver, kube-controller-manager, kube-scheduler, kube-proxy, pause, etcd, coredns"
	@echo "  CNI:  flannel, flannel-cni-plugin"
	@echo "  Add:  ingress-nginx webhook-certgen, kube-state-metrics, metrics-server, node-feature-discovery"
	@echo ""
	@echo "OUTPUT:"
	@echo "  Tar file location: output/k8s-images-v{K8S_VERSION}.tar"
	@echo ""
	@echo "For more details, see README.md"
	@echo "========================================================================================================="

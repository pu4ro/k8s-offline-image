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

.PHONY: all download save load retag push clean help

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

# Load images from tar file
load:
	@echo "Loading images from tar file..."
	@bash $(SCRIPTS_DIR)/load-images.sh $(K8S_VERSION) $(TAR_FILE)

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
	@echo "================================================================================================================"
	@echo "  Kubernetes Offline Image Manager"
	@echo "================================================================================================================"
	@echo ""
	@echo "AVAILABLE TARGETS:"
	@echo "  all       Download images and save to tar file (default)"
	@echo "  download  Download Kubernetes images from registry"
	@echo "  save      Save downloaded images to tar file"
	@echo "  load      Load images from tar file into Docker"
	@echo "  retag     Retag images for private registry"
	@echo "  push      Push retagged images to private registry"
	@echo "  clean     Remove generated files and downloaded images"
	@echo "  help      Show this help message"
	@echo ""
	@echo "CONFIGURATION:"
	@echo "  K8S_VERSION       Current: $(K8S_VERSION)"
	@echo "  PRIVATE_REGISTRY  Current: $(PRIVATE_REGISTRY)"
	@echo ""
	@echo "QUICK START:"
	@echo "  # Download and save images (default version)"
	@echo "  $$ make all"
	@echo ""
	@echo "  # Specify Kubernetes version"
	@echo "  $$ make all K8S_VERSION=1.28.0"
	@echo ""
	@echo "COMMON WORKFLOWS:"
	@echo ""
	@echo "  1. Download images for offline installation:"
	@echo "     $$ make all K8S_VERSION=1.34.1"
	@echo "     → Output: output/k8s-images-v1.34.1.tar"
	@echo ""
	@echo "  2. Push to private registry:"
	@echo "     $$ make retag K8S_VERSION=1.34.1 PRIVATE_REGISTRY=harbor.company.com/k8s"
	@echo "     $$ make push K8S_VERSION=1.34.1 PRIVATE_REGISTRY=harbor.company.com/k8s"
	@echo ""
	@echo "  3. Download only (without creating tar):"
	@echo "     $$ make download K8S_VERSION=1.29.0"
	@echo ""
	@echo "  4. Load images from tar file (offline environment):"
	@echo "     $$ make load K8S_VERSION=1.34.1"
	@echo "     → Loads images from: output/k8s-images-v1.34.1.tar"
	@echo ""
	@echo "CUSTOMIZING VERSIONS:"
	@echo "  Edit .env file or create .env.local for local overrides:"
	@echo ""
	@echo "  # .env.local"
	@echo "  K8S_VERSION=1.28.0"
	@echo "  PAUSE_VERSION=3.9"
	@echo "  ETCD_VERSION=3.5.10-0"
	@echo "  COREDNS_VERSION=v1.10.1"
	@echo ""
	@echo "  Available variables:"
	@echo "    Core: K8S_VERSION, PAUSE_VERSION, ETCD_VERSION, COREDNS_VERSION"
	@echo "    CNI:  FLANNEL_VERSION, FLANNEL_CNI_VERSION"
	@echo "    Add:  WEBHOOK_CERTGEN_VERSION, KUBE_STATE_METRICS_VERSION,"
	@echo "          METRICS_SERVER_VERSION, NFD_VERSION"
	@echo ""
	@echo "INCLUDED IMAGES:"
	@echo "  Core Components:"
	@echo "    - kube-apiserver, kube-controller-manager, kube-scheduler"
	@echo "    - kube-proxy, pause, etcd, coredns"
	@echo ""
	@echo "  CNI Plugin:"
	@echo "    - flannel, flannel-cni-plugin"
	@echo ""
	@echo "  Additional Components:"
	@echo "    - ingress-nginx kube-webhook-certgen"
	@echo "    - kube-state-metrics"
	@echo "    - metrics-server"
	@echo "    - node-feature-discovery"
	@echo ""
	@echo "For detailed documentation, see README.md"
	@echo "================================================================================================================"

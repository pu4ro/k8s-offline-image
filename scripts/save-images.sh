#!/bin/bash

set -e

# Load environment configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source .env file and export all variables
set -a
source "${SCRIPT_DIR}/../.env"
set +a

# Load local overrides if exists
if [ -f "${SCRIPT_DIR}/../.env.local" ]; then
    set -a
    source "${SCRIPT_DIR}/../.env.local"
    set +a
fi

# Check if arguments are provided
if [ -z "$2" ]; then
    echo "Error: Missing arguments"
    echo "Usage: $0 <k8s-version> <output-tar-file>"
    exit 1
fi

# Override K8S_VERSION if provided as argument
if [ -n "$1" ]; then
    K8S_VERSION=$1
fi

OUTPUT_TAR=$2

echo "================================================"
echo "Saving Kubernetes v${K8S_VERSION} images to tar"
echo "================================================"

# Core Kubernetes components
declare -a CORE_IMAGES=(
    "${K8S_REGISTRY}/kube-apiserver:v${K8S_VERSION}"
    "${K8S_REGISTRY}/kube-controller-manager:v${K8S_VERSION}"
    "${K8S_REGISTRY}/kube-scheduler:v${K8S_VERSION}"
    "${K8S_REGISTRY}/kube-proxy:v${K8S_VERSION}"
    "${K8S_REGISTRY}/pause:${PAUSE_VERSION}"
    "${K8S_REGISTRY}/etcd:${ETCD_VERSION}"
    "${K8S_REGISTRY}/coredns/coredns:${COREDNS_VERSION}"
)

# CNI Plugin - Flannel
declare -a CNI_IMAGES=(
    "${FLANNEL_REGISTRY}/flannel:${FLANNEL_VERSION}"
    "${FLANNEL_REGISTRY}/flannel-cni-plugin:${FLANNEL_CNI_VERSION}"
)

# Additional components
declare -a ADDITIONAL_IMAGES=(
    "${K8S_REGISTRY}/ingress-nginx/kube-webhook-certgen:${WEBHOOK_CERTGEN_VERSION}"
    "${K8S_REGISTRY}/kube-state-metrics/kube-state-metrics:${KUBE_STATE_METRICS_VERSION}"
    "${K8S_REGISTRY}/metrics-server/metrics-server:${METRICS_SERVER_VERSION}"
    "${K8S_REGISTRY}/nfd/node-feature-discovery:${NFD_VERSION}"
)

# Combine all images
ALL_IMAGES=("${CORE_IMAGES[@]}" "${CNI_IMAGES[@]}" "${ADDITIONAL_IMAGES[@]}")

echo ""
echo "Saving ${#ALL_IMAGES[@]} images to ${OUTPUT_TAR}..."
echo ""

# Save all images to a single tar file
if docker save -o "${OUTPUT_TAR}" "${ALL_IMAGES[@]}"; then
    echo ""
    echo "================================================"
    echo "Successfully saved images to ${OUTPUT_TAR}"
    echo "================================================"
    echo ""

    # Show file size
    SIZE=$(du -h "${OUTPUT_TAR}" | cut -f1)
    echo "File size: ${SIZE}"
    echo "Location: ${OUTPUT_TAR}"
else
    echo "✗ Failed to save images"
    exit 1
fi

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
    echo "Usage: $0 <k8s-version> <private-registry>"
    echo "Example: $0 1.28.0 myregistry.com:5000"
    exit 1
fi

# Override K8S_VERSION if provided as argument
if [ -n "$1" ]; then
    K8S_VERSION=$1
fi

PRIVATE_REGISTRY=$2

echo "================================================"
echo "Pushing images to private registry"
echo "Target registry: ${PRIVATE_REGISTRY}"
echo "================================================"

# Define target images
declare -a TARGET_IMAGES=(
    "${PRIVATE_REGISTRY}/kube-apiserver:v${K8S_VERSION}"
    "${PRIVATE_REGISTRY}/kube-controller-manager:v${K8S_VERSION}"
    "${PRIVATE_REGISTRY}/kube-scheduler:v${K8S_VERSION}"
    "${PRIVATE_REGISTRY}/kube-proxy:v${K8S_VERSION}"
    "${PRIVATE_REGISTRY}/pause:${PAUSE_VERSION}"
    "${PRIVATE_REGISTRY}/etcd:${ETCD_VERSION}"
    "${PRIVATE_REGISTRY}/coredns:${COREDNS_VERSION}"
    "${PRIVATE_REGISTRY}/flannel:${FLANNEL_VERSION}"
    "${PRIVATE_REGISTRY}/flannel-cni-plugin:${FLANNEL_CNI_VERSION}"
    "${PRIVATE_REGISTRY}/kube-webhook-certgen:${WEBHOOK_CERTGEN_VERSION}"
    "${PRIVATE_REGISTRY}/kube-state-metrics:${KUBE_STATE_METRICS_VERSION}"
    "${PRIVATE_REGISTRY}/metrics-server:${METRICS_SERVER_VERSION}"
    "${PRIVATE_REGISTRY}/node-feature-discovery:${NFD_VERSION}"
)

# Push all images
TOTAL=${#TARGET_IMAGES[@]}
CURRENT=0
FAILED_IMAGES=()

echo ""
for image in "${TARGET_IMAGES[@]}"; do
    CURRENT=$((CURRENT + 1))
    echo "[${CURRENT}/${TOTAL}] Pushing ${image}..."

    if docker push "${image}"; then
        echo "  ✓ Successfully pushed"
    else
        echo "  ✗ Failed to push"
        FAILED_IMAGES+=("${image}")
    fi
    echo ""
done

echo "================================================"
if [ ${#FAILED_IMAGES[@]} -eq 0 ]; then
    echo "All images pushed successfully!"
    echo "================================================"
    exit 0
else
    echo "Some images failed to push:"
    for failed in "${FAILED_IMAGES[@]}"; do
        echo "  - ${failed}"
    done
    echo "================================================"
    exit 1
fi

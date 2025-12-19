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
echo "Retagging images for private registry"
echo "Target registry: ${PRIVATE_REGISTRY}"
echo "Source registry: ${K8S_REGISTRY}"
echo "================================================"

# Define image mappings: source -> target
declare -A IMAGE_MAP=(
    # Core Kubernetes components
    ["${K8S_REGISTRY}/kube-apiserver:v${K8S_VERSION}"]="${PRIVATE_REGISTRY}/kube-apiserver:v${K8S_VERSION}"
    ["${K8S_REGISTRY}/kube-controller-manager:v${K8S_VERSION}"]="${PRIVATE_REGISTRY}/kube-controller-manager:v${K8S_VERSION}"
    ["${K8S_REGISTRY}/kube-scheduler:v${K8S_VERSION}"]="${PRIVATE_REGISTRY}/kube-scheduler:v${K8S_VERSION}"
    ["${K8S_REGISTRY}/kube-proxy:v${K8S_VERSION}"]="${PRIVATE_REGISTRY}/kube-proxy:v${K8S_VERSION}"
    ["${K8S_REGISTRY}/pause:${PAUSE_VERSION}"]="${PRIVATE_REGISTRY}/pause:${PAUSE_VERSION}"
    ["${K8S_REGISTRY}/etcd:${ETCD_VERSION}"]="${PRIVATE_REGISTRY}/etcd:${ETCD_VERSION}"
    ["${K8S_REGISTRY}/coredns/coredns:${COREDNS_VERSION}"]="${PRIVATE_REGISTRY}/coredns:${COREDNS_VERSION}"

    # Flannel
    ["${FLANNEL_REGISTRY}/flannel:${FLANNEL_VERSION}"]="${PRIVATE_REGISTRY}/flannel:${FLANNEL_VERSION}"
    ["${FLANNEL_REGISTRY}/flannel-cni-plugin:${FLANNEL_CNI_VERSION}"]="${PRIVATE_REGISTRY}/flannel-cni-plugin:${FLANNEL_CNI_VERSION}"

    # Additional components
    ["${K8S_REGISTRY}/ingress-nginx/kube-webhook-certgen:${WEBHOOK_CERTGEN_VERSION}"]="${PRIVATE_REGISTRY}/kube-webhook-certgen:${WEBHOOK_CERTGEN_VERSION}"
    ["${K8S_REGISTRY}/kube-state-metrics/kube-state-metrics:${KUBE_STATE_METRICS_VERSION}"]="${PRIVATE_REGISTRY}/kube-state-metrics:${KUBE_STATE_METRICS_VERSION}"
    ["${K8S_REGISTRY}/metrics-server/metrics-server:${METRICS_SERVER_VERSION}"]="${PRIVATE_REGISTRY}/metrics-server:${METRICS_SERVER_VERSION}"
    ["${K8S_REGISTRY}/nfd/node-feature-discovery:${NFD_VERSION}"]="${PRIVATE_REGISTRY}/node-feature-discovery:${NFD_VERSION}"
)

# Retag all images
TOTAL=${#IMAGE_MAP[@]}
CURRENT=0

echo ""
for source in "${!IMAGE_MAP[@]}"; do
    target="${IMAGE_MAP[$source]}"
    CURRENT=$((CURRENT + 1))

    echo "[${CURRENT}/${TOTAL}] Retagging:"
    echo "  From: ${source}"
    echo "  To:   ${target}"

    if docker tag "${source}" "${target}"; then
        echo "  ✓ Success"
    else
        echo "  ✗ Failed to retag ${source}"
        exit 1
    fi
    echo ""
done

echo "================================================"
echo "All images retagged successfully!"
echo "================================================"
echo ""
echo "New images:"
docker images | grep "${PRIVATE_REGISTRY}" | head -20

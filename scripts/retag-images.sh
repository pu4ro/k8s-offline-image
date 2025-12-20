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

# Function to display usage
usage() {
    echo "================================================"
    echo "Kubernetes Offline Image Manager"
    echo "================================================"
    echo ""
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  load <tar-file>           Load images from tar archive"
    echo "  retag [k8s-version]       Retag images for private registry"
    echo "  push                      Push images to private registry"
    echo "  all <tar-file>            Run all operations (load, retag, push)"
    echo ""
    echo "Examples:"
    echo "  $0 load k8s-images-v1.34.1.tar"
    echo "  $0 retag 1.34.1"
    echo "  $0 push"
    echo "  $0 all k8s-images-v1.34.1.tar"
    echo ""
    echo "Environment variables (from .env):"
    echo "  K8S_VERSION:       ${K8S_VERSION}"
    echo "  PRIVATE_REGISTRY:  ${PRIVATE_REGISTRY}"
    echo "================================================"
    exit 1
}

# Function to build image map
build_image_map() {
    declare -gA IMAGE_MAP=(
        # Core Kubernetes components (imageRepository: ${PRIVATE_REGISTRY}/kubernetes)
        ["${K8S_REGISTRY}/kube-apiserver:v${K8S_VERSION}"]="${PRIVATE_REGISTRY}/kubernetes/kube-apiserver:v${K8S_VERSION}"
        ["${K8S_REGISTRY}/kube-controller-manager:v${K8S_VERSION}"]="${PRIVATE_REGISTRY}/kubernetes/kube-controller-manager:v${K8S_VERSION}"
        ["${K8S_REGISTRY}/kube-scheduler:v${K8S_VERSION}"]="${PRIVATE_REGISTRY}/kubernetes/kube-scheduler:v${K8S_VERSION}"
        ["${K8S_REGISTRY}/kube-proxy:v${K8S_VERSION}"]="${PRIVATE_REGISTRY}/kubernetes/kube-proxy:v${K8S_VERSION}"
        ["${K8S_REGISTRY}/pause:${PAUSE_VERSION}"]="${PRIVATE_REGISTRY}/kubernetes/pause:${PAUSE_VERSION}"
        ["${K8S_REGISTRY}/etcd:${ETCD_VERSION}"]="${PRIVATE_REGISTRY}/kubernetes/etcd:${ETCD_VERSION}"

        # CoreDNS (dns.imageRepository: ${PRIVATE_REGISTRY}/kubernetes/coredns)
        ["${K8S_REGISTRY}/coredns/coredns:${COREDNS_VERSION}"]="${PRIVATE_REGISTRY}/kubernetes/coredns/coredns:${COREDNS_VERSION}"

        # Flannel
        ["${FLANNEL_REGISTRY}/flannel:${FLANNEL_VERSION}"]="${PRIVATE_REGISTRY}/flannel:${FLANNEL_VERSION}"
        ["${FLANNEL_REGISTRY}/flannel-cni-plugin:${FLANNEL_CNI_VERSION}"]="${PRIVATE_REGISTRY}/flannel-cni-plugin:${FLANNEL_CNI_VERSION}"

        # Additional components
        ["${K8S_REGISTRY}/ingress-nginx/kube-webhook-certgen:${WEBHOOK_CERTGEN_VERSION}"]="${PRIVATE_REGISTRY}/kube-webhook-certgen:${WEBHOOK_CERTGEN_VERSION}"
        ["${K8S_REGISTRY}/kube-state-metrics/kube-state-metrics:${KUBE_STATE_METRICS_VERSION}"]="${PRIVATE_REGISTRY}/kube-state-metrics:${KUBE_STATE_METRICS_VERSION}"
        ["${K8S_REGISTRY}/metrics-server/metrics-server:${METRICS_SERVER_VERSION}"]="${PRIVATE_REGISTRY}/metrics-server:${METRICS_SERVER_VERSION}"
        ["${K8S_REGISTRY}/nfd/node-feature-discovery:${NFD_VERSION}"]="${PRIVATE_REGISTRY}/node-feature-discovery:${NFD_VERSION}"
    )
}

# Function to load images from tar
load_images() {
    local tar_file=$1

    if [ -z "$tar_file" ]; then
        echo "Error: tar file not specified"
        echo "Usage: $0 load <tar-file>"
        exit 1
    fi

    if [ ! -f "$tar_file" ]; then
        echo "Error: tar file not found: $tar_file"
        exit 1
    fi

    echo "================================================"
    echo "Loading images from archive"
    echo "Archive: ${tar_file}"
    echo "================================================"
    echo ""

    if docker load -i "$tar_file"; then
        echo ""
        echo "================================================"
        echo "Images loaded successfully!"
        echo "================================================"
        echo ""
        echo "Loaded images:"
        docker images --format "table {{.Repository}}:{{.Tag}}\t{{.Size}}\t{{.CreatedAt}}" | head -20
    else
        echo "Error: Failed to load images from $tar_file"
        exit 1
    fi
}

# Function to retag images
retag_images() {
    build_image_map

    echo "================================================"
    echo "Retagging images for private registry"
    echo "Target registry: ${PRIVATE_REGISTRY}"
    echo "Source registry: ${K8S_REGISTRY}"
    echo "K8s version: ${K8S_VERSION}"
    echo "================================================"

    TOTAL=${#IMAGE_MAP[@]}
    CURRENT=0

    echo ""
    for source in "${!IMAGE_MAP[@]}"; do
        target="${IMAGE_MAP[$source]}"
        CURRENT=$((CURRENT + 1))

        echo "[${CURRENT}/${TOTAL}] Retagging:"
        echo "  From: ${source}"
        echo "  To:   ${target}"

        # Check if source and target are the same
        if [ "${source}" == "${target}" ]; then
            echo "  ⊘ Skipped (source and target are identical)"
            echo ""
            continue
        fi

        # Check if source registry already matches PRIVATE_REGISTRY
        if [[ "${source}" == "${PRIVATE_REGISTRY}"* ]]; then
            echo "  ⊘ Skipped (already using private registry)"
            echo ""
            continue
        fi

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
    echo "Retagged images:"
    docker images | grep "${PRIVATE_REGISTRY}" | head -20
}

# Function to push images
push_images() {
    build_image_map

    echo "================================================"
    echo "Pushing images to private registry"
    echo "Target registry: ${PRIVATE_REGISTRY}"
    echo "================================================"

    # Get unique list of target images
    declare -a TARGET_IMAGES
    for target in "${IMAGE_MAP[@]}"; do
        TARGET_IMAGES+=("$target")
    done

    TOTAL=${#TARGET_IMAGES[@]}
    CURRENT=0

    echo ""
    for target in "${TARGET_IMAGES[@]}"; do
        CURRENT=$((CURRENT + 1))

        echo "[${CURRENT}/${TOTAL}] Pushing: ${target}"

        if docker push "${target}"; then
            echo "  ✓ Success"
        else
            echo "  ✗ Failed to push ${target}"
            exit 1
        fi
        echo ""
    done

    echo "================================================"
    echo "All images pushed successfully!"
    echo "================================================"
}

# Main script logic
COMMAND=$1

case "$COMMAND" in
    load)
        TAR_FILE=$2
        load_images "$TAR_FILE"
        ;;
    retag)
        # Override K8S_VERSION if provided as argument
        if [ -n "$2" ]; then
            K8S_VERSION=$2
        fi
        retag_images
        ;;
    push)
        push_images
        ;;
    all)
        TAR_FILE=$2
        # Override K8S_VERSION if provided as third argument
        if [ -n "$3" ]; then
            K8S_VERSION=$3
        fi
        load_images "$TAR_FILE"
        echo ""
        retag_images
        echo ""
        push_images
        ;;
    *)
        usage
        ;;
esac

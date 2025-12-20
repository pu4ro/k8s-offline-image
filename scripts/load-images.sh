#!/bin/bash

# ============================================================================
# Kubernetes Image Load Script
# ============================================================================
# Description: tar 파일에서 Docker 이미지를 로드합니다
# Usage: ./load-images.sh <k8s_version> [tar_file_path]
# ============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored messages
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if version is provided
if [ $# -lt 1 ]; then
    print_error "Kubernetes 버전을 지정해야 합니다"
    echo "사용법: $0 <k8s_version> [tar_file_path]"
    echo "예시: $0 1.34.1"
    echo "예시: $0 1.34.1 /path/to/k8s-images-v1.34.1.tar"
    exit 1
fi

K8S_VERSION=$1

# Determine tar file path
if [ $# -ge 2 ]; then
    TAR_FILE=$2
else
    TAR_FILE="output/k8s-images-v${K8S_VERSION}.tar"
fi

# Check if tar file exists
if [ ! -f "${TAR_FILE}" ]; then
    print_error "tar 파일을 찾을 수 없습니다: ${TAR_FILE}"
    exit 1
fi

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    print_error "Docker가 실행되고 있지 않습니다. Docker를 시작한 후 다시 시도하세요."
    exit 1
fi

# Display tar file information
TAR_SIZE=$(du -h "${TAR_FILE}" | cut -f1)
print_info "=================================================="
print_info "Kubernetes 이미지 로드 시작"
print_info "=================================================="
print_info "Kubernetes 버전: ${K8S_VERSION}"
print_info "tar 파일 경로: ${TAR_FILE}"
print_info "tar 파일 크기: ${TAR_SIZE}"
print_info "=================================================="

# Get image count before loading
IMAGES_BEFORE=$(docker images --format "{{.Repository}}:{{.Tag}}" | wc -l)

# Load images from tar file
print_info "tar 파일에서 이미지를 로드하는 중..."
if docker load -i "${TAR_FILE}"; then
    print_success "이미지 로드 완료!"
else
    print_error "이미지 로드 실패!"
    exit 1
fi

# Get image count after loading
IMAGES_AFTER=$(docker images --format "{{.Repository}}:{{.Tag}}" | wc -l)
IMAGES_LOADED=$((IMAGES_AFTER - IMAGES_BEFORE))

print_info "=================================================="
print_success "총 ${IMAGES_LOADED}개의 이미지가 로드되었습니다"
print_info "=================================================="

# Display loaded Kubernetes images
print_info "로드된 Kubernetes 이미지 목록:"
echo ""
docker images --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}" | grep -E "REPOSITORY|registry.k8s.io|flannel|ingress-nginx|kube-state-metrics|metrics-server|node-feature-discovery" || true
echo ""

print_info "=================================================="
print_success "이미지 로드 작업이 완료되었습니다!"
print_info "=================================================="
print_info "다음 단계:"
print_info "1. 로드된 이미지 확인: docker images"
print_info "2. Private registry로 push: make retag && make push"
print_info "3. Kubernetes 클러스터 구축 시작"
print_info "=================================================="

# Kubernetes Offline Image Manager

Kubernetes 특정 버전의 이미지를 다운로드하고 tar 파일로 저장하며, private registry로 retag/push할 수 있는 도구입니다.

## 기능

- Kubernetes core 컴포넌트 이미지 다운로드
- Flannel CNI 플러그인 지원
- 추가 컴포넌트 (ingress-nginx, metrics-server, kube-state-metrics, node-feature-discovery)
- 모든 이미지를 단일 tar 파일로 저장
- Private registry로 이미지 retag 및 push
- 환경 변수를 통한 버전 및 registry 커스터마이징

## 프로젝트 구조

```
.
├── Makefile                    # 메인 빌드 파일
├── .env                        # 환경 변수 및 버전 설정
├── .env.local                  # 로컬 환경 오버라이드 (선택사항, git 제외)
├── scripts/
│   ├── download-images.sh      # 이미지 다운로드 스크립트
│   ├── save-images.sh          # tar 파일 생성 스크립트
│   ├── retag-images.sh         # 이미지 retag 스크립트
│   └── push-images.sh          # 이미지 push 스크립트
└── output/                     # 생성된 tar 파일 저장 위치
```

## 기본 사용법

### 1. 이미지 다운로드 및 tar 파일 생성

```bash
# 기본 버전 (1.34.1) 사용
make all

# 특정 버전 지정
make all K8S_VERSION=1.28.0
```

### 2. 이미지만 다운로드

```bash
make download K8S_VERSION=1.34.1
```

### 3. tar 파일만 생성

```bash
make save K8S_VERSION=1.34.1
```

### 4. Private Registry로 Retag

```bash
make retag K8S_VERSION=1.34.1 PRIVATE_REGISTRY=cr.makina.rocks/external-hub
```

### 5. Private Registry로 Push

```bash
make push K8S_VERSION=1.34.1 PRIVATE_REGISTRY=cr.makina.rocks/external-hub
```

### 6. 정리

```bash
make clean
```

## 버전 커스터마이징

### 방법 1: 환경 변수 사용

```bash
export K8S_VERSION=1.28.0
export PAUSE_VERSION=3.9
export ETCD_VERSION=3.5.10-0
make all
```

### 방법 2: .env.local 파일 생성

`.env.local` 파일을 생성하여 기본 설정을 오버라이드할 수 있습니다:

```bash
cp .env .env.local
# .env.local 파일 편집
```

예시:
```bash
# .env.local
export K8S_VERSION="1.28.0"
export PAUSE_VERSION="3.9"
export COREDNS_VERSION="v1.10.1"
export FLANNEL_REGISTRY="docker.io/flannel"
```

### 방법 3: Makefile 변수로 지정

```bash
make download K8S_VERSION=1.29.0
```

## 지원하는 환경 변수

### Kubernetes 버전
- `K8S_VERSION`: Kubernetes 버전 (기본값: 1.34.1)

### Registry 설정
- `K8S_REGISTRY`: Kubernetes 이미지 registry (기본값: registry.k8s.io)
- `FLANNEL_REGISTRY`: Flannel 이미지 registry (기본값: cr.makina.rocks/external-hub/flannel)

### 컴포넌트 버전
- `PAUSE_VERSION`: pause 이미지 버전 (기본값: 3.10.1)
- `ETCD_VERSION`: etcd 버전 (기본값: 3.6.4-0)
- `COREDNS_VERSION`: CoreDNS 버전 (기본값: v1.12.1)
- `FLANNEL_VERSION`: Flannel 버전 (기본값: v0.22.3)
- `FLANNEL_CNI_VERSION`: Flannel CNI 플러그인 버전 (기본값: v1.2.0)
- `WEBHOOK_CERTGEN_VERSION`: ingress-nginx webhook certgen 버전 (기본값: v1.6.3)
- `KUBE_STATE_METRICS_VERSION`: kube-state-metrics 버전 (기본값: v2.17.0)
- `METRICS_SERVER_VERSION`: metrics-server 버전 (기본값: v0.8.0)
- `NFD_VERSION`: node-feature-discovery 버전 (기본값: v0.17.3)

## 포함된 이미지

### Core Kubernetes 컴포넌트
- kube-apiserver
- kube-controller-manager
- kube-scheduler
- kube-proxy
- pause
- etcd
- coredns

### CNI 플러그인
- flannel
- flannel-cni-plugin

### 추가 컴포넌트
- ingress-nginx kube-webhook-certgen
- kube-state-metrics
- metrics-server
- node-feature-discovery

## 출력 파일

다운로드된 이미지는 다음 위치에 tar 파일로 저장됩니다:

```
output/k8s-images-v{K8S_VERSION}.tar
```

예: `output/k8s-images-v1.34.1.tar`

## 전체 워크플로우 예시

```bash
# 1. Kubernetes 1.34.1 이미지 다운로드 및 tar 파일 생성
make all K8S_VERSION=1.34.1

# 2. Private registry로 retag
make retag K8S_VERSION=1.34.1 PRIVATE_REGISTRY=cr.makina.rocks/external-hub

# 3. Private registry로 push
make push K8S_VERSION=1.34.1 PRIVATE_REGISTRY=cr.makina.rocks/external-hub
```

## 도움말

```bash
make help
```

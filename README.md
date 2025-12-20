# Kubernetes Offline Image Manager

Kubernetes 클러스터 구축에 필요한 이미지를 다운로드하고 tar 파일로 저장하며, private registry로 retag/push할 수 있는 도구입니다.
오프라인 환경 또는 제한된 네트워크 환경에서 Kubernetes 클러스터를 구축할 때 유용합니다.

## 목차

- [기능](#기능)
- [요구사항](#요구사항)
- [프로젝트 구조](#프로젝트-구조)
- [빠른 시작](#빠른-시작)
- [기본 사용법](#기본-사용법)
- [버전 커스터마이징](#버전-커스터마이징)
- [지원하는 환경 변수](#지원하는-환경-변수)
- [포함된 이미지](#포함된-이미지)
- [오프라인 환경에서 사용하기](#오프라인-환경에서-사용하기)
- [전체 워크플로우 예시](#전체-워크플로우-예시)
- [트러블슈팅](#트러블슈팅)

## 기능

- Kubernetes core 컴포넌트 이미지 자동 다운로드
- Flannel CNI 플러그인 지원
- 추가 컴포넌트 (ingress-nginx, metrics-server, kube-state-metrics, node-feature-discovery)
- 모든 이미지를 단일 tar 파일로 압축
- Private registry로 이미지 retag 및 push
- 환경 변수를 통한 버전 및 registry 유연한 커스터마이징
- .env 파일을 통한 설정 관리

## 요구사항

- Docker 20.10 이상
- Bash 4.0 이상
- Make
- 충분한 디스크 공간 (약 5-10GB, 버전에 따라 다름)
- 인터넷 연결 (이미지 다운로드 시)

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
    └── k8s-images-v{VERSION}.tar
```

## 빠른 시작

```bash
# 1. 저장소 클론
git clone <repository-url>
cd k8s-offline-image

# 2. 도움말 확인
make help

# 3. 이미지 다운로드 및 tar 파일 생성 (기본 버전: 1.34.1)
make all

# 4. 특정 버전 지정
make all K8S_VERSION=1.28.0

# 5. 생성된 tar 파일 확인
ls -lh output/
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

### 4. tar 파일에서 이미지 로드

```bash
# 기본 버전 (1.34.1) tar 파일에서 로드
make load

# 특정 버전의 tar 파일에서 로드
make load K8S_VERSION=1.34.1

# 커스텀 경로의 tar 파일에서 로드
make load K8S_VERSION=1.34.1 TAR_FILE=/path/to/k8s-images-v1.34.1.tar
```

### 5. Private Registry로 Retag

```bash
make retag K8S_VERSION=1.34.1 PRIVATE_REGISTRY=cr.makina.rocks/external-hub
```

### 6. Private Registry로 Push

```bash
make push K8S_VERSION=1.34.1 PRIVATE_REGISTRY=cr.makina.rocks/external-hub
```

### 7. 정리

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

## 오프라인 환경에서 사용하기

### 1단계: 인터넷 연결된 환경에서 이미지 다운로드

```bash
# 이미지 다운로드 및 tar 파일 생성
make all K8S_VERSION=1.34.1

# tar 파일 확인
ls -lh output/k8s-images-v1.34.1.tar
```

### 2단계: 오프라인 환경으로 tar 파일 전송

```bash
# USB, SCP, 또는 다른 방법으로 tar 파일 전송
scp output/k8s-images-v1.34.1.tar user@offline-server:/path/to/destination/
```

### 3단계: 오프라인 환경에서 이미지 로드

```bash
# 방법 1: Makefile을 사용한 로드 (권장)
make load K8S_VERSION=1.34.1

# 방법 2: Docker 명령어로 직접 로드
docker load -i k8s-images-v1.34.1.tar

# 로드된 이미지 확인
docker images | grep -E 'registry.k8s.io|flannel'
```

### 4단계: (선택사항) Private Registry로 Push

오프라인 환경에 private registry가 있는 경우:

```bash
# 1. 이미지 로드
make load K8S_VERSION=1.34.1
# 또는
docker load -i k8s-images-v1.34.1.tar

# 2. Private registry로 retag
# Makefile이 있는 경우 (권장)
make retag K8S_VERSION=1.34.1 PRIVATE_REGISTRY=harbor.company.com/k8s

# 또는 수동으로
docker tag registry.k8s.io/kube-apiserver:v1.34.1 harbor.company.com/k8s/kube-apiserver:v1.34.1

# 3. Private registry로 push
make push K8S_VERSION=1.34.1 PRIVATE_REGISTRY=harbor.company.com/k8s

# 또는 수동으로
docker push harbor.company.com/k8s/kube-apiserver:v1.34.1
```

## 전체 워크플로우 예시

### 시나리오 1: 오프라인 환경 준비

```bash
# 1. Kubernetes 1.34.1 이미지 다운로드 및 tar 파일 생성
make all K8S_VERSION=1.34.1

# 2. tar 파일을 오프라인 서버로 전송
scp output/k8s-images-v1.34.1.tar user@offline-server:/tmp/

# 3. 오프라인 서버에서 이미지 로드
ssh user@offline-server
make load K8S_VERSION=1.34.1 TAR_FILE=/tmp/k8s-images-v1.34.1.tar
# 또는
docker load -i /tmp/k8s-images-v1.34.1.tar
```

### 시나리오 2: Private Registry로 미러링

```bash
# 1. 이미지 다운로드
make download K8S_VERSION=1.34.1

# 2. Private registry로 retag
make retag K8S_VERSION=1.34.1 PRIVATE_REGISTRY=harbor.company.com/k8s

# 3. Private registry로 push
make push K8S_VERSION=1.34.1 PRIVATE_REGISTRY=harbor.company.com/k8s

# 4. (선택사항) 로컬 이미지 정리
make clean
```

### 시나리오 3: 여러 버전 동시 준비

```bash
# Kubernetes 1.28.0
make all K8S_VERSION=1.28.0

# Kubernetes 1.29.0
make all K8S_VERSION=1.29.0

# Kubernetes 1.30.0
make all K8S_VERSION=1.30.0

# 생성된 tar 파일 확인
ls -lh output/
# output/k8s-images-v1.28.0.tar
# output/k8s-images-v1.29.0.tar
# output/k8s-images-v1.30.0.tar
```

## 트러블슈팅

### 이미지 다운로드 실패

```bash
# 문제: 이미지 다운로드 중 네트워크 오류
# 해결: Docker 재시작 후 재시도
sudo systemctl restart docker
make download K8S_VERSION=1.34.1
```

### 디스크 공간 부족

```bash
# 문제: 디스크 공간 부족 오류
# 해결: 사용하지 않는 Docker 이미지 및 캐시 정리
docker system prune -a --volumes

# 또는 이 프로젝트 관련 이미지만 정리
make clean
```

### 특정 이미지 버전 변경

```bash
# 문제: 특정 컴포넌트의 버전만 변경하고 싶음
# 해결: .env.local 파일 생성 또는 편집
cat > .env.local << EOF
K8S_VERSION=1.34.1
PAUSE_VERSION=3.9
COREDNS_VERSION=v1.11.1
EOF

make all
```

### Private Registry 인증 문제

```bash
# 문제: Private registry에 push할 때 인증 오류
# 해결: Docker login 후 재시도
docker login harbor.company.com
# Username과 Password 입력

make push K8S_VERSION=1.34.1 PRIVATE_REGISTRY=harbor.company.com/k8s
```

### tar 파일 손상 확인

```bash
# tar 파일 무결성 확인
tar -tzf output/k8s-images-v1.34.1.tar > /dev/null && echo "OK" || echo "Corrupted"

# 또는 Docker로 직접 로드 테스트
docker load -i output/k8s-images-v1.34.1.tar
```

### 특정 이미지만 다운로드

```bash
# 문제: 모든 이미지가 아닌 특정 이미지만 다운로드하고 싶음
# 해결: scripts/download-images.sh 파일을 직접 편집하거나 수동으로 다운로드
docker pull registry.k8s.io/kube-apiserver:v1.34.1
docker pull registry.k8s.io/kube-controller-manager:v1.34.1
```

### 이미지 목록 확인

```bash
# 다운로드된 이미지 목록 확인
docker images | grep -E 'registry.k8s.io|flannel'

# tar 파일 안의 이미지 목록 확인 (로드하지 않고)
tar -tf output/k8s-images-v1.34.1.tar | grep "manifest.json" -A 100
```

## 도움말

```bash
# 전체 도움말 보기
make help

# 사용 가능한 타겟 확인
make -pn | grep "^[a-zA-Z]"
```

## 기여

이슈나 개선 사항이 있으시면 Pull Request를 보내주세요.

## 라이선스

이 프로젝트는 MIT 라이선스 하에 배포됩니다.

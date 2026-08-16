# Helm Chart 및 K8s 사용에 필요한 개념 정리

## 1. Helm Chart

- K8s 패키지 매니저. 보통 K8s를 배포할 때 아래와 같은 yaml 파일들을 배포해야 한다.

```
deployment.yaml
service.yaml
configmap.yaml
secret.yaml
pvc.yaml
...
```

- 이러한 파일들을 각각의 환경 (dev, stage, prod...) 마다 설치하려면 복사본이 그만큼 늘어나게 된다.
- 또한 클러스터 배포된 것이 어떤 버전인지 추적이 어렵다.

이를 위해 Helm Chart를 활용한다.

- YAML을 템플릿 하고 (templates 파일에 `deployment.yaml, service.yaml`... 을 저장하고, 변경되어야 하는 변수는 {{ .Values. ... }} 로 저장)
- 환경에 따라 values.yaml 만 다르게 저장하면 된다. 
- 설치된 결과는 Release라는 버전 단위로 추적한다.

### Helm Chart 디렉터리 구조

```
timescaledb/                  ← chart 루트 (chart 이름)
├── Chart.yaml                # chart 메타데이터 (이름, 버전)
├── values.yaml               # 기본 설정값 — 사용자가 오버라이드하는 대상
├── templates/                # K8s 리소스 템플릿들
│   ├── _helpers.tpl          # 재사용 템플릿 조각 (이름 생성 규칙 등)
│   ├── statefulset.yaml
│   ├── service.yaml
│   ├── configmap.yaml
│   └── secret.yaml
└── .helmignore  
```

### 핵심 용어 3가지

- Chart : 템플릿 yaml + 기본값의 묶음
- Values: 템플릿에 주입되는 설정값
- Release: Chart + Values를 클러스터에 설치한 인스턴스

### 동작원리
templates/ 안의 파일에 values.yaml값을 주입하여 값을 렌더링하는 방식으로 사용된다.

### Helm Chart 명령어

```bash
# 1. 렌더링 결과 확인
helm template my-db ./timescaledb -f values-dev.yaml

# 2. 설치
helm install my-db ./timescaledb -f values-dev.yaml -n metrics

# 3. 변경사항 반영
helm upgrade my-db ./timescaledb -f values-dev.yaml -n metrics

# 4. 설치된 release 목록 / 이력
helm list -n metrics
helm history my-db -n metrics

# 5. rollback
helm rollback my-db 1 -n metrics

# 6. 삭제 
helm uninstall my-db -n metrics

# 7. 문법 검사
helm lint ./timescaledb

```

### 기본적인 템플릿 문법

```yaml

# 값 참조
image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"

# 기본값
storageClassName: {{ .Values.storage.className | default "standard" }}

# 조건문

{{- if .Values.metrics.enabled }}
# ... 
{{- end }}

# yaml 블록 통째로 주입
resources:
  {{- toYaml .Values.resources | nindent 2}}

# 내장 객체
  {{ .Release.Name }} # helm install 때 준 release 이름
  {{ .Release.Namespace }} # 설치 네임스페이스
  {{ .Chart.Name }} # Chart.yaml의 name
```

> `{{-` 의 `-`는 앞의 공백/줄바꿈을 제거한다는 의미이다.

### PV/PVC 개념정리

- PV : 클러스터에 존재하는 실제 스토리지 조각
- PVC : 필요한 저장 공간, RW 모드 등 요청사항을 기술한 명세서로, PV와 바인딩을 하는 목적이다. 

#### 예시

**PV 생성**

```yaml
apiVersion: v1
kind: PersistentVolume

metadata:
  name: demo-pv

spec:
  capacity:
    storage: 100Mi
  accessModes:
    - ReadWriteMany # 여러 노드에서 RW 가능
  hostPath:
    path: "/pv/log"
  persistentVolumeReclaimPolicy: Retain # PVC가 삭제되어도 볼륨의 데이터를 보존, 하지만 해당 PV를 다른 PVC가 사용하지 못하고 재사용할려면 수동으로 PV를 반환해야 한다.

```
**PVC 생성**

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata: 
  name: demo-pvc
spec:
  accessModes:
    - ReadWriteMany # pv와 같은 옵션을 써야 bound 가능
  resources:
    requests:
      storage: 50Mi
```

### 기타

- templates 폴더에 service, service-headless가 둘다 있는 이유
  - service는 앱 접속 창구, service-headless는 pod에 고정 DNS 를 부여해줌
  - Headless는 statefulset의 필수 조건이다. 
    - statefulset는 pod에 고정 DNS를 만들어준다 (`spec.serviceName: {{ include "postgresql.fullname" . }}`)
    - 이 DNS를 만들어주는 주체는 Headless Service이다. 
  - service-headless.yaml의 사용처는 db 내부의 Pod를 개별 지목해야 하는 주체들이 쓴다. (replica)
  - service.yaml의 사용처는 springboot jdbc가 연결을 위해 사용한다. 
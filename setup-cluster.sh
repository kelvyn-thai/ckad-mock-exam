#!/usr/bin/env bash
# One-command CKAD mock exam cluster. Needs only Docker, bash and curl on the host.
#   ./setup-cluster.sh            create (safe to re-run)
#   ./setup-cluster.sh --shell    open the exam shell
#   ./setup-cluster.sh --run CMD  run one command in the exam shell
#   ./setup-cluster.sh --delete   remove the cluster
set -euo pipefail

ROOT=$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)
STATE=$ROOT/.state          # kubeconfig, candidate HOME, downloaded kind
CLUSTER=ckad-mock-exam
TOOLS_IMAGE=ckad-mock-exam-tools:1.0.2

KIND_VERSION=v0.33.0
NODE_IMAGE=kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5
KUBECTL_VERSION=v1.37.4
HELM_VERSION=v3.22.2
TRAEFIK_CHART=43.4.0
METRICS_VERSION=v0.9.2

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
step() { printf '[%3ss] %s\n' "$SECONDS" "$*"; }

need_docker() {
  command -v docker >/dev/null 2>&1 || die "docker is not installed. Install Docker Engine (Linux), or Colima / Docker Desktop (macOS)."
  docker info >/dev/null 2>&1 || die "Docker is not reachable. Start it (macOS: 'colima start'), or give your user access to the Docker socket."
}

# kind: use $KIND, else download the pinned release and check it.
find_kind() {
  [ -n "${KIND:-}" ] && return 0
  mkdir -p "$STATE"
  local os arch sum
  os=$(uname -s | tr '[:upper:]' '[:lower:]')
  case $(uname -m) in arm64 | aarch64) arch=arm64 ;; x86_64 | amd64) arch=amd64 ;; *) die "unsupported CPU $(uname -m)" ;; esac
  case $os-$arch in
    darwin-amd64) sum=5a99f26f57246dc9319dd294803313197a0f34d33c525b3ea8b655db5916ece0 ;;
    linux-amd64) sum=aee6151561422756b764a4ae28e7f44cda5af5a9eead3cc9985112b1de8d8e0d ;;
    linux-arm64) sum=20022bee6cfcd5086cb7234d218e3454e6090022f2a8f55d1fa7fcf42c3867a2 ;;
    darwin-arm64) sum=0c8c7dbe5e23594a198b786c4bc13dacc101fa6196b0cb0b23a1ca44e61f4b4f ;;
    *) die "unsupported system $os-$arch" ;;
  esac
  KIND=$STATE/kind-$os-$arch
  [ -x "$KIND" ] && return 0
  command -v curl >/dev/null 2>&1 || die "curl is not installed."
  local url=https://github.com/kubernetes-sigs/kind/releases/download/$KIND_VERSION/kind-$os-$arch
  curl -fsSL --retry 3 -o "$KIND.tmp" "$url" || die "could not download kind from $url"
  local got
  if command -v sha256sum >/dev/null 2>&1; then got=$(sha256sum "$KIND.tmp"); else got=$(shasum -a 256 "$KIND.tmp"); fi
  [ "${got%% *}" = "$sum" ] || die "kind checksum mismatch"
  chmod +x "$KIND.tmp" && mv "$KIND.tmp" "$KIND"
}

build_tools() {
  docker image inspect "$TOOLS_IMAGE" >/dev/null 2>&1 && return 0
  docker build -q -t "$TOOLS_IMAGE" \
    --build-arg KUBECTL_VERSION=$KUBECTL_VERSION --build-arg HELM_VERSION=$HELM_VERSION - <<'DOCKERFILE' >/dev/null
FROM alpine:3.22
ARG KUBECTL_VERSION
ARG HELM_VERSION
RUN apk add --no-cache bash curl python3 vim docker-cli docker-cli-buildx openssl jq
# Sums copied from the published .sha256 / .sha256sum files of the pinned versions; update them with the versions.
RUN set -eu; case "$(uname -m)" in \
      aarch64) a=arm64; ks=266da77a984d697e61062c7e37ddfee81b95804913ea7e564a9188a04784d871; hs=1206981b10ab2ec836a94c9b9041712baf465d58bf89841d57366d4e04c80e7d ;; \
      x86_64) a=amd64; ks=dbb78632a3ce9f64c5dbe98bf4200d3063ef67f806745cdf95caf0e1497f4ca8; hs=ceb5ab7ba9f8e973a79c23fe68b5932dbf4f943cb2de0679aaf54e68794a9ffd ;; \
      *) echo "unsupported CPU $(uname -m)" >&2; exit 1 ;; esac; cd /tmp; \
    curl -fsSLO "https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/$a/kubectl"; echo "$ks  kubectl" | sha256sum -c -; \
    install -m 0755 kubectl /usr/local/bin/kubectl; \
    h=helm-$HELM_VERSION-linux-$a.tar.gz; \
    curl -fsSLO "https://get.helm.sh/$h"; echo "$hs  $h" | sha256sum -c -; \
    tar -xzf "$h"; install -m 0755 "linux-$a/helm" /usr/local/bin/helm; rm -rf /tmp/*
DOCKERFILE
}

# Runs a command in the tools container. Host networking makes node addresses and
# port-forward behave as on a Linux exam node.
tools() {
  local tty=-i
  [ -t 0 ] && [ -t 1 ] && tty=-it
  # Task-04 builds images: the exam shell gets the host's Docker socket, which is root-equivalent on that engine.
  # The socket's group is read from inside a container, so it is right on Linux, Colima and Docker Desktop.
  local sock=/var/run/docker.sock gid
  gid=$(docker run --rm -v "$sock:$sock" "$TOOLS_IMAGE" stat -c %g "$sock") || die "cannot mount $sock"
  docker run --rm $tty --network host --user "$(id -u):$(id -g)" \
    -v "$sock:$sock" --group-add "$gid" \
    -e HOME="$STATE/home" -e KUBECONFIG="$STATE/kubeconfig" \
    -v "$STATE:$STATE" -v "$ROOT/exams:$ROOT/exams:ro" -w "$ROOT/exams" \
    "$TOOLS_IMAGE" "$@"
}

cluster_exists() { "$KIND" get clusters 2>/dev/null | grep -qx "$CLUSTER"; }

create() {
  need_docker
  mkdir -p "$STATE/home"
  find_kind
  step "tools image"
  build_tools

  if cluster_exists; then
    step "cluster $CLUSTER already exists"
  else
    step "kind cluster (first run pulls the node image)"
    printf 'kind: Cluster\napiVersion: kind.x-k8s.io/v1alpha4\nnodes:\n- role: control-plane\n- role: worker\n' |
      "$KIND" create cluster --name "$CLUSTER" --image "$NODE_IMAGE" --kubeconfig "$STATE/kubeconfig" --config - --wait 180s ||
      die "kind could not create the cluster"
  fi
  "$KIND" export kubeconfig --name "$CLUSTER" --kubeconfig "$STATE/kubeconfig" >/dev/null 2>&1

  step "Traefik and metrics-server"
  tools bash -euc '
    helm upgrade --install traefik traefik --repo https://traefik.github.io/charts --version '"$TRAEFIK_CHART"' \
      -n traefik --create-namespace --set service.spec.type=ClusterIP --set ingressClass.isDefaultClass=true >/dev/null
    kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/download/'"$METRICS_VERSION"'/components.yaml >/dev/null
    kubectl -n kube-system get deploy metrics-server -o yaml | grep -q kubelet-insecure-tls ||
      kubectl -n kube-system patch deploy metrics-server --type=json \
        -p "[{\"op\":\"add\",\"path\":\"/spec/template/spec/containers/0/args/-\",\"value\":\"--kubelet-insecure-tls\"}]" >/dev/null
    step_wait() { kubectl -n "$1" rollout status "deploy/$2" --timeout=240s >/dev/null; }
    step_wait traefik traefik
    step_wait kube-system metrics-server
    for i in $(seq 1 60); do kubectl top nodes >/dev/null 2>&1 && exit 0; sleep 2; done
    echo "ERROR: metrics API not serving" >&2; exit 1
  '
  step "ready. Next: $0 --shell"
}

delete() {
  need_docker
  find_kind
  "$KIND" delete cluster --name "$CLUSTER" --kubeconfig "$STATE/kubeconfig"
  rm -f "$STATE/kubeconfig"
  step "deleted (tools image, downloaded kind and $STATE/home are kept; setup.sh on a new cluster wipes the answer folders in it)"
}

case "${1:-}" in
  '') create ;;
  --delete) delete ;;
  --shell) need_docker; tools bash ;;
  --run) shift; need_docker; tools "$@" ;;
  *) sed -n '2,6p' "$0"; exit 1 ;;
esac

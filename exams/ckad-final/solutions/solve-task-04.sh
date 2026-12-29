#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-04
D=${DOCKER:-docker}

printf '.env\nsamples\nnotes\n' >"$WORK/app/.dockerignore"
cat >"$WORK/app/Dockerfile" <<'DF'
FROM golang:1.23-alpine AS build
WORKDIR /src
COPY go.mod main.go ./
ARG VERSION=dev
RUN CGO_ENABLED=0 go build -trimpath -ldflags "-s -w -X main.version=${VERSION}" -o /out/labels .

FROM scratch
LABEL org.opencontainers.image.title="fernhouse-labels" org.opencontainers.image.version="2.4.0"
COPY --from=build /out/labels /labels
USER 10001:10001
EXPOSE 8080
ENTRYPOINT ["/labels"]
DF
$D build -q --build-arg VERSION=2.4.0 -t fernhouse/labels:2.4.0 "$WORK/app" >/dev/null
$D save -o "$WORK/fernhouse-labels.tar" fernhouse/labels:2.4.0

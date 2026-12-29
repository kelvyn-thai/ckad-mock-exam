#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")" && pwd)/common.sh"
D=${DOCKER:-docker}

if $D image inspect fernhouse/labels:2.4.0 >/dev/null 2>&1; then
  drill_die "image fernhouse/labels:2.4.0 already exists; if it is not yours to keep, remove it with: $D image rm fernhouse/labels:2.4.0"
fi

# The tag did not exist just now, so one found at teardown was built during this task.
: >"$WORK/.tag-was-free"

A=$WORK/app
mkdir -p "$A/samples" "$A/notes"
cat >"$A/main.go" <<'GO'
package main

import (
	"fmt"
	"log"
	"net/http"
)

var version = "dev"

func main() {
	http.HandleFunc("/", func(w http.ResponseWriter, _ *http.Request) {
		fmt.Fprintf(w, "fernhouse-labels %s\n", version)
	})
	log.Fatal(http.ListenAndServe(":8080", nil))
}
GO
printf 'module fernhouse/labels\n\ngo 1.23\n' >"$A/go.mod"
cat >"$A/Dockerfile" <<'DF'
FROM golang:1.23-alpine
WORKDIR /src
COPY . .
RUN go build -o /usr/local/bin/labels .
CMD ["labels"]
DF
printf 'NURSERY_API_KEY=example-not-a-real-key\n' >"$A/.env"
dd if=/dev/urandom of="$A/samples/orders.bin" bs=1048576 count=8 2>/dev/null
printf 'Ask Priyanka about the label printer driver.\n' >"$A/notes/todo.md"

# Pre-pull so the candidate's time is not spent on the first download; a failure only slows the build.
$D pull -q golang:1.23-alpine >/dev/null 2>&1 || true

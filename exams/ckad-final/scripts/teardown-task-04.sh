#!/usr/bin/env bash
set -u
D=${DOCKER:-docker}
$D info >/dev/null 2>&1 || exit 0
$D image inspect fernhouse/labels:2.4.0 >/dev/null 2>&1 || exit 0
title=$($D image inspect -f '{{index .Config.Labels "org.opencontainers.image.title"}}' fernhouse/labels:2.4.0 2>/dev/null)
[ "$title" = fernhouse-labels ] || [ -f "$WORK/.tag-was-free" ] || exit 0
$D image rm -f fernhouse/labels:2.4.0 >/dev/null 2>&1

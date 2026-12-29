#!/usr/bin/env bash
set -euo pipefail
. "$(cd -P "$(dirname "$0")/.." && pwd)/scripts/common.sh"
drill_use_task task-02

k -n "$NS" apply -f - >/dev/null <<'YAML'
apiVersion: batch/v1
kind: Job
metadata:
  name: tide-crunch
spec:
  completionMode: Indexed
  completions: 6
  parallelism: 3
  backoffLimit: 4
  activeDeadlineSeconds: 300
  podFailurePolicy:
    rules:
      - action: FailJob
        onExitCodes:
          operator: In
          values: [42]
      - action: Ignore
        onPodConditions:
          - type: DisruptionTarget
  template:
    spec:
      restartPolicy: Never
      containers:
        - name: crunch
          image: busybox:1.36
          command: ["sh", "-c", "echo \"shard $JOB_COMPLETION_INDEX station $(sed -n \"$((JOB_COMPLETION_INDEX + 1))p\" /etc/tide/stations)\""]
          volumeMounts:
            - name: stations
              mountPath: /etc/tide
      volumes:
        - name: stations
          configMap:
            name: tide-stations
---
apiVersion: batch/v1
kind: CronJob
metadata:
  name: tide-digest
spec:
  schedule: "40 6,18 * * 1-6"
  timeZone: Europe/Lisbon
  concurrencyPolicy: Replace
  startingDeadlineSeconds: 600
  successfulJobsHistoryLimit: 2
  failedJobsHistoryLimit: 4
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: Never
          containers:
            - name: digest
              image: busybox:1.36
              command: ["sh", "-c", "echo tide digest ready"]
YAML
k -n "$NS" create job tide-digest-backfill --from=cronjob/tide-digest >/dev/null
k -n "$NS" wait --for=condition=complete job/tide-crunch job/tide-digest-backfill --timeout=240s >/dev/null

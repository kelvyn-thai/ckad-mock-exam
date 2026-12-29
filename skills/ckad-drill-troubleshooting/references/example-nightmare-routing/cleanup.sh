#!/usr/bin/env bash
# Remove only namespaces labelled by this lab.
kubectl delete ns -l ckad-mock-exam/lab=nightmare-routing

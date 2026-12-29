# task-11 — acceptance criteria (namespace amber, 6 min)

Difficulty Nightmare; needs `metrics`; setup waits for `available`.

17 checks in `scripts/verify-task-11.sh`:

- [ ] ingress starter file migrated to a served API version
- [ ] batch starter file migrated to a served API version
- [ ] the migrated Ingress is live
- [ ] ingress keeps the host
- [ ] ingress keeps the root path
- [ ] ingress backend is the web service
- [ ] ingress keeps backend port 80
- [ ] ingress path type preserved
- [ ] the migrated batch Deployment is live
- [ ] batch replicas preserved
- [ ] batch image preserved
- [ ] batch template label preserved
- [ ] batch command preserved
- [ ] saved top output lists a web pod
- [ ] saved describe output is about the web deployment
- [ ] saved custom-columns output has the required headers
- [ ] saved extracted image is the web image

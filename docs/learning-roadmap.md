# My CKAD Learning Roadmap

I passed the CKAD exam with a score of 96%, and I finished all the questions with around 30 minutes left.

This is the path I followed. Nothing particularly complicated: understand the fundamentals, practice consistently, and have a reasonable exam strategy.

![My CKAD learning roadmap: LFS158, LFS253, LFS101 and LFD259 for the fundamentals, then Killer.sh A and B, then this CKAD mock exam, then CKAD with 96%](images/ckad-learning-roadmap.png)

## The path

| Step | Resource | Cost |
|---|---|---|
| 1 | [Introduction to Kubernetes (LFS158)](https://training.linuxfoundation.org/training/introduction-to-kubernetes/) | Free |
| 2 | [Containers Fundamentals (LFS253)](https://training.linuxfoundation.org/training/containers-fundamentals/) | Paid |
| 3 | [Introduction to Linux (LFS101)](https://training.linuxfoundation.org/training/introduction-to-linux/) | Free |
| 4 | [Kubernetes for Developers (LFD259)](https://training.linuxfoundation.org/training/kubernetes-for-developers/) | Paid |
| 5 | [Killer.sh CKAD simulators A and B](https://killer.sh/ckad) | Two sessions come with the exam, except the CKAD-SINGLE registration |
| 6 | [This mock exam](../README.md#ii-quick-start) | Free |

I started with Kubernetes, Linux and container fundamentals before moving on to Kubernetes for Developers. Then I practiced with Killer.sh, both simulator A and B. Finally, I built my own mock exam environment, so I could practice repeatedly and improve my confidence.

## Topics to learn

These are the five domains of the official [CKAD curriculum](https://github.com/cncf/curriculum), with the Kubernetes documentation for each topic. In December 2026 the exam uses Kubernetes v1.37. Check the [exam page](https://training.linuxfoundation.org/certification/certified-kubernetes-application-developer-ckad/) before you book.

### 1. Application Design and Build (20%)

- [ ] [Write a Dockerfile](https://docs.docker.com/get-started/docker-concepts/building-images/writing-a-dockerfile/) and build an image
- [ ] Choose the right workload: [Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/), [DaemonSet](https://kubernetes.io/docs/concepts/workloads/controllers/daemonset/), [Job](https://kubernetes.io/docs/concepts/workloads/controllers/job/), [CronJob](https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/)
- [ ] Multi-container Pods: [init containers](https://kubernetes.io/docs/concepts/workloads/pods/init-containers/) and [sidecars](https://kubernetes.io/docs/concepts/workloads/pods/sidecar-containers/)
- [ ] [Volumes](https://kubernetes.io/docs/concepts/storage/volumes/) and [PersistentVolumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/)

### 2. Application Deployment (20%)

- [ ] Rolling updates and rollbacks with a [Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/)
- [ ] Blue/green and [canary](https://kubernetes.io/docs/concepts/workloads/management/#canary-deployments) releases
- [ ] [Helm](https://helm.sh/docs/intro/using_helm/)
- [ ] [Kustomize](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/)

### 3. Application Observability and Maintenance (15%)

- [ ] [Liveness, readiness and startup probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/)
- [ ] [Logs](https://kubernetes.io/docs/concepts/cluster-administration/logging/) and [debugging](https://kubernetes.io/docs/tasks/debug/debug-application/)
- [ ] [API deprecations](https://kubernetes.io/docs/reference/using-api/deprecation-guide/)

### 4. Application Environment, Configuration and Security (25%)

- [ ] [ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/) and [Secrets](https://kubernetes.io/docs/concepts/configuration/secret/)
- [ ] [Requests and limits](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/) and [quotas](https://kubernetes.io/docs/concepts/policy/resource-quotas/)
- [ ] [ServiceAccounts](https://kubernetes.io/docs/concepts/security/service-accounts/), [RBAC](https://kubernetes.io/docs/reference/access-authn-authz/rbac/) and [admission control](https://kubernetes.io/docs/reference/access-authn-authz/admission-controllers/)
- [ ] [SecurityContext and capabilities](https://kubernetes.io/docs/tasks/configure-pod-container/security-context/)
- [ ] [Custom resources](https://kubernetes.io/docs/tasks/extend-kubernetes/custom-resources/custom-resource-definitions/) and [Operators](https://kubernetes.io/docs/concepts/extend-kubernetes/operator/)

### 5. Services and Networking (20%)

- [ ] [Services](https://kubernetes.io/docs/concepts/services-networking/service/), and how to [debug them](https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/)
- [ ] [Ingress](https://kubernetes.io/docs/concepts/services-networking/ingress/)
- [ ] [NetworkPolicies](https://kubernetes.io/docs/concepts/services-networking/network-policies/)

## Practice, verify, repeat

Don't just read. Pick a task from the [mock exam](../README.md#ii-quick-start), solve it, verify it, and reset it if you are struggling:

```bash
./setup.sh task-01    # prepare
./show.sh task-01     # read
./verify.sh task-01   # check your solution
./reset.sh task-01    # start again (deletes your work on this task)
```

There's no need to rebuild your entire environment every time. Just reset, practice, verify, and repeat until you're comfortable.

Next: [Exam Tips & Strategies](exam-tips.md)

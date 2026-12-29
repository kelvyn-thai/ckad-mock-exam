# Mock exam for CKAD

A hands-on CKAD practice exam that runs on your own machine.

Contents: [Features](#features), [Compatibility](#kubernetes-version-compatibility), [Prerequisites](#prerequisites), [Installation](#installation), [Start the exam](#start-the-exam), [Verify and score](#verify-and-score), [Reset](#reset), [New exercises with AI](#generate-new-exercises-with-ai), [Troubleshooting](#troubleshooting-and-cleanup), [Layout](#repository-layout)

## Features

- One original exam: 20 tasks, 120 minutes, 100 points ([exams/ckad-final](exams/ckad-final)).
- Automatic scoring against the live cluster.
- Reset one task or the whole exam.
- Four AI skills that help you practice and create new exercises.

![Terminal after setup-cluster.sh has created the practice cluster](docs/images/setup.png)

## Kubernetes version compatibility

Tested on Kubernetes v1.37.0 with kind v0.33.0. The tasks need Kubernetes 1.29 or newer. Other versions have not been tested.

The setup was tested on macOS (Apple silicon) with Colima. It is written to work with Docker Desktop and on Linux too, but those have not been tested yet.

## Prerequisites

- Docker: Docker Engine, Docker Desktop or Colima.
- `bash`, `curl` and `git`.
- About 6 GB of memory and 10 GB of free disk for Docker.

`kubectl` and `helm` are inside the tools container. You do not need to install them.

**Docker socket warning.** The exam shell gets access to your local Docker socket (`/var/run/docker.sock`), because task 4 builds an image. This access is equal to root on that Docker engine. Run the exam on a machine where you accept that, and do not run code you do not trust in the exam shell. The exam shell also uses host networking, so it can reach services that listen on your machine (on macOS, on the Docker VM).

## Installation

```bash
git clone https://github.com/kelvyn-thai/ckad-mock-exam.git
cd ckad-mock-exam
./setup-cluster.sh
./setup-cluster.sh --shell
```

`./setup-cluster.sh` creates a kind cluster named `ckad-mock-exam` with one control plane and one worker. It also installs Traefik and metrics-server. The first run is mostly downloads and took about 10 minutes on the test machine. It is safe to run again.

`./setup-cluster.sh --shell` opens the exam shell. To run a single command there, use `./setup-cluster.sh --run CMD`.

## Start the exam

In the exam shell:

```bash
cd ckad-final
./setup.sh            # prepare all 20 tasks
./show.sh             # show the whole exam
./show.sh task-01     # show one task
```

There is no built-in timer. Start your own 120-minute timer.

![The first exam task shown in the exam shell](docs/images/start-exam.png)

Each task has its own namespace. Your files for a task go in `~/ckad/ckad-final/<task>/` inside the shell. On the host, the same folder is `.state/home/ckad/ckad-final/<task>/` in the repository, so you can also use your own editor. `vim` is available in the shell.

`source ./context.sh task-01` sets `CTX`, `NS` and `WORK` for one task. It does not change your kubeconfig, so you still pass `-n` to `kubectl`.

![Folder and namespace of one exercise](docs/images/exercise-structure.png)

Do not open `solutions/`, `tasks/` or the verify scripts before you finish. They contain the answers.

### Use an existing cluster

You can skip `setup-cluster.sh` and run the scripts in `exams/ckad-final` on your own machine. Use only a disposable practice cluster. Your files then go in `~/ckad/ckad-final/<task>/` in your home folder.

You need:

- `kubectl` and `DRILL_CONTEXT=<context>`, which is required here: `setup.sh`, `reset.sh` and `cleanup.sh` refuse to run without it (only `kind-ckad-mock-exam` is accepted as a current context). Kubernetes 1.29 or newer.
- `python3`, and a default StorageClass (task 3).
- `helm` version 3, `openssl`, `curl` and `tar`.
- Docker with BuildKit (task 4). Set `DOCKER='sudo docker'` if it needs root.
- metrics-server.
- A default IngressClass whose controller serves HTTPS. If the controller Service is not found, set `DRILL_INGRESS_SERVICE=<namespace>/<service>`.
- A network plugin that enforces NetworkPolicy.
- Access to pull public images from Docker Hub.

```bash
cd exams/ckad-final
./setup.sh
./show.sh
```

## Verify and score

```bash
./verify.sh task-01   # one task
./verify.sh all       # whole exam
```

The script prints PASS or FAIL for each check, then a result and points for each task, then the totals.

- Each task is worth 5 points.
- You get partial points: 5 times the share of checks that pass, rounded down.
- The pass mark is 66 out of 100. When all 20 tasks are graded, `./verify.sh all` prints `PASS MARK 66/100 REACHED` or `NOT REACHED`.

![Verify output for one solved task: every check passes](docs/images/verify.png)

![Total points after verifying six tasks, five of them solved](docs/images/score.png)

## Reset

```bash
./reset.sh task-01    # one task
./reset.sh all        # whole exam
./cleanup.sh          # remove what the exam created in the cluster, and your answer files
```

Reset **deletes your work** on those tasks, including your files, and builds the starting state again. `./setup.sh` does not change a task that is already set up.

![A task reset to its starting state, so its checks fail again](docs/images/reset.png)

## Generate new exercises with AI

### With skills

The [skills](skills) folder has four skills:

- [ckad](skills/ckad/SKILL.md): exam planning, drills, mock exams and debriefs.
- [ckad-drill-deployment](skills/ckad-drill-deployment/SKILL.md): new Deployment drills.
- [ckad-drill-serviceaccount](skills/ckad-drill-serviceaccount/SKILL.md): new ServiceAccount and RBAC labs.
- [ckad-drill-troubleshooting](skills/ckad-drill-troubleshooting/SKILL.md): new troubleshooting labs.

For Claude Code, link all four folders (they refer to each other) into `~/.claude/skills`, or into `.claude/skills` of a project. From the repository root:

```bash
mkdir -p ~/.claude/skills
ln -s "$PWD"/skills/* ~/.claude/skills/
```

You can copy instead: `cp -R skills/* ~/.claude/skills/`. Check first that you have no skill with the same name.

For other agents, ask the agent to read the `SKILL.md` file and follow it.

Skills that build live labs need `kubectl`, `jq` and a disposable cluster wherever the agent runs (the exam shell has `jq`). The troubleshooting skill's example also needs ingress-nginx; this cluster runs Traefik. To use the cluster from this repository, set `KUBECONFIG` to `.state/kubeconfig`.

### Without skills

Copy this prompt, fill in the first two lines, and give it to your assistant:

```text
Create one original CKAD practice exercise.

Topic: <for example probes, NetworkPolicy, Jobs, RBAC>
Difficulty: <easy, exam, hard or nightmare>

Rules:
- Write a new scenario from the public CNCF CKAD curriculum. Never reproduce, paraphrase or
  rebuild real exam questions or questions from a commercial exam simulator.
- Use a disposable practice cluster only. Show me the current kube context and wait for my
  confirmation before changing anything. Never touch kube-system.
- State the prerequisites (Kubernetes version, add-ons, tools) and configure what is missing
  in the environment. Use a new namespace and pinned image tags.
- Write these files:
  task.md      the request as I would see it in an exam, with no hints or commands
  setup.sh     creates the starting state; refuses to run if the namespace already exists
  verify.sh    read-only; prints PASS or FAIL per check and a score; exits 1 on failure
  solution.sh  a reference solution
  reset.sh     deletes only what setup.sh created, then runs setup.sh again
- Prove it works: run setup.sh, show that verify.sh FAILS, run solution.sh, show that
  verify.sh PASSES, then run reset.sh. Show the real output. If you cannot run the commands,
  say that the exercise is untested.
- Do not show me the solution until I ask.

After I try it, offer to make it easier or harder, or to change the topic.
```

## Troubleshooting and cleanup

**Docker is not reachable.** Start Docker (for Colima: `colima start`). On Linux, check that your user can access the Docker socket.

**Files are missing in the exam shell (Colima).** Clone the repository inside your home folder. Colima shares only that folder with Docker by default.

**Not enough memory or disk.** Increase the resources of Docker Desktop or Colima (for example `colima start --memory 6` for a stopped Colima).

**Image pulls are slow or time out.** Wait, then run the same command again. Docker Hub may limit anonymous pulls. You can raise the wait for task setup, for example `DRILL_WAIT=600 ./setup.sh task-06`.

**NetworkPolicy checks fail in task 19.** Your network plugin must enforce NetworkPolicy. Without that, the two checks for blocked traffic cannot pass.

**A task reports NOT RUN.** It is not set up, or the cluster is not reachable. Run `./setup.sh <task>`.

**Remove everything** (on the host, from the repository root):

```bash
./setup-cluster.sh --delete                  # remove the cluster
docker image rm ckad-mock-exam-tools:1.0.2   # remove the tools image
rm -rf .state                                # remove kubeconfig, downloaded kind and YOUR ANSWER FILES
```

Images that the cluster and task 4 pulled into Docker may remain. Remove them with Docker if you want the disk space.

## Repository layout

```text
setup-cluster.sh    create, enter and delete the practice cluster
exams/ckad-final/   the exam: questions, setup, verify, reset and solutions
skills/             AI skills for CKAD practice
tests/              repository checks, no cluster needed
```

More detail about the exam is in [exams/ckad-final/README.md](exams/ckad-final/README.md).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE)

## Notice

This is an independent project. It is not affiliated with or endorsed by the Linux Foundation, the Cloud Native Computing Foundation (CNCF) or any commercial exam simulator. CKAD and Certified Kubernetes Application Developer are marks of the Linux Foundation. This project contains no real exam questions.

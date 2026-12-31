# Mock exam for CKAD

A free, hands-on practice exam for the CKAD (Certified Kubernetes Application Developer) certification. It runs on your own machine in a local Kubernetes cluster and a script scores your work.

## Start here

I passed CKAD with 96%. This repository shares how I learned, how I approached the exam, and the mock exam I built to practice.

| | What you get |
|---|---|
| **[1. Learning Roadmap](docs/learning-roadmap.md)** | The courses I took, in order, and every CKAD topic with its documentation |
| **[2. Exam Tips & Strategies](docs/exam-tips.md)** | Three terminals, useful aliases, and how to spend your 120 minutes |
| **[3. Hands-on Mock Exam](#ii-quick-start)** | 20 tasks on your own cluster, with automatic scoring |

Contents: [I. Overview](#i-overview), [II. Quick Start](#ii-quick-start), [III. Exam Commands](#iii-exam-commands), [IV. AI-Powered Exercise Generation](#iv-ai-powered-exercise-generation), [V. Advanced Configuration](#v-advanced-configuration), [VI. Troubleshooting](#vi-troubleshooting), [VII. Contributing and License](#vii-contributing-and-license)

## I. Overview

You get a local Kubernetes cluster with broken or unfinished workloads. You fix them with `kubectl`, and a script checks the live cluster and gives you points.

- **Features:** one original exam ([exams/ckad-final](exams/ckad-final/README.md)) with 20 tasks, 120 minutes and 100 points; automatic scoring; reset per task or for the whole exam; four AI skills for practice.
- **Compatibility:** tested only on macOS (Apple silicon) with Colima, on Kubernetes v1.37.0 with kind v0.33.0. The tasks need Kubernetes 1.29 or newer. Docker Desktop and Linux should work but are not tested yet.
- **Exam preview:** hard tasks of 5 to 7 minutes each. For example, task 1 is a Job that never finishes, and you must make it complete. The topics follow the CKAD domains.

## II. Quick Start

A block marked **On your computer** goes in your normal terminal. A block marked **In the exam shell** goes in the shell of step 3, which already has `kubectl` and `helm`.

> [!WARNING]
> The exam shell can use your Docker socket, which is equal to root on that Docker engine. Do not run code you do not trust in it. Use the practice cluster only for practice, because it is disposable.

### 1. Set up with AI (easiest)

> [!TIP]
> **No coding knowledge needed.** Claude Code installs what is missing and sets everything up for you. It needs a paid Claude plan or a Console account; the free plan does not work.
>
> **1.** Open the **Terminal** app. On Windows, first run `wsl --install` in PowerShell as administrator, restart, and use the **Ubuntu** app instead.
>
> **2.** Paste this and press Enter to install Claude Code:
>
> ```bash
> curl -fsSL https://claude.ai/install.sh | bash
> ```
>
> **3.** Close the terminal, open a new one, type `claude`, press Enter and log in.
>
> **4.** Paste this message to Claude and press Enter. Read what it asks before you approve it:
>
> ```text
> Set up the CKAD mock exam on this computer for me. I am a beginner, so use simple words.
> Work on the machine where you are running now. Finish without asking me questions. You may install what the README lists as missing.
> 1. Clone https://github.com/kelvyn-thai/ckad-mock-exam into my home folder, or use the folder if it is already there.
> 2. Read its README.md and check the prerequisites. Only if a command needs my password, give me the exact command to run in another terminal window, and wait.
> 3. Choose the cluster. If kubectl already reaches a cluster whose nodes include this machine, and it runs only system apps and exam tasks, follow "Use an existing cluster" in the README. One node is enough. Do not run ./setup-cluster.sh there. Otherwise run ./setup-cluster.sh.
> 4. Never delete, stop or overwrite anything that already exists. If ~/ckad exists, copy it to a new backup folder before you set up a task. If you cannot continue safely, stop and tell me why.
> 5. Fix any problem. Run setup.sh without a task to set up all 20 tasks, and check that all 20 are ready. Then give me the exact commands to open the exam in a new terminal and start task-01.
> Never open or show me the solutions, tasks or verify scripts of the exam. They contain the answers.
> ```
>
> To use a remote machine, for example a control-plane node, connect to it with `ssh` first and do these steps there.
>
> When Claude says it is ready, run the commands it gives you. If it created the practice cluster, that is [step 3](#3-enter-the-exam-shell).

### 2. Or set up manually

Skip this step if you used AI.

#### Install prerequisites

You need Docker running, plus `git` and `curl`. Docker needs about 6 GB of memory and 10 GB of free disk. If you have all of this, go to [Clone and create the cluster](#clone-and-create-the-cluster). Only macOS with Colima is tested; **the other ways are not tested yet**.

<details>
<summary><b>macOS (Colima, tested)</b></summary>

If you do not have [Homebrew](https://brew.sh), install it first. Then run the commands that it prints under "Next steps".

**On your computer**

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

If you already have a Colima machine, run `colima stop` first.

**On your computer**

```bash
brew install colima docker git
colima start --cpu 4 --memory 6
```

</details>

<details>
<summary><b>Ubuntu or Debian (not tested)</b></summary>

**On your computer**

```bash
sudo apt-get update && sudo apt-get install -y curl git
```

Skip the next block if you already have Docker. Docker says that this script is for development machines, not for production.

**On your computer**

```bash
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
```

Members of the `docker` group have root-level privileges. After this command, log out and log in again.

**On your computer**

```bash
sudo usermod -aG docker "$USER"
```

</details>

<details>
<summary><b>Windows with WSL (not tested)</b></summary>

Run this in PowerShell as administrator, then restart Windows.

**On your computer**

```powershell
wsl --install
```

Open the Ubuntu window and follow the "Ubuntu or Debian" steps. Use that window for all "On your computer" blocks.

</details>

<details>
<summary><b>Docker Desktop on macOS (not tested)</b></summary>

1. Install Docker Desktop 4.34 or newer, start it and sign in.
2. Open Settings, Resources, Network. Turn on "Enable host networking", then click "Apply and restart".
3. Give Docker at least 6 GB of memory in Settings, Resources.
4. If `git --version` fails, install git.

</details>

To check, run this. No command may fail, and `docker info` must show a `Server` section.

**On your computer**

```bash
docker info && curl --version && git --version
```

#### Clone and create the cluster

**On your computer**

```bash
cd ~ &&
git clone https://github.com/kelvyn-thai/ckad-mock-exam.git &&
cd ckad-mock-exam &&
./setup-cluster.sh &&
./setup-cluster.sh --shell
```

The first run takes about 10 minutes, mostly downloads. You see `ready. Next: ./setup-cluster.sh --shell`, and then the exam shell opens.

If it stops with an error after the clone, do not paste the block again. Run this instead.

**On your computer**

```bash
cd ~/ckad-mock-exam && ./setup-cluster.sh && ./setup-cluster.sh --shell
```

![Terminal after setup-cluster.sh has created the practice cluster and printed ready](docs/images/setup.png)

### 3. Enter the exam shell

The manual setup has already opened it. After the AI setup, or to open it again, run this in a normal terminal.

**On your computer**

```bash
cd ~/ckad-mock-exam && ./setup-cluster.sh --shell
```

### 4. Start practicing

Do not open `solutions/`, `tasks/` or the verify scripts before you finish. They contain the answers.

**In the exam shell**

```bash
cd ckad-final
./setup.sh task-01            # prepare the task
./show.sh task-01             # read the task
source ./context.sh task-01   # set NS and WORK
```

Solve the task with `kubectl -n "$NS"`. Your files are in `$WORK`; on your computer this is `.state/home/ckad/ckad-final/task-01/` in the cloned folder. You can edit them with `vim` in the exam shell, or with your own editor on your computer.

![Six tasks set up in the exam shell, then the text of task 1](docs/images/start-exam.png)

![The files of the exam, the context of task 5 and the objects in its namespace](docs/images/exercise-structure.png)

For the whole exam, run `./setup.sh` and `./show.sh` without a task, and start your own 120-minute timer.

### 5. Verify and score

**In the exam shell**

```bash
./verify.sh task-01   # one task
./verify.sh all       # whole exam
```

![Verify output for solved task 5: every check passes, 5 of 5 points](docs/images/verify.png)

![Total points after verifying six tasks, five of them solved](docs/images/score.png)

Each task is worth 5 points, with partial points (rounded down). The pass mark is 66 out of 100.

## III. Exam Commands

Run the script commands in the exam shell, inside `ckad-final`. `<task>` is `task-01` to `task-20`.

| Group | Command | What it does | What it deletes |
|---|---|---|---|
| Practice | `./setup.sh [<task>...]` | Prepares tasks (no task: all). Keeps a task that is already set up. | Your files of a task that is not set up in the cluster, for example on a new cluster |
| Practice | `./show.sh [<task>]` | Prints one task or the whole exam | Nothing |
| Practice | `source ./context.sh <task>` | Sets `CTX`, `NS`, `WORK` | Nothing |
| Verify | `./verify.sh <task>` or `all` | Checks and scores | Nothing |
| Reset | `./reset.sh <task>` or `all` | Builds the starting state again | **Your work and files** for those tasks |
| Cleanup | `./cleanup.sh [<task>...]` | Removes what the exam created (no task: everything) | **The task namespaces and your answer files** |

A reset task fails its checks again. This screenshot shows task 5.

![Task 5 reset to its starting state, so its checks fail again](docs/images/reset.png)

To remove the whole practice environment, leave the exam shell first (`exit`). Copy `.state/home` somewhere else if you want to keep your answers. A new cluster plus `setup.sh` deletes the old answer folders. Then run the block below from the cloned folder.

**On your computer**

```bash
./setup-cluster.sh --delete                  # remove the cluster
docker image rm ckad-mock-exam-tools:1.0.2   # remove the tools image
rm -rf .state                                # remove kubeconfig, downloaded kind and YOUR ANSWER FILES
```

Images that the cluster and task 4 pulled into Docker may remain. Remove them with Docker if you want the disk space.

## IV. AI-Powered Exercise Generation

From this repository, the exam shell sees only the `exams` folder (read-only) and `.state`. Put every new drill in a new folder under `exams/`, for example `exams/my-drill/`, so that you can run it there. Do not commit that folder: `tests/check-repo.sh` treats every folder under `exams/` as an exam. Move the folder away before you run that check.

### With skills

The [skills](skills) folder has four skills:

- [ckad](skills/ckad/SKILL.md): exam planning, drills, mock exams and debriefs.
- [ckad-drill-deployment](skills/ckad-drill-deployment/SKILL.md): new Deployment drills.
- [ckad-drill-serviceaccount](skills/ckad-drill-serviceaccount/SKILL.md): new ServiceAccount and RBAC labs.
- [ckad-drill-troubleshooting](skills/ckad-drill-troubleshooting/SKILL.md): new troubleshooting labs.

For Claude Code, link all four folders (they refer to each other) into `~/.claude/skills`, or into `.claude/skills` of a project. From the repository root:

**On your computer**

```bash
mkdir -p ~/.claude/skills
ln -s "$PWD"/skills/* ~/.claude/skills/
```

You can copy instead: `cp -R skills/* ~/.claude/skills/`. Check first that you have no skill with the same name.

For other agents, ask the agent to read the `SKILL.md` file and follow it.

The skills save new drills under `~/ckad/` by default. To run a drill in the exam shell, ask the agent to put it in a new folder under `exams/`.

Skills that build live labs need `kubectl`, `jq` and a disposable cluster wherever the agent runs (the exam shell has `jq`). The troubleshooting skill's example also needs ingress-nginx; this cluster runs Traefik. To use the cluster from this repository with tools on your computer, set `KUBECONFIG` to `.state/kubeconfig`.

### Without skills

Start your assistant in the repository root. Copy this prompt, fill in the first two lines, and give it to your assistant:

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
  verify.sh    read-only; waits up to 90 seconds for Pods that are being deleted to be gone,
               then checks; prints PASS or FAIL per check and a score; exits 1 on failure
  solution.sh  a reference solution
  reset.sh     deletes only what setup.sh created, then runs setup.sh again
  cleanup.sh   deletes only what setup.sh created
- Prove it works: run setup.sh, show that verify.sh FAILS, run solution.sh, show that
  verify.sh PASSES, then run reset.sh. Show the real output. If you cannot run the commands,
  say that the exercise is untested.
- Do not show me the solution until I ask.
- Tell me which folder you wrote the files in.

After I try it, offer to make it easier or harder, or to change the topic.
```

To use the cluster from this repository, add these lines at the end of the prompt:

```text
Write the files in a new folder exams/my-drill/. Run each script from the repository root with
./setup-cluster.sh --run bash my-drill/<script>.sh
The kube context is kind-ckad-mock-exam.
```

To try the drill, open the exam shell. It starts in the `exams` folder.

**In the exam shell**

```bash
cd my-drill
cat task.md
bash setup.sh      # if the assistant left the drill set up, run cleanup.sh first
bash verify.sh     # after you solve it
bash cleanup.sh    # when you are done
```

## V. Advanced Configuration

### Security notes

The exam shell gets access to your local Docker socket (`/var/run/docker.sock`), because task 4 builds an image. This access is equal to root on that Docker engine. Run the exam on a machine where you accept that. The exam shell also uses host networking, so it can reach services that listen on your machine (on macOS, on the Docker VM). Do not put real workloads or data in the practice cluster.

### About the cluster

`./setup-cluster.sh` creates a kind cluster named `ckad-mock-exam` with one control plane and one worker, plus Traefik and metrics-server. It is safe to run again. `context.sh` sets `CTX`, `NS` and `WORK` and does not change your kubeconfig. When all 20 tasks are graded, `./verify.sh all` prints `PASS MARK 66/100 REACHED` or `NOT REACHED`.

### Run one command in the exam shell

**On your computer**

```bash
./setup-cluster.sh --run kubectl get nodes
```

The command starts in the `exams` folder.

### Use an existing cluster

You can skip `setup-cluster.sh` and run the scripts in `exams/ckad-final` on your own machine, for example on the control-plane node of a one-node cluster. Regular Pods must be able to run on that node. Use only a disposable practice cluster. Your files then go in `~/ckad/ckad-final/<task>/` in your home folder.

You need:

- `kubectl` and `DRILL_CONTEXT=<context>`, which is required here: `setup.sh`, `reset.sh` and `cleanup.sh` refuse to run without it (only `kind-ckad-mock-exam` is accepted as a current context). Kubernetes 1.29 or newer.
- `python3`, and a default StorageClass (task 3).
- `helm` version 3, `openssl`, `curl` and `tar`.
- Docker with BuildKit (task 4). Set `DOCKER='sudo docker'` if it needs root.
- metrics-server.
- A default IngressClass whose controller serves HTTPS. If the controller Service is not found, set `DRILL_INGRESS_SERVICE=<namespace>/<service>`.
- A network plugin that enforces NetworkPolicy.
- Access to pull public images from Docker Hub.

If the cluster has no IngressClass, install Traefik in the version that `setup-cluster.sh` uses.

**On your computer**

```bash
helm upgrade --install traefik traefik --repo https://traefik.github.io/charts --version 43.4.0 \
  -n traefik --create-namespace --set service.spec.type=ClusterIP --set ingressClass.isDefaultClass=true
```

If `~/ckad/ckad-final` has old answers, copy it somewhere else first: `setup.sh` replaces the files of a task that is not set up in the cluster. Then start a task from the repository root. `DRILL_CONTEXT` is set to the current context here; check that it is your practice cluster.

**On your computer**

```bash
cd exams/ckad-final
export DRILL_CONTEXT="$(kubectl config current-context)"
./setup.sh task-01
./show.sh task-01
source ./context.sh task-01
```

### Repository layout

```text
setup-cluster.sh    create, enter and delete the practice cluster
exams/ckad-final/   the exam: questions, setup, verify, reset and solutions
skills/             AI skills for CKAD practice
docs/               learning roadmap, exam tips and images
tests/              repository checks, no cluster needed
```

More detail about the exam is in [exams/ckad-final/README.md](exams/ckad-final/README.md).

## VI. Troubleshooting

**Docker is not reachable.** Start Docker (Colima: `colima start`). Do the same after a restart of your computer. On Linux, check that you logged out and in after you joined the `docker` group.

**`git clone` says that the folder already exists.** You cloned it before. Start from the existing folder, as shown in [Clone and create the cluster](#clone-and-create-the-cluster).

**Files are missing in the exam shell (Colima).** The repository is outside your home folder. Move it inside.

**Not enough memory or disk.** Give Docker Desktop or Colima more resources. For Colima, stop it first, then start it with higher values.

**Image pulls are slow or time out.** Wait, then try again. For setup, use the command under [Clone and create the cluster](#clone-and-create-the-cluster), not the whole block. Docker Hub may limit anonymous pulls. You can raise the wait for task setup:

**In the exam shell**

```bash
DRILL_WAIT=600 ./setup.sh task-06
```

**NetworkPolicy checks fail in task 19.** Your network plugin must enforce NetworkPolicy. Without that, the two checks for blocked traffic cannot pass.

**Output that you saved appears twice in the file.** `kubectl run --rm -i` can print the output of a short-lived Pod twice. Run the command again and check the file.

**A task reports NOT RUN.** It is not set up, or the cluster is not reachable. Run `./setup.sh <task>` in the exam shell.

## VII. Contributing and License

See [CONTRIBUTING.md](CONTRIBUTING.md). Changes are listed in [CHANGELOG.md](CHANGELOG.md).

License: [MIT](LICENSE)

### Notice

This is an independent project. It is not affiliated with or endorsed by the Linux Foundation, the Cloud Native Computing Foundation (CNCF) or any commercial exam simulator. CKAD and Certified Kubernetes Application Developer are marks of the Linux Foundation. Other names belong to their owners. This project contains no real exam questions.

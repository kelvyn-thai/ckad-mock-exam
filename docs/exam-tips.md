# CKAD Exam Tips & Strategies

I passed CKAD with 96%, with around 30 minutes left. Two things helped me most: how I organized my workspace, and how I managed my time.

I can't share real exam questions. The examples here come from this mock exam or are made up.

## 1. Organize your terminal workspace

During the exam, I opened three terminals. Why three? Each one had a different purpose.

| Terminal | What I used it for |
|---|---|
| **1. Work** | Implementing the tasks |
| **2. Look up** | `kubectl explain`, checking commands, testing expressions |
| **3. Scratchpad** | Shortcuts, YAML manifests and my task list |

Terminal 2 looks like this:

```bash
kubectl explain cronjob.spec          # find a field without leaving the terminal
kubectl expose deployment --help      # forgot a command? read its examples
echo $((250 * 2))                     # test an expression
```

> [!IMPORTANT]
> Each exam task has its own host. Connect with the `ssh` command shown in the task, and run `exit` before the next one. `kubectl` works on those hosts, not on the base system, so connect Terminal 2 to the same host too. See the [official instructions](https://docs.linuxfoundation.org/tc-docs/certification/tips-cka-and-ckad).

## 2. Prepare aliases and shortcuts

Instead of repeatedly typing long commands, I prepared a small script:

```bash
cat > scripts <<'EOF'
alias k='kubectl'
alias kn='kubectl config set-context --current -n'
EOF

source scripts
```

Now you can switch namespaces quickly:

```bash
kn default
kn ruby
```

Pretty simple, right? But when you have to switch between namespaces many times, these little things save time.

Good to know:

- The exam hosts already have the `k` alias and Bash autocompletion. `kn` is the one you add yourself.
- An alias works only in the shell where you loaded it. After `ssh` to another host, paste it again.
- In the exam terminal, copy is `Ctrl+Shift+C` and paste is `Ctrl+Shift+V`.
- Let `kubectl` write the YAML for you: `k create deployment web --image=nginx --dry-run=client -o yaml > web.yaml`

## 3. Don't rush into the first question

This is probably my most important tip.

When the exam started, I didn't immediately try to solve the first question. Instead, I spent around 10–15 minutes reading through all the questions carefully.

Wait, 15 minutes just to read the questions? Are you kidding me?

No, I'm serious! Sometimes, if you want to go faster, you need to slow down first. Take a breath. Don't rush.

While reading, I grouped the questions into three levels, based on my confidence. In Terminal 3, it looks like this (example numbers):

```text
Easy:   1, 3, 4, 7
Medium: 2, 5, 6
Hard:   8, 9, ...
```

## 4. Do the easy questions first

You need [66% to pass](https://docs.linuxfoundation.org/tc-docs/certification/faq-cka-ckad-cks). You don't necessarily need to solve every question.

This mock exam shows why the order matters. Every task is worth 5 points, and most need 5 to 7 minutes:

- 20 minutes stuck on one hard task: **5 points at most**.
- The same 20 minutes on three tasks you know: **15 points**.

So I completed the questions I was confident about first, verified them, and used the remaining time for the difficult ones. If you get stuck, write the number in Terminal 3 and move on.

## 5. Verify carefully

Don't rush when verifying your solutions either. You might overlook some small requirements.

For example, `task-01` of this mock exam asks you to fix a Job. Its last line says that names, images and commands must stay as they are. It's easy to miss something like that when you're rushing.

Before you move on:

1. Read the task again, line by line.
2. Check that you are on the right host and in the right namespace.
3. Look at the live object, not only your YAML: `k get`, `k describe`, `k logs`.
4. Test the behavior. For example, call the Service or wait until the Job completes.

## 6. Practice the strategy, not only the commands

Practice how you would actually approach the real exam. Open the [mock exam](../README.md#ii-quick-start), start a 120-minute timer, and:

1. Read all 20 tasks for 10–15 minutes and group them.
2. Solve easy, then medium, then hard, with three terminals.
3. Run `./verify.sh all`. The pass mark is 66 out of 100.
4. Reset the tasks you missed and try them again.

Good luck with your CKAD exam, and happy learning!

Back to: [Learning Roadmap](learning-roadmap.md)

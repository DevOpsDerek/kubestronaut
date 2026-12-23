# Contributing

Thanks for helping other people pass their Kubernetes exams. Fixes to wrong answers are the most valuable
contribution of all, so please open an issue or pull request whenever something looks off.

## Ground rules

- **No real exam content.** Do not add questions or tasks taken from a real exam, from "dumps", or copied from
  a paid course or practice-test provider. It breaks the exams' candidate agreements and the providers'
  copyright, and it will be removed. Everything here must be your own work, written from the public
  curricula and the Kubernetes documentation.
- **Be accurate.** Quote the Kubernetes version a fact depends on if it has changed recently, and link the
  docs in the pull request when you change an answer.
- **Be kind.** See the [code of conduct](CODE_OF_CONDUCT.md).

## How changes get in

1. Fork the repository (or create a branch, if you have write access) and make your change.
2. Run the checks below locally.
3. Open a pull request against `main` and fill in the template. Keep each pull request to one topic.
4. CI must pass, and a maintainer listed in [CODEOWNERS](.github/CODEOWNERS) must approve. Pull requests are
   squash-merged, so the title becomes the commit message: write it as a short summary, such as
   "CKA: add a lab for etcd restore".

Nobody, maintainers included, pushes straight to `main`.

## Checks

```bash
scripts/validate-content.sh                     # quiz banks, flashcards, walkthroughs, links, lab ids
sc() { docker run --rm -v "$PWD:/mnt" -w /mnt koalaman/shellcheck:v0.11.0 "$@"; }   # the version CI uses
sc -x lab scripts/*.sh local/kind.sh            # the scripts
sc -e SC1091,SC2154,SC2329 exercises/*/*/*.sh
./lab up local && ./lab test <exercise-id>      # for any exercise you add or change
scripts/test-walkthroughs.sh walkthroughs/<exam>/<NN-name>.md   # for any walkthrough you add or change
```

`scripts/test-walkthroughs.sh` runs a walkthrough's `bash` blocks in order against the local cluster, in a namespace
of its own, and fails on signs of a broken walkthrough: a wait that timed out, an unknown flag, YAML that does not
parse. Errors a walkthrough shows on purpose (Forbidden, a Pod that cannot start) are fine. If a step is meant to time
out, add `<!-- test: allow "timed out waiting for the condition" -->` above the block; `./lab walk` hides that line.
CI runs a sample of walkthroughs and every one a pull request adds or changes. It also runs `./lab test` on every
exercise a pull request touches, and on all of them when the change touches the exercise runner, the add-ons or the
cluster setup. Every Monday, and whenever someone starts the workflow from the Actions tab, it tests every walkthrough
and every exercise. The exercises run in five groups at once, one runner and cluster each: one per exam, plus one
for the slow exercises on the kubeadm practice nodes. A new exam's folder needs a group of its own in `ci.yaml`;
until it has one, the job fails and says so.

## Adding content

| What | Where | Format |
|---|---|---|
| Quiz questions | `quiz/<exam>.txt` | `domain\|question\|a\|b\|c\|d\|answer\|why`. See [quiz/README.md](quiz/README.md). Make wrong options as long and specific as the right one: the validator rejects banks where the longest option is usually correct. |
| Flashcards | `cards/<exam>.txt` | `front\|back`. See [cards/README.md](cards/README.md). |
| Hands-on exercises | `exercises/<exam>/NN-name/` | `task.md`, `setup.sh`, `check.sh`, `solution.sh`, optional `reset.sh`. See [exercises/README.md](exercises/README.md). `./lab test` must show it failing before the solution and passing after. |
| Walkthroughs | `walkthroughs/<exam>/NN-name.md` | A guided tour: `# N. Title`, an `Exam domain:` line, `bash` blocks that use the namespace `walk`, `Check yourself:`, `Then practise:` (hands-on exams) and `Clean up`. A block that starts with `# on the node: ./lab node <name>` runs on that node. Test it with `scripts/test-walkthroughs.sh`. |
| Command guides | `docs/commands/` | Command, what it does, when to use it. |

No field may contain a `|` character. Never commit kubeconfigs, Terraform state, `lab.env` or credentials;
`.gitignore` covers the usual paths.

## Reporting a wrong answer

Use the "Wrong answer or explanation" issue form. Say which file and line (or quote the question), what you
think is right, and link the documentation that shows it.

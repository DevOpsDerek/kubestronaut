# Timed mock exams

A mock exam draws a random set of exercises, weighted by the official exam domains, starts a clock, hides the
solutions, and gives you a score at the end.

```bash
./lab up local            # use the local cluster; AKS cannot run all of the tasks
./lab mock cka            # or ckad, cks, ckne
```

It prints every task once they are ready. Then:

| Command | What it does |
|---|---|
| `./lab mock tasks` | Show the open tasks again |
| `./lab mock status` | Time left and tasks remaining |
| `./lab mock next` | Lock in the open tasks and move to the next part |
| `./lab mock finish` | Grade everything and show your score |
| `./lab mock end` | Give up without a score |
| `./lab mock history` | Your past scores |

Use two terminals: one in `./lab shell` to work in, and one for these commands.

## How it works

- **Part 1** has all the independent tasks, open at once. Do them in any order.
- **Part 2** has tasks that break the cluster itself, such as a faulty scheduler. They would spoil the other tasks, so
  they come one at a time at the end. `./lab mock next` moves you on, and you cannot go back. The real exams differ
  here: they give you separate machines and let you revisit any task.
- **Scoring:** each domain is worth its official weight, shared among its tasks. You get partial credit for each check
  you fix, and none for checks that already passed before you started. Tasks you never open score zero.
- **The clock** does not stop you. If you run over, the result says so.
- The solutions to the mock's tasks are locked until you finish. Afterwards, repeat what you missed with
  `./lab begin <exercise>`.

Change the length with `MOCK_MINUTES=60 ./lab mock ckad`. The default is 120, as in the real exams, but these mocks have
10 to 13 tasks and may be shorter than the real thing: aim to finish early.

## What the score means

It shows whether you can do *these* tasks under time pressure. It does not predict your exam result:

- The tasks are original and written from the public curricula. They are not real exam questions.
- After a few attempts you will recognise them. Add your own [exercises](../exercises/README.md#adding-your-own) to keep
  it honest.
- Some competencies have no exercise, so no mock covers them; see the [curriculum map](../docs/curriculum.md).

Use the two [Killer.sh](https://killer.sh) sessions that come with each hands-on exam as the real test of readiness.

## Changing what is drawn

Each exam has a file here, for example [cka.txt](cka.txt), with one line per domain:

```text
weight|how many tasks|domain|exercises to draw from
30|3|Troubleshooting|cka-03 cka-06 cka-07 ckne-01 cka-11
```

Add the ID of a new exercise to the right line to include it.

# The shortest route to Kubestronaut

## What you need

All six certifications, valid at the same time: KCNA, KCSA, CKA, CKAD, CKS and CKNE. CKNE becomes a
requirement on **15 February 2027**
([Linux Foundation](https://training.linuxfoundation.org/resources/kubestronaut-program/)).

Rules that shape the route:

- **CKS requires a passed CKA.** None of the others has a prerequisite.
- **No exam can be skipped.** Under [CARE](https://training.linuxfoundation.org/care-program/), a higher
  certification *renews* a lower one you already hold (CKS renews CKA, KCSA and KCNA; CKNE renews CKA and KCNA;
  CKA or CKAD renews KCNA), but it never grants one you have not earned.
- Each certification is valid for 2 years. Each exam purchase gives 12 months to sit it and one retake, and the
  four hands-on exams include two [Killer.sh](https://killer.sh) simulator sessions.
- The [Kubestronaut Bundle](https://training.linuxfoundation.org/resources/kubestronaut-program/) covers all six
  exams (listed at $1,995 in December 2026). Check for sales before buying, and that any bundle includes CKNE.

> **Finishing before 15 February 2027?** Until then the title needs only the other five. That is worth a try only if
> you already hold several of them, or already run Kubernetes daily.

## The order

The idea: start with the two theory exams, then take the hands-on exams so that each reuses the one before.

| Step | Exam | Why now | Mostly new material |
|---|---|---|---|
| 1 | **KCNA** | The vocabulary for all the others, and an early result | Core concepts, CNCF ecosystem, GitOps, observability |
| 2 | **KCSA** | Builds directly on KCNA. Take it soon after | Component security, threat models, compliance |
| 3 | **CKA** | Unlocks CKS and is the base for the hands-on exams | Cluster administration and troubleshooting |
| 4 | **CKAD** | Large overlap with CKA. Take it within two weeks | Probes, Jobs, multi-container Pods, deployment strategies, images |
| 5 | **CKNE** | Builds on CKA networking | Cilium, Istio, Gateway API in depth, tracing |
| 6 | **CKS** | Reuses policies, Cilium and Istio from CKNE, and theory from KCSA | API server hardening, supply chain, Falco |

**Already comfortable with Kubernetes?** Doing CKA and CKAD first is slightly shorter, because KCNA then needs little
study. Taking the associate exams first costs a little more study time, but gives you a gentler start.

This order is a judgement based on how the official curricula overlap, not an official recommendation.

## For each hands-on exam

1. **Test yourself first.** Run `./lab begin` on each exercise for that exam before the course. Anything you can
   already do in time, skip in the course.
2. **Watch only what you failed**, at higher speed, and rebuild each demo in `./lab shell`. The
   [walkthroughs](../walkthroughs/README.md) (`./lab walk cka`) show the same skills step by step on the lab
   cluster, and each ends with the exercises to retry.
3. **Work through the [priority list](common-tasks.md)** until every item is quick, without notes. Each day, run
   `./lab today cka` (or the exam you are on): its quiz drills the flags, paths and concepts you must recall
   without searching the docs, and it points you to the next walkthrough and the next unfinished exercise.
4. **Run a [mock exam](../mock/README.md)**, such as `./lab mock cka`, and repeat what you miss. `./lab progress`
   says *ready to book* after two mocks in a row of 80% or more.
5. **Simulator session 1**, about ten days before the exam. Take it seriously, then redo every question you missed.
6. **Fix those gaps** in the lab, and turn each into an [exercise](../exercises/README.md#adding-your-own).
7. **Simulator session 2**, two or three days before. Then sit the exam.

**Book the exam when you start step 3.** A date is the best protection against endless preparation, and you have a
retake.

## For KCNA and KCSA

These are multiple choice, 90 minutes, with nothing to look up, so recall matters more than speed.

1. **Day 1: test yourself.** Run `./lab quiz kcna exam` before studying. The result lists your weakest domains first.
2. **Study those domains** in your course and the [cheat sheet](cheatsheets/kcna.md). Skip the ones you already know.
   For questions about the ecosystem, learn what each project in [CNCF projects](cncf-projects.md) is for.
3. **Every day: `./lab today`.** About 20 minutes: a quiz that starts with what you got wrong and your weakest
   domains, ten flashcards, and the next [walkthrough](../walkthroughs/README.md) to try on the cluster.
4. **See it for real.** The walkthroughs show each idea working on a cluster in a few commands, which makes the
   theory stick and gives you a head start on CKA. The [curriculum map](curriculum.md#kcna) lists the walkthroughs
   and exercises for each domain.
5. **Every few days: `./lab quiz kcna exam`**, then `./lab progress kcna`.
6. **Book the exam** when `./lab progress` says *ready to book* (three exam-mode scores of 85% or more in a row).
   Then switch focus with `./lab today kcsa` and repeat.

Each bank has 500 questions, so an exam draws a different 60 every time. Still use your Udemy course's practice
tests as a second opinion: a different author catches different gaps.

## Where time gets wasted

- Memorizing YAML. Generate it with `kubectl create ... --dry-run=client -o yaml`, or copy it from the docs.
- Finishing a course before touching a cluster.
- Studying what is no longer in the curriculum. Older courses may cover removed topics and miss Gateway API, Helm
  and Kustomize. Compare yours with the [curriculum map](curriculum.md).
- Perfecting one exam question. Flag it, move on, and come back.

## In the exam

- Read which host, cluster and namespace the task wants before you type.
- Do the quick ones first.
- Check each answer as you finish it: does the Pod run, does the request succeed?
- Only specific sites may be opened, and the list differs per exam. See
  [resources allowed](https://docs.linuxfoundation.org/tc-docs/certification/certification-resources-allowed).
  Nothing may be opened in the multiple-choice exams.

Track your progress in [notes/courses.md](../notes/courses.md) and with `./lab list`.

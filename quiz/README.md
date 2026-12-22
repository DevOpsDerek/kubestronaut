# Quizzes

Original multiple-choice questions for all six exams: **500 for each**, divided among the domains in the
official proportions.

| Exam | Format | What the quiz is for |
|---|---|---|
| KCNA, KCSA | Multiple choice | The real exam format. Use `exam` mode as your mock. |
| CKA, CKAD, CKS, CKNE | Hands-on | Concepts, flags and commands you need to recall quickly. Practise the tasks themselves with `./lab begin` and `./lab mock`. |

```bash
./lab quiz kcna           # 10 random questions, with an explanation after each
./lab quiz kcna 25        # choose how many
./lab quiz kcna weak      # questions you missed first, then your weakest domains (add a number for more)
./lab quiz kcna missed    # only the ones you have got wrong
./lab quiz kcna exam      # 60 in 90 minutes, no feedback until the end (KCNA and KCSA only)
./lab progress kcna       # your trend, per-domain accuracy and whether you are ready to book
```

Every quiz ends with your score per domain, weakest first. The options are shuffled each time. A question you
miss stays on the `missed` list until you get it right. Each result is saved in `.state/quiz-history`, which
`weak` and `progress` read; exam results also appear in `./lab mock history`.

## When are you ready?

`./lab progress` says **ready to book** when:

- **KCNA, KCSA:** your last three `exam` mode scores are all 85% or more. The pass mark is 75%, so this leaves
  a margin for nerves and unfamiliar wording.
- **CKA, CKAD, CKS, CKNE:** your last two mock exams are 80% or more (the pass mark is 66% or 67%).

With 500 questions, an exam draws a fresh 60 each time, so remembering answers is less of a risk than it was.
Still use your course's practice tests as a second opinion.

## The rest of the daily routine

- `./lab today` runs a 20-question `weak` quiz and 10 flashcards for your focus exam, then points to the next
  walkthrough or exercise. Change the focus with `./lab today kcsa`.
- `./lab cards kcna` is spaced-repetition flashcards: see [cards/README.md](../cards/README.md).
- `./lab walk kcna` lists short guided tours on the cluster: see [walkthroughs/README.md](../walkthroughs/README.md).

## Adding questions

The best time is just after you get something wrong. Each line has eight fields:

```text
domain|question|option a|option b|option c|option d|correct letter|why it is correct
```

Do not use the `|` character inside a field, or refer to options by letter in the explanation, because they
move. Use one of the domain names already in the file, so the per-domain scores stay meaningful.

Then run `scripts/validate-content.sh`. It checks every line has eight fields, the answer is a to d, no two
options are the same, there are no duplicate questions, and explanations do not name a letter. It also fails a
bank where the correct option is the longest in more than half the questions, because then you could pass by
picking the longest answer. Make wrong options as specific and as long as the right one. CI runs it too.

Do not add real exam questions, or questions copied from a paid course.

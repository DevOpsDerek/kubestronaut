# Quizzes

Original multiple-choice questions for KCNA and KCSA: 60 for each, divided among the domains in the official
proportions.

```bash
./lab quiz kcna           # 10 random questions, with an explanation after each
./lab quiz kcna 25        # choose how many
./lab quiz kcna missed    # only the ones you have got wrong
./lab quiz kcna exam      # all 60 in 90 minutes, no feedback until the end
```

Every quiz ends with your score per domain, weakest first, so you know what to study next. The options are shuffled each
time. A question you miss stays on the `missed` list until you get it right. Exam results are saved with your mock exams in
`./lab mock history`.

90 minutes is the official time limit for both exams. 60 questions is what public study guides report; check your exam's
page.

## Adding questions

The best time is just after you get something wrong. Each line has eight fields:

```text
domain|question|option a|option b|option c|option d|correct letter|why it is correct
```

Do not use the `|` character inside a field, or refer to options by letter in the explanation, because they move. Do not add
real exam questions, or questions copied from a paid course.

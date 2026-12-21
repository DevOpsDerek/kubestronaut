# Walkthroughs

Short, guided looks at a real cluster for the multiple-choice exams. They are not graded: you run the commands, read
the output and answer the questions at the end of each one in your head. Each takes about 10 minutes and uses only
`kubectl`, so it works on the local cluster and on AKS.

```bash
./lab up local          # or: ./lab up aks
./lab walk kcna         # prints the next walkthrough you have not read, and marks it read
./lab walk kcna list    # all of them, with the ones you have read ticked
./lab walk kcna 3       # a particular one
./lab shell             # run the commands in here
```

Everything a walkthrough creates goes in the namespace `walk`, and each ends with the command that deletes it.

# Flashcards

Short facts to recall without thinking: one card per line, `front|back`.

```bash
./lab cards kcna        # 15 cards
./lab cards kcsa 40     # choose how many
```

Each card is shown front first. Say the answer to yourself, press Enter to see the back, then mark honestly
whether you knew it (`q` stops early).

Cards use a simple Leitner system with five boxes. New cards start in box 1. A card you know moves up one box;
a card you miss goes back to box 1. Each session shows the lowest boxes first, shuffled within each box, so the
cards you struggle with come up most often and the ones you know well rarely. Your boxes are kept in
`.state/cards-<exam>`.

`./lab progress` shows how many cards are new, learning (box 1 or 2) and known (box 3 to 5). `./lab today`
includes 10 cards a day.

## Adding cards

Add a line to `cards/<exam>.txt`. Keep the back short: one fact, not a paragraph. A new file such as
`cards/cka.txt` works straight away. Run `scripts/validate-content.sh` afterwards: it rejects lines without
exactly one `|` and duplicate fronts.

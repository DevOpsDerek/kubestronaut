# vim and tmux: editing fast in the exam terminal

Most hands-on exam time goes into editing YAML. `vim` (or `vi`) is always available; `nano` usually is too, but
vim is worth learning for speed. `tmux` lets you split the terminal so you can read docs output and edit at the
same time.

## Set vim up for YAML

Put this in `~/.vimrc` at the start of the exam (it takes 20 seconds):

```vim
set expandtab tabstop=2 shiftwidth=2 autoindent
set number
syntax on
```

`expandtab` makes Tab insert spaces: YAML does not allow tab characters. `shiftwidth=2` makes `>` indent by two.

## The vim keys you need

vim has modes. **Normal** mode (press `Esc`) is for moving and commands; **Insert** mode (`i`) is for typing.

| Keys | What they do |
|---|---|
| `i` / `a` / `o` | Insert before the cursor / after it / on a new line below. `O` opens a line above. |
| `Esc` | Back to normal mode. Press it whenever you are unsure. |
| `:w` / `:q` / `:wq` / `:q!` | Save / quit / save and quit / quit without saving. `ZZ` also saves and quits. |
| `gg` / `G` / `:42` | Go to the first line / last line / line 42. |
| `w` / `b` / `0` / `$` | Next word / previous word / start of line / end of line. |
| `/text` then `n` | Search forwards; `n` next match, `N` previous. |
| `dd` / `5dd` | Delete (cut) a line / 5 lines. |
| `yy` / `5yy` | Copy a line / 5 lines. |
| `p` / `P` | Paste below / above. |
| `u` / `Ctrl+r` | Undo / redo. |
| `.` | Repeat the last change. |
| `x` / `cw` / `C` | Delete a character / change a word / change to the end of the line. |
| `V` then `j`/`k` | Select whole lines. Then `>` or `<` to indent or unindent them, `d` to cut, `y` to copy. |
| `:%s/old/new/g` | Replace everywhere in the file. `:10,20s/old/new/g` for lines 10 to 20. |
| `:set paste` | Before pasting from the browser: stops vim re-indenting pasted text. `:set nopaste` afterwards. |
| `Ctrl+v`, select, `I# Esc` | Block select, then insert `# ` at the start of each line (comment out a block). |

To fix the indentation of a pasted block: select it with `V`, then press `>` or `<` until it lines up.

## kubectl edit uses your editor

`kubectl edit` opens `$KUBE_EDITOR`, then `$EDITOR`, then `vi`. To use nano instead:
`export KUBE_EDITOR=nano`.

## tmux

| Keys / command | What it does |
|---|---|
| `tmux` | Starts a session. `tmux attach` reconnects to it after a disconnect. |
| `Ctrl+b` then `%` | Splits the window side by side. |
| `Ctrl+b` then `"` | Splits top and bottom. |
| `Ctrl+b` then arrow key | Moves between panes. |
| `Ctrl+b` then `z` | Zooms the current pane to full size, and back. |
| `Ctrl+b` then `c` / `n` / `p` | New window / next window / previous window. |
| `Ctrl+b` then `[` | Scroll mode: arrow keys or Page Up to read old output, `q` to leave. |
| `Ctrl+b` then `x` | Closes the pane. |
| `exit` | Closes the shell in the pane. |

A useful layout: run `kubectl get pods -w` in one pane while you edit and apply in the other.

## Exam terminal tips

- Copy and paste in the exam's remote desktop terminal usually uses `Ctrl+Shift+C` and `Ctrl+Shift+V`.
- The exam provides `k` as an alias and completion for it. Set your own extra aliases at the start if you use
  them, and put them in `~/.bashrc` so new terminals have them.
- When you `ssh` to a node, your aliases and `.vimrc` do not come with you: on the node, use the full commands
  and `:set expandtab` if needed.

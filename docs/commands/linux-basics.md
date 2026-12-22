# Linux basics for the Kubernetes exams

The hands-on exams run in a Linux terminal: you edit files, search logs, read YAML and move between nodes. These
are the commands that come up most, and what each one does. Run `man COMMAND` or `COMMAND --help` for more.

**Contents**: [Moving around](#moving-around) · [Reading files](#reading-files) ·
[Searching](#searching) · [Changing text](#changing-text) · [Files and permissions](#files-and-permissions) ·
[Processes](#processes) · [Disks and memory](#disks-and-memory) · [Users, sudo and SSH](#users-sudo-and-ssh) ·
[Shell tricks](#shell-tricks) · [jq and yq](#jq-and-yq) · [Encoding](#encoding)

## Moving around

| Command | What it does |
|---|---|
| `pwd` | Prints the folder you are in. |
| `cd /etc/kubernetes` | Changes folder. `cd -` goes back to the previous one; `cd ~` (or `cd`) goes home. |
| `ls -la` | Lists files, including hidden ones (`-a`), with owner, permissions, size and date (`-l`). `-lh` shows sizes as K/M/G; `-lt` sorts newest first. |
| `tree -L 2 dir` | Shows a folder as a tree, two levels deep (if installed). |
| `hostname` | The machine's name. Check it after `ssh` so you know which node you are on. |

## Reading files

| Command | What it does |
|---|---|
| `cat file` | Prints the whole file. `cat -n` adds line numbers. |
| `less file` | Scrolls through a file. `/word` searches, `n` next match, `G` end, `g` start, `q` quits. |
| `head -n 20 file` / `tail -n 20 file` | First or last 20 lines. |
| `tail -f /var/log/syslog` | Keeps printing new lines as they are written. Ctrl+C stops it. |
| `wc -l file` | Counts lines. `k get pods --no-headers \| wc -l` counts Pods. |
| `diff a.yaml b.yaml` | Shows the lines that differ. `diff -u` gives the familiar `+`/`-` format. |
| `file x` | Says what kind of file it is (text, binary, certificate...). |

## Searching

| Command | What it does |
|---|---|
| `grep -n word file` | Lines containing `word`, with line numbers. `-i` ignores case; `-v` shows lines **without** it; `-c` counts; `-w` matches whole words only. |
| `grep -r 'etcd' /etc/kubernetes/` | Searches every file under a folder. `-l` prints only file names. |
| `grep -E 'error\|fail'` | Extended regular expressions: `\|` means or, `+` one or more, `?` optional. |
| `grep -A 3 -B 2 word` | Also shows 3 lines after and 2 before each match: useful for YAML context. |
| `find / -name kubelet.conf 2>/dev/null` | Finds files by name anywhere, hiding permission errors. `-iname` ignores case; `-type f` files only; `-type d` folders; `-mmin -10` changed in the last 10 minutes; `-size +100M` large files. |
| `find /var/log -name '*.log' -exec grep -l error {} +` | Runs a command on each file found. |
| `which kubelet` | Where a command's program is. `type k` also shows aliases. |

## Changing text

| Command | What it does |
|---|---|
| `sed -i 's/old/new/' file` | Replaces the first `old` on each line, in the file itself (`-i`). Add `g` (`s/old/new/g`) for every match. Use another separator when the text has slashes: `s\|/old/path\|/new/path\|`. |
| `sed -n '10,20p' file` | Prints lines 10 to 20. |
| `sed -i '/pattern/d' file` | Deletes lines that match. |
| `awk '{print $1, $3}'` | Prints columns 1 and 3 (split on spaces). `-F:` splits on another character; `NR>1` skips the header. Example: `k get pods \| awk 'NR>1 {print $1}'`. |
| `cut -d: -f1 /etc/passwd` | Column 1 of colon-separated text. |
| `sort` / `sort -k3 -n` | Sorts lines, or by column 3 numerically. `-r` reverses; `-h` understands 1K, 2M. |
| `uniq -c` | Counts repeated lines (sort first): `... \| sort \| uniq -c \| sort -rn`. |
| `tr 'a-z' 'A-Z'` / `tr -d '\n'` | Swaps or deletes characters. |
| `tee file` | Writes input to a file **and** the screen. `tee -a` appends. `echo x \| sudo tee /root/f` writes where your shell cannot. |
| `xargs` | Turns input lines into arguments: `k get pods -o name \| xargs -n1 k describe`. |

## Files and permissions

| Command | What it does |
|---|---|
| `cp a b` / `cp -r dir1 dir2` | Copies a file or a folder. `cp -p` keeps permissions and times: use it for backups of config files. |
| `mv a b` | Moves or renames. |
| `rm file` / `rm -r dir` | Deletes. There is no undo. |
| `mkdir -p a/b/c` | Makes a folder and any missing parents. |
| `touch file` | Creates an empty file, or updates its time. |
| `ln -s target link` | A symbolic link. |
| `chmod 600 file` | Sets permissions: owner read+write only. `644` = owner rw, others read; `755` = executable by all; `400` = owner read only (private keys). `chmod +x script` makes it executable. |
| `chown root:root file` | Changes owner and group. `-R` for a whole folder. |
| `stat file` | Size, permissions (also in numbers), owner and times. |
| `tar czf backup.tgz dir/` / `tar xzf backup.tgz` | Creates or extracts a gzipped archive. `tar tzf` lists its contents. |
| `> file` | Empties a file (keeps it, so open handles still work). |

Permission digits: read = 4, write = 2, execute = 1, added per group (owner, group, others). `640` = owner rw,
group r, others nothing.

## Processes

| Command | What it does |
|---|---|
| `ps aux` | Every process with its user, CPU, memory and full command. `ps -ef` is the other common format. |
| `ps aux \| grep kube-apiserver` | Is it running, and with which flags? On a node this shows the real command line of control plane components. |
| `ps -eo pid,user,comm,args --sort=-%cpu \| head` | Chosen columns, busiest first. |
| `pgrep -a kubelet` | Process IDs (and with `-a`, command lines) by name. |
| `kill PID` / `kill -9 PID` | Asks a process to stop / forces it. `pkill name` by name. |
| `top` / `htop` | Live CPU and memory per process. In `top`: `M` sorts by memory, `P` by CPU, `q` quits. |
| `lsof -i :6443` | Which process has a port or file open (if installed). `ss -tlnp` also works: see the networking guide. |
| `nsenter -t PID -n ip addr` | Runs a command inside another process's namespaces: here the network namespace of a container's process. |
| `cat /proc/PID/status` | A process's details, such as `CapEff` (capabilities) and `Seccomp`. `/proc/PID/cmdline` and `/proc/PID/environ` show its command and environment. |
| `strace -f -p PID` | Shows the system calls a process makes (for building seccomp profiles, or debugging). |

## Disks and memory

| Command | What it does |
|---|---|
| `df -h` | Free space per file system. A full `/var` stops the kubelet and container runtime from working. |
| `du -sh /var/log/*` | How much space each item takes. `du -sh * \| sort -h` to find the biggest. |
| `free -h` | Memory and swap. Kubelets require swap to be off unless configured otherwise. |
| `lsblk` | Disks and partitions. |
| `mount \| grep /var/lib` / `findmnt` | What is mounted where, with options such as `ro` or `noexec`. |
| `swapoff -a` | Turns swap off (until reboot; remove it from `/etc/fstab` to make it permanent). |

## Users, sudo and SSH

| Command | What it does |
|---|---|
| `whoami` / `id` | Your user, and its user ID, group ID and groups. |
| `sudo -i` | Becomes root with root's environment. Many node tasks (kubelet config, manifests, etcd) need root. |
| `sudo COMMAND` | Runs one command as root. |
| `ssh node01` | Logs into another machine. The exam tells you which nodes you can reach; `exit` brings you back. Always check where you are before changing files. |
| `scp file node01:/tmp/` | Copies a file to another machine. |
| `su - user` | Becomes another user. |

## Shell tricks

| Item | What it does |
|---|---|
| `Ctrl+R` | Searches your command history. Type part of an old command, `Ctrl+R` again for older matches. |
| `history \| grep etcdctl` | Old commands containing a word. `!123` runs number 123 again. |
| `!!` / `sudo !!` | The last command again / again as root. |
| `!$` | The last argument of the previous command. |
| `cmd > file` / `cmd >> file` / `cmd 2>&1` | Writes output to a file / appends / includes errors. |
| `cmd1 && cmd2` / `cmd1 \|\| cmd2` | Runs cmd2 only if cmd1 succeeded / failed. |
| `export VAR=value` | Sets a variable for this shell and the programs it starts. `env` lists them. |
| `$(cmd)` | Uses a command's output inside another: `k logs $(k get pod -l app=web -o name \| head -1)`. |
| `cat <<EOF > file ... EOF` | Writes several lines to a file (a "here document"). Quote it, `<<'EOF'`, to stop `$` being expanded. |
| `for p in a b c; do echo $p; done` | A loop. |
| `watch -n 2 kubectl get pods` | Re-runs a command every 2 seconds. |
| `alias k=kubectl` | A shortcut. Put aliases in `~/.bashrc` to keep them. |

## jq and yq

`jq` filters JSON; `yq` does the same for YAML (if installed). Both are far quicker than reading long output by eye.

| Command | What it does |
|---|---|
| `k get pod web -o json \| jq .spec.containers[0].image` | Prints one field. `-r` prints strings without quotes. |
| `jq '.items[].metadata.name'` | One field from every item in a list. |
| `jq '.items[] \| select(.status.phase != "Running") \| .metadata.name'` | Filters a list. |
| `jq '[.items[] \| select(.spec.nodeName == "n1")] \| length'` | Counts matches. |
| `jq -c 'select(.verb == "delete")' audit.log` | Filters a file with one JSON object per line, such as an audit log, printing each match on one line. |
| `jq 'keys'` | Lists an object's fields: handy for exploring. |
| `yq '.spec.template.spec.containers[0].image' deploy.yaml` | Reads a YAML file. `yq -i '.spec.replicas = 3' f.yaml` edits it in place. |

## Encoding

| Command | What it does |
|---|---|
| `echo -n 's3cret' \| base64` | Encodes for a Secret's `data` field. Always use `-n`, or the newline is encoded too. |
| `echo 'czNjcmV0' \| base64 -d` | Decodes. `k get secret db -o jsonpath='{.data.password}' \| base64 -d` reads a Secret. |
| `base64 -w0 file` | Encodes a file on one line (Linux; macOS needs no flag). Used for a CSR's `spec.request`. |
| `sha256sum file` / `sha512sum file` | A checksum, for verifying downloaded binaries against the published one. |
| `head -c 32 /dev/urandom \| base64` | A random 32-byte key, for an EncryptionConfiguration. |

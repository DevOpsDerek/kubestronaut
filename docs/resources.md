# Other resources

Free material worth using beside this repo and your courses.

## Official

| Resource | Use it for |
|---|---|
| [CNCF curricula](https://github.com/cncf/curriculum) | The definitive list of what each exam covers |
| [Resources allowed](https://docs.linuxfoundation.org/tc-docs/certification/certification-resources-allowed) | What you may open during each exam |
| [Kubernetes documentation](https://kubernetes.io/docs/) | The final word when two sources disagree |
| [Killer.sh](https://killer.sh) | Two simulator sessions come with each hands-on exam |

## Community

| Resource | Use it for | Take care |
|---|---|---|
| [Killercoda CKNE scenarios](https://killercoda.com/ckne) | More hands-on practice in the browser | |
| [CKNE beta write-up](https://jkroepke.de/2026/09/preparing-for-ckne-what-i-learned-from-the-beta-exam/) | What to prioritize for CKNE | Describes the beta; the released exam may differ |
| [CNCF-Certification-Notes](https://github.com/rashidwassan/CNCF-Certification-Notes) | A second, compact summary of KCNA, KCSA, CKA, CKAD and CKS | See below |

### About CNCF-Certification-Notes

One person's study notes. Useful as a checklist: skim the headings and look up any term you cannot explain. For KCSA its
lists of tools and frameworks are helpful.

It has no licence, so read it there and do not copy it into this repo. Its KCSA notes also have a
section headed "DUMPS" (mostly ordinary notes) and, at the end, practice questions with no stated source. Nothing shows that
they are leaked, but nothing rules it out, so this repo does not use them.

These points were wrong or out of date in its KCNA and KCSA notes when checked in December 2026:

| The notes say | In fact |
|---|---|
| `--encryption-provider-config` goes in the etcd manifest | It is a flag of the **API server** |
| Adding a `NoSchedule` taint evicts running Pods | Only `NoExecute` evicts. `NoSchedule` affects new Pods |
| A toleration uses `operator: "="` and `effect: "No Schedule"` | `operator: Equal` and `effect: NoSchedule` |
| Creating a ServiceAccount also creates a token | Not since 1.24. Pods get short-lived tokens |
| Enable Pod policies with the `PodSecurityPolicy` plugin | Removed in 1.25. Pod Security Admission is built in |
| Use `--basic-auth-file` for static passwords | Removed in 1.19 |
| The Baseline level blocks `allowPrivilegeEscalation` and NFS volumes | Only Restricted does |
| Docker mainly uses LXC | It has used runc, through containerd, for years |
| Port 2380 is for etcd clients | 2380 is between etcd members. Clients use 2379 |
| Kubestronaut needs five certifications | Six from 15 February 2027 |

Finding mistakes like these is good revision in itself.

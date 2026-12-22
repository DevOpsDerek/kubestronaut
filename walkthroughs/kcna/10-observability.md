# 10. Logs, metrics and events: what a cluster tells you

Exam domain: Cloud Native Architecture (observability), Container Orchestration (troubleshooting).

Observability rests on three kinds of signal: **logs** (what happened, as text), **metrics** (numbers over time) and
**traces** (one request's path through many services). Kubernetes gives you the first two out of the box, plus
**events** about its own objects.

```bash
kubectl create namespace walk
kubectl -n walk run talker --image=busybox:1.37 --overrides='{"spec":{"nodeName":"kubestronaut-worker"}}' -- sh -c '
  i=0; while true; do i=$((i+1)); echo "request $i served"
  [ $((i % 5)) -eq 0 ] && echo "ERROR: slow database" >&2; sleep 1; done'
kubectl -n walk wait --for=condition=Ready pod/talker --timeout=2m
sleep 10
```

## Logs

A container's logs are whatever it writes to **stdout and stderr**. The runtime stores them on the node, and
`kubectl logs` reads them through the kubelet:

```bash
kubectl -n walk logs talker --tail=4
kubectl -n walk logs talker --since=3s --timestamps
kubectl -n walk logs talker | grep -c ERROR
```

Other flags worth knowing: `-f` follows the log live, `-c NAME` picks one container of several, and `--previous`
shows the log of the container that ran before the last restart, which is where the reason for a crash usually is.

On the node they are plain files, one folder per Pod:

```bash
# on the node: ./lab node kubestronaut-worker
ls /var/log/pods | grep walk
tail -n 3 /var/log/pods/walk_talker_*/talker/0.log
ls -l /var/log/containers | grep -m 1 talker
```

Each line carries a timestamp, the stream (`stdout` or `stderr`) and `F` for a full line (`P` marks a line split in
parts). The kubelet rotates these files and they are deleted with the Pod, so clusters run a **log agent** (Fluent Bit,
Fluentd, the OpenTelemetry Collector) as a DaemonSet that reads `/var/log/containers` on every node and ships the lines
to a central store.

## Metrics

**metrics-server** collects current CPU and memory use from every kubelet. It is what `kubectl top` and the
HorizontalPodAutoscaler read. A new Pod needs up to a minute before it has numbers:

```bash
for i in $(seq 24); do kubectl -n walk top pod talker >/dev/null 2>&1 && break; sleep 5; done    # up to 2 minutes
kubectl -n walk top pod talker
kubectl top nodes
kubectl top pods -A --sort-by=memory | head -n 5
kubectl get --raw /apis/metrics.k8s.io/v1beta1/namespaces/walk/pods/talker | jq '.containers[0].usage'
```

The components themselves publish many more metrics, in the **Prometheus text format**, at `/metrics`:

```bash
kubectl get --raw /api/v1/nodes/kubestronaut-worker/proxy/metrics/resource | grep -E '^# (HELP|TYPE) container_memory|pod="talker"'
kubectl get --raw /metrics | grep -m 3 '^apiserver_request_total'
```

Each line is `name{labels} value [timestamp]`. `# TYPE` says what kind of number it is: a **counter** only goes up
(requests served, CPU seconds used), a **gauge** goes up and down (memory in use), and a **histogram** counts
observations in buckets (request durations). The kubelet also serves `/metrics/cadvisor`, with many more series per
container.

**Prometheus** collects metrics by pulling (scraping) each `/metrics` endpoint on a schedule; a short job that ends
before it can be scraped pushes to a **Pushgateway** instead. Prometheus stores the samples as time series and answers
queries in **PromQL**, **Grafana** draws dashboards from it, and **Alertmanager** sends the alerts.
`./lab addon monitoring` installs that whole stack (kube-prometheus-stack).

## Events

Events are Kubernetes' own log: scheduling decisions, image pulls, probe failures, kills. They are kept for about an
hour.

```bash
kubectl -n walk events
kubectl events -A --types=Warning | tail -n 5
```

## Traces

A trace follows one request through every service it touches, as a tree of timed **spans**, so you can see which hop
was slow. Apps must be instrumented to produce them, today usually with **OpenTelemetry** (a CNCF project with one API
and SDK for traces, metrics and logs), and a backend such as Jaeger stores and shows them. Kubernetes does not collect
traces for your apps by itself.

| Signal | Kubernetes gives you | Usual cloud native tools |
| --- | --- | --- |
| logs | `kubectl logs`, files in `/var/log/pods` | Fluent Bit, Fluentd, Loki, Elasticsearch |
| metrics | metrics-server (`kubectl top`), `/metrics` on every component | Prometheus, Grafana, Alertmanager |
| traces | nothing for your apps | OpenTelemetry, Jaeger |
| events | `kubectl events` | an event exporter to keep them longer |

Check yourself:

1. Where must an app write its logs for `kubectl logs` to show them?
2. Why does a cluster need a log agent on every node, if `kubectl logs` already works?
3. What is the difference between a counter and a gauge? Give an example of each.
4. Does Prometheus push metrics or pull them?

Clean up: `kubectl delete namespace walk`

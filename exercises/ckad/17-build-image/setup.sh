# shellcheck shell=bash
new_ns ckad-17
d="$ROOT/work/ckad-17"; rm -rf "$d"; mkdir -p "$d"
cat >"$d/greet.sh" <<'SH'
#!/bin/sh
while true; do echo "hello from greeter"; sleep 10; done
SH
cat >"$d/Dockerfile" <<'DOCKER'
FROM busybox:1.37
COPY greet.sh /app/greet.sh
RUN chmod +x /app/greet.sh
USER 1000
CMD ["/app/greet"]
ENTRYPOINT
DOCKER

# Docker, Podman and images

The CKAD asks you to build and modify container images, and the CKS to make them smaller and safer. The exam
machines may have Docker or Podman; their commands are almost identical (`podman` accepts the same arguments as
`docker` for everything below). Lab exercises: `ckad-17`, `cks-17`, `cks-19`.

## Building

| Command | What it does |
|---|---|
| `docker build -t app:v1 .` | Builds an image from the `Dockerfile` in the current folder and tags it `app:v1`. |
| `docker build -t app:v1 -f build/Dockerfile .` | Uses a Dockerfile elsewhere. The final `.` is the build context: the files `COPY` can see. |
| `docker build --no-cache -t app:v1 .` | Builds from scratch, ignoring cached layers. |
| `docker build --build-arg VERSION=1.2 -t app:v1 .` | Passes a value to an `ARG` in the Dockerfile. |
| `docker history app:v1` | The layers and the instruction that made each, with sizes: find what makes an image big. |
| `docker image inspect app:v1` | The image's config: user, entrypoint, command, environment, labels. |

## Running and testing locally

| Command | What it does |
|---|---|
| `docker run --rm app:v1` | Runs it once and removes the container afterwards. |
| `docker run -d --name app -p 8080:80 app:v1` | Runs in the background, publishing container port 80 on local port 8080. |
| `docker run --rm -it --entrypoint sh app:v1` | A shell instead of the normal entrypoint, to look inside. |
| `docker ps` / `docker ps -a` | Running / all containers. |
| `docker logs app` / `docker exec -it app sh` | Output of / a shell in a running container. |
| `docker stop app && docker rm app` | Stops and removes it. |

## Moving images

| Command | What it does |
|---|---|
| `docker tag app:v1 registry.example.com/team/app:v1` | Gives the image a name in a registry. |
| `docker login registry.example.com` | Stores credentials for a registry. |
| `docker push registry.example.com/team/app:v1` | Uploads it. |
| `docker pull IMAGE` | Downloads it. |
| `docker save app:v1 -o app.tar` / `docker load -i app.tar` | Exports an image to a file / imports it. A task may ask you to save an image as a tar file. |
| `docker images` / `docker rmi app:v1` | Lists / deletes local images. `docker image prune` removes unused ones. |
| `docker inspect --format '{{index .RepoDigests 0}}' IMAGE` | The image's registry digest, for pinning by `@sha256:`. |

Getting a locally built image into a cluster: push it to a registry the nodes can reach; or, on kind,
`kind load docker-image app:v1 --name kubestronaut`; or, on a containerd node,
`ctr -n k8s.io images import app.tar`. Then set `imagePullPolicy: Never` or `IfNotPresent` so the kubelet does
not try to pull it.

## A good Dockerfile

```dockerfile
FROM golang:1.25 AS build            # build stage: compilers and tools
WORKDIR /src
COPY . .
RUN CGO_ENABLED=0 go build -o /app .

FROM gcr.io/distroless/static:nonroot  # final stage: only what the app needs
COPY --from=build /app /app
USER 65532                            # numeric, non-root
ENTRYPOINT ["/app"]
```

- **Pin the base image** to a version (or digest), never `latest`.
- **Multi-stage builds** leave compilers and build tools out of the final image.
- **Run as a numeric non-root user** (`USER 10001`), so `runAsNonRoot` can verify it.
- **No secrets** in `ENV`, `ARG` or copied files: they stay in the image layers forever.
- **Do not pipe downloads into a shell** (`curl ... | sh`); download, verify a checksum, then run.
- **Use `.dockerignore`** to keep `.git`, credentials and build output out of the context.
- `CMD` gives default arguments; `ENTRYPOINT` is the program. In a Pod, `command` replaces `ENTRYPOINT` and
  `args` replaces `CMD`.

## Podman and Buildah differences

- `podman` runs without a background daemon and, by default, without root.
- `buildah bud -t app:v1 .` builds from a Dockerfile (Podman uses Buildah underneath).
- Short image names may prompt for a registry: use full names such as `docker.io/library/nginx:1.27`.

title: Build an image and run it
domain: Application Design and Build
minutes: 8
targets: local
namespace: ckad-17
---
# Build an image and run it

`work/ckad-17/` has a small app and a `Dockerfile` that does not build.

1. Fix the `Dockerfile` and build the image as `lab/greeter:v1` with Docker (or Podman).
2. Load it into the cluster's nodes: `kind load docker-image lab/greeter:v1 --name kubestronaut`
   (in the exam you would push to a registry instead).
3. Create a Deployment `greeter` in namespace `ckad-17` with 1 replica running that image. It must never try to
   pull it from a registry.

The app prints `hello from greeter` to its log.

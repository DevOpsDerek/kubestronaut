title: Prepare content with an init container
domain: Application Design and Build
minutes: 6
targets: local aks
namespace: ckad-11
---
# Prepare content with an init container

In namespace `ckad-11`, create a Pod `web`:

- An init container `fetch` (image `busybox:1.37`) writes the text `hello from init` into `/work/index.html`.
- The main container `server` (image `busybox:1.37`) runs `httpd -f -p 8080 -h /www` and serves that file.
- Share the file through an `emptyDir` volume called `content`, mounted at `/work` in `fetch` and at `/www`
  in `server`.

Test: `kubectl -n ckad-11 exec web -c server -- wget -qO- localhost:8080`

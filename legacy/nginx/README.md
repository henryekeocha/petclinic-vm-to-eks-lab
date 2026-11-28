# legacy/nginx

`nginx.conf` replaces the default config on the web VM: port 80 -> `api-gateway:8080` (resolved via `/etc/hosts`), and adds the response header `X-Served-By: legacy-vm`. `scripts/verify/traffic-split.sh` counts that header to show the VM/Kubernetes split.

#!/bin/bash
# web VM: nginx in front of the api-gateway. The internet never sees Java directly.
set -euxo pipefail
dnf install -y nginx
cp /opt/petclinic/nginx/nginx.conf /etc/nginx/nginx.conf
nginx -t                      # check the file before using it
systemctl enable --now nginx

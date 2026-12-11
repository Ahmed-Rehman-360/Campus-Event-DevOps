# Frontend: nginx serving static assets, proxying PHP to the backend tier.
# Build context = the source tree AFTER patches/apply_patches.sh has run,
# PLUS nginx.conf copied to the context root by the build step:
#   cp docker/nginx.conf <staging>/nginx.conf
# (docker/nginx.conf lives in the DevOps repo, not in the source tree, so
# it cannot be COPYed from inside the source-tree context directly.)
# Only static assets are copied into this image — NO PHP files — so nginx
# can never serve PHP itself; every *.php request is fastcgi_passed to
# backend:9000 (see nginx.conf). Image tag is set by Jenkins
# (v<BUILD_NUMBER>); the image is loaded into Minikube with
# `minikube image load` — no registry.
FROM nginx:alpine

RUN apk update && apk upgrade --no-cache

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY app1_admin_president/assets/ /usr/share/nginx/html/app1_admin_president/assets/
COPY app2_student_member/assets/ /usr/share/nginx/html/app2_student_member/assets/

# Mount point for the shared uploads volume (Kubernetes mounts the same
# hostPath volume here in the frontend Pod, read-only, at
# /var/www/html/backend/uploads; nginx.conf aliases /uploads/ to it).
# mkdir here keeps plain `docker run` (Phase 1 local test) working.
RUN mkdir -p /var/www/html/backend/uploads

EXPOSE 80

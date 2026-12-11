# Backend: PHP-FPM serving the app (php-fpm + nginx are separate tiers).
# Build context = the source tree AFTER patches/apply_patches.sh has run
# (app1_admin_president/, app2_student_member/, backend/ at the context root).
# Do NOT build from the raw source repo: DB config, URL prefixes and the
# bug fixes in patches/ are required for the app to run in Kubernetes.
# Image tag is set by Jenkins (v<BUILD_NUMBER>); see Jenkinsfile (Phase 3).
# The image is loaded into Minikube with `minikube image load` — no registry.
FROM php:8.1-fpm

# mysqli (mysqlnd, required for get_result()/fetch_all()) and pdo_mysql.
# The code uses only mysqli + core extensions (password_hash, json,
# session, filter, date). No GD/curl/mbstring calls exist in the repo.
# docker-php-ext-install also enables the extensions it builds.
RUN DEBIAN_FRONTEND=noninteractive apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*

RUN docker-php-ext-install -j"$(nproc)" mysqli pdo pdo_mysql \
    && docker-php-ext-enable mysqli pdo_mysql

# php-fpm must NOT clear the environment: DB_HOST/DB_USER/DB_PASS/DB_NAME
# arrive as container env vars (from the Kubernetes Secret) and PHP reads
# them with getenv() in overlay/backend/config.php. The stock
# php:8.1-fpm www.conf sets clear_env=yes, which wipes them.
RUN printf '[www]\nclear_env = no\n' > /usr/local/etc/php-fpm.d/zz-clear-env.conf

# Same directory tree as the source repo, so relative includes work:
# /var/www/html/app1_admin_president, /var/www/html/app2_student_member,
# /var/www/html/backend (with backend/uploads below).
COPY backend/ /var/www/html/backend/
COPY app1_admin_president/ /var/www/html/app1_admin_president/
COPY app2_student_member/ /var/www/html/app2_student_member/

# Upload directories exist in the image; in Kubernetes the shared
# hostPath volume is mounted over backend/uploads and the backend
# Deployment initContainer chmods it 777. mkdir here keeps plain
# `docker run` (Phase 1 local test) working without a volume.
RUN mkdir -p /var/www/html/backend/uploads/events \
             /var/www/html/backend/uploads/users \
             /var/www/html/backend/uploads/verification \
    && chown -R www-data:www-data /var/www/html/backend/uploads

WORKDIR /var/www/html
EXPOSE 9000

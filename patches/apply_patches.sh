#!/usr/bin/env bash
# Apply DevOps-repo overlays and minimal patches to a fresh clone of the
# read-only source repo (Ahmed-Rehman-360/Campus-Event-Management).
# The source repo is NEVER modified in place and NO commit is made to it:
# this script works on a staging copy (default: ./source) that becomes the
# Docker build context. Idempotent: running it twice changes nothing the
# second time.
#
# Usage (from the DevOps repo root):
#   bash patches/apply_patches.sh [SOURCE_DIR] [OVERLAY_DIR]
# Defaults: SOURCE_DIR=./source  OVERLAY_DIR=./overlay
# Jenkins (Phase 3) calls it with explicit paths after cloning both repos.
set -euo pipefail

SRC_DIR="${1:-./source}"
OVERLAY_DIR="${2:-./overlay}"

if [ ! -f "$SRC_DIR/backend/config.php" ]; then
    echo "ERROR: $SRC_DIR/backend/config.php not found. Clone the source repo into $SRC_DIR first." >&2
    exit 1
fi
if [ ! -f "$OVERLAY_DIR/backend/config.php" ]; then
    echo "ERROR: $OVERLAY_DIR/backend/config.php not found. Run from the DevOps repo root, or pass OVERLAY_DIR." >&2
    exit 1
fi

# 1. Overlay files (mirror the source tree). These replace whole files:
#    backend/config.php (env DB config), both config_app.php (app base
#    paths), both includes/header.php + includes/sidebar.php ($app_base),
#    backend/ajax/get_notifications.php (single-handler fix).
echo "Copying overlay files into $SRC_DIR ..."
cp -a "$OVERLAY_DIR/." "$SRC_DIR/"

# 2. Strip the old XAMPP URL prefix from the remaining files that hardcode
#    it. backend/config.php is deliberately NOT in this list: its
#    'campus_event_management' string is the DB_NAME fallback, not a URL.
#    Overlay files are not in this list either: they are already fixed.
PREFIX_FILES=(
    app1_admin_president/admin/event_details.php
    app1_admin_president/admin/events.php
    app1_admin_president/dashboard.php
    app1_admin_president/president/assign_duty.php
    app1_admin_president/president/assign_organizer.php
    app1_admin_president/president/create_event.php
    app1_admin_president/president/delete_event.php
    app1_admin_president/president/edit_event.php
    app1_admin_president/president/event_details.php
    app1_admin_president/president/events.php
    app1_admin_president/shared/change_password.php
)
for f in "${PREFIX_FILES[@]}"; do
    [ -f "$SRC_DIR/$f" ] || { echo "ERROR: missing $f" >&2; exit 1; }
    sed -i \
        -e 's|/campus_event_management/app1_admin_president|/app1_admin_president|g' \
        -e 's|/campus_event_management/app2_student_member|/app2_student_member|g' \
        -e 's|/campus_event_management/backend|/backend|g' \
        -e 's|/campus_event_management/|/|g' \
        "$SRC_DIR/$f"
done

# 3. Fatal bug fix: $conn->insert_id() is not a mysqli method (the property
#    is $conn->insert_id). assignOrganizer() dies after a successful INSERT
#    without this fix. One line, backend/duty_winner_functions.php only.
sed -i 's/\$conn->insert_id()/$conn->insert_id/g' \
    "$SRC_DIR/backend/duty_winner_functions.php"

# 4. Make fragile relative requires deterministic under php-fpm.
#    Under Apache/XAMPP these happened to resolve; under php-fpm the
#    working directory is not the script directory, so 'config.php' /
#    'config_app.php' from a sub-directory file is not found reliably.
#    Root-level files that already sit next to config_app.php are untouched.
for f in backend/auth_functions.php backend/event_functions.php \
         backend/registration_functions.php backend/duty_winner_functions.php \
         backend/member_president_functions.php; do
    sed -i "s|require_once 'config.php';|require_once __DIR__ . '/config.php';|" \
        "$SRC_DIR/$f"
done
for f in app2_student_member/student/register_event.php \
         app2_student_member/student/join_team.php \
         app2_student_member/student/event_details.php \
         app2_student_member/member/update_timetable.php \
         app2_student_member/member/organizer_status.php \
         app2_student_member/member/event_details.php; do
    sed -i "s|require_once 'config_app.php';|require_once dirname(__DIR__) . '/config_app.php';|" \
        "$SRC_DIR/$f"
done
sed -i "s|require_once '../config_app.php';|require_once __DIR__ . '/../config_app.php';|" \
    "$SRC_DIR/app1_admin_president/admin/pending_approvals.php"
sed -i "s|include '../includes/header.php';|include __DIR__ . '/../includes/header.php';|" \
    "$SRC_DIR/app1_admin_president/admin/pending_approvals.php"
sed -i "s|include '../includes/footer.php';|include __DIR__ . '/../includes/footer.php';|" \
    "$SRC_DIR/app1_admin_president/admin/pending_approvals.php"

# 5. Fix header/footer includes that point at a non-existent sub-directory
#    includes/ folder: student/event_details.php, member/event_details.php,
#    member/update_timetable.php, member/organizer_status.php in app2.
#    (include, not require, so the original only warned and rendered
#    without a header/footer; the pages still need the fix to look right.)
for f in app2_student_member/student/event_details.php \
         app2_student_member/member/event_details.php \
         app2_student_member/member/update_timetable.php \
         app2_student_member/member/organizer_status.php; do
    sed -i "s|include __DIR__ . '/includes/header.php';|include dirname(__DIR__) . '/includes/header.php';|" \
        "$SRC_DIR/$f"
    sed -i "s|include __DIR__ . '/includes/footer.php';|include dirname(__DIR__) . '/includes/footer.php';|" \
        "$SRC_DIR/$f"
done

# 6. Static assets and AJAX calls.
#    Footer: <script src="assets/js/main.js"> resolves relative to the
#    page URL, so it 404s from every sub-directory page. Use $app_base
#    (set by the header included just before the footer).
#    main.js: fetch('ajax/...') has the same relative-URL problem and
#    there is no ajax/ directory under either portal; the endpoints live
#    at /backend/ajax/*.php (served by nginx -> php-fpm).
for f in app1_admin_president/includes/footer.php app2_student_member/includes/footer.php; do
    sed -i 's|src="assets/js/main.js"|src="<?= $app_base ?>/assets/js/main.js"|' \
        "$SRC_DIR/$f"
done
for f in app1_admin_president/assets/js/main.js app2_student_member/assets/js/main.js; do
    sed -i "s|fetch('ajax/get_notifications.php|fetch('/backend/ajax/get_notifications.php|g" \
        "$SRC_DIR/$f"
    sed -i "s|fetch('ajax/mark_notification_read.php|fetch('/backend/ajax/mark_notification_read.php|g" \
        "$SRC_DIR/$f"
    sed -i "s|fetch('ajax/get_unread_count.php|fetch('/backend/ajax/get_unread_count.php|g" \
        "$SRC_DIR/$f"
done

# 7. Release banner (Phase 5 demo). patches/banner.txt holds one line
#    of release text. It is injected as a visible element with
#    id="release-banner" right after the opening <body> tag of BOTH
#    login pages in the staging tree (the login pages carry their own
#    <body> tag; the header <body> used by inner pages is untouched).
#    Idempotent AND updatable: if the element already exists, its text
#    is replaced with the current banner.txt text, so editing
#    banner.txt and re-running the pipeline shows the new text, and
#    running the script twice never duplicates the element. The text
#    is HTML-escaped, so &, <, > and quotes in banner.txt are safe.
#    If banner.txt is missing, the banner is skipped with a warning and
#    the build continues; if a login page has no <body> tag, the script
#    fails loudly instead of building a banner-less image.
BANNER_FILE="$(dirname "$0")/banner.txt"
if [ ! -f "$BANNER_FILE" ]; then
    BANNER_FILE="patches/banner.txt"
fi
if [ -f "$BANNER_FILE" ]; then
    echo "Injecting release banner from $BANNER_FILE ..."
    python3 - "$SRC_DIR" "$BANNER_FILE" <<'PYEOF'
import html
import re
import sys

src, banner_file = sys.argv[1], sys.argv[2]
with open(banner_file, encoding="utf-8") as f:
    text = f.read().strip()
if not text:
    print("Banner file is empty; skipping banner injection.")
    sys.exit(0)
banner = '<div id="release-banner">' + html.escape(text) + "</div>"
body_re = re.compile(r"<body[^>]*>", re.IGNORECASE)
banner_re = re.compile(r'<div id="release-banner">.*?</div>', re.DOTALL)
for rel in ("app1_admin_president/login.php", "app2_student_member/login.php"):
    path = src + "/" + rel
    with open(path, encoding="utf-8") as f:
        content = f.read()
    if 'id="release-banner"' in content:
        new, n = banner_re.subn(banner, content, count=1)
        action = "updated"
    else:
        m = body_re.search(content)
        if not m:
            sys.exit("ERROR: no <body> tag in " + path + "; cannot inject release banner.")
        new = content[:m.end()] + "\n    " + banner + content[m.end():]
        n, action = 1, "inserted"
    if n != 1:
        sys.exit("ERROR: expected exactly 1 banner element in " + path + ", found " + str(n) + ".")
    with open(path, "w", encoding="utf-8") as f:
        f.write(new)
    print("Release banner " + action + " in " + rel + ": " + text)
PYEOF
else
    echo "WARNING: banner.txt not found; skipping release banner injection."
fi

# 8. Verification: fail loudly instead of building a broken image.
echo "Verifying patched tree in $SRC_DIR ..."
# backend/config.php (DB_NAME fallback) and both config_app.php files
# (preg_replace patterns that strip the prefix at runtime) legitimately
# contain the string; everything else must not.
remaining="$(grep -rn "campus_event_management" "$SRC_DIR" --include="*.php" --exclude-dir=.git \
    | grep -v "backend/config.php" | grep -v "config_app.php" || true)"
if [ -n "$remaining" ]; then
    echo "ERROR: hardcoded campus_event_management prefix remains:" >&2
    echo "$remaining" >&2
    exit 1
fi
if grep -rn '\$conn->insert_id()' "$SRC_DIR/backend" --include="*.php" >/dev/null; then
    echo "ERROR: insert_id() call remains in backend/" >&2
    exit 1
fi
if grep -rn "fetch('ajax/" "$SRC_DIR" --include="*.js" >/dev/null; then
    echo "ERROR: relative ajax fetch remains in main.js" >&2
    exit 1
fi
if [ -f "$BANNER_FILE" ] && [ -s "$BANNER_FILE" ]; then
    for f in app1_admin_president/login.php app2_student_member/login.php; do
        if ! grep -q 'id="release-banner"' "$SRC_DIR/$f"; then
            echo "ERROR: release banner missing in $f" >&2
            exit 1
        fi
    done
fi
if grep -rn "getenv('DB_HOST')" "$SRC_DIR/backend/config.php" >/dev/null \
    && grep -rn "APP_BASE" "$SRC_DIR/app1_admin_president/config_app.php" >/dev/null; then
    echo "Patch OK: overlay applied, prefix stripped, bug fixes applied."
else
    echo "ERROR: overlay config files missing expected content." >&2
    exit 1
fi

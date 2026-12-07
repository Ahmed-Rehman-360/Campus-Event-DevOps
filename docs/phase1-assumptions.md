# Phase 1 — Assumptions and verification notes

Read the source repo first: `Ahmed-Rehman-360/Campus-Event-Management`, branch
`main`, commit `3010daf` (2 commits, 2026-12-07). No file in the source repo
was modified. Every change is in `overlay/` + `patches/apply_patches.sh`.

## 1. Schema derivation

- There is no `database.sql` in the source repo. `db/init.sql` was derived
  from every SQL string in `backend/*.php`, `backend/ajax/*.php`, and all
  `app1_admin_president/` / `app2_student_member/` pages (18 tables).
  Every column in an `INSERT`/`UPDATE` in the PHP code exists in
  `db/init.sql` (checked mechanically); every `SELECT *` field accessed in
  HTML (`$event[...]`, `$profile[...]`, `$member[...]`, …) exists too.
- Types follow the `bind_param` letters in the code (`i` = INT, `s` =
  VARCHAR/TEXT/DATE/TIME/DATETIME) and the values the code stores.
  `activity_logs.entity_id` is VARCHAR(50), not INT, because `logActivity()`
  binds it as `"s"`. `notifications.related_entity_id` is INT because
  `createNotification()` binds it as `"i"`.
- `DEFAULT 'pending'` on `presidents`/`society_members.approval_status` and
  `DEFAULT 'waiting_approval'` on `events.approval_status` are required:
  the signup/create INSERTs omit those columns, and MySQL 5.7 strict mode
  would reject the row without a default.
- ENUM values are exactly the literals the code compares/sets. `needs_review`
  is in `event_duties.status` only because a conflict query checks
  `status IN ('accepted','pending','needs_review')`; no code ever assigns it.
- Foreign keys are inline in the `CREATE TABLE`s (referenced tables are
  created first), with `ON DELETE CASCADE` where the code deletes a parent
  without deleting children first (`deleteEvent()`, `removeMember()`).
  No FK on `notifications`/`activity_logs` (polymorphic `user_id`) and no FK
  on `game_winners.team_id`/`student_id`: `announceWinners()` binds the
  unused one as `"i"` with NULL, which can arrive as 0 and would break an FK.
- `created_at` TIMESTAMP columns exist where the code orders/displays by
  them (events, presidents, members, designations, notifications,
  activity_logs). `game_winners.announced_at` and
  `event_organizers.assigned_at` exist because pages display them. No
  `updated_at` column exists anywhere in the code, so none was created.
- `profile_image` and `phone_number` exist on `admins` too: `updateProfile()`
  / `getUserProfile()` work for all four user types, and the admin profile
  page displays both. `students` has no `approval_status`: no code checks
  or sets one for students.

## 2. The missing trigger (assumption, now created)

- `registration_functions.php` says "(trigger will update current_size)" for
  `team_memberships`, but no trigger exists in the repo. Without one,
  `game_teams.current_size` stays 0 and the PHP capacity check never blocks.
  `db/init.sql` creates 6 triggers: BEFORE INSERT capacity checks (error
  text mentions `current_size`, because `joinGameTeam()` looks for that
  substring) and AFTER INSERT/DELETE recomputes on both membership tables.
  `current_size` counts student + member memberships together, because both
  join functions check the same column.

## 3. Password hashing and seed data

- `auth_functions.php`: `hashPassword()` = `password_hash($password,
  PASSWORD_BCRYPT, ['cost' => 10])`, verified with `password_verify()`.
  The seed hash in `db/init.sql` is bcrypt cost 10 for `Test@1234`,
  `$2b$10$tDnfr2krNUWO82GNCFYj9ueJZktr1tZ62Nj9LZZV0gWi9V9qmVJZG`.
  PHP `password_verify()` accepts `$2b$` and `$2y$` interchangeably; the
  PHP-side verification (`php -r "password_verify(...)"`) is still an open
  check for Phase 2/3 on the target, because no PHP is installed on the
  machine that built Phase 1. If it ever fails there, regenerate the hash
  with PHP itself and replace the one `@pw_hash` line.
- Seed accounts (all password `Test@1234`):
  admin `admin@campus.edu` (id 1 — code notifies admin id 1),
  president `president@campus.edu` / Computing Society (approved, id 1),
  member `member@campus.edu` (approved, designation 1, id 1),
  student `student@campus.edu` (id 1). Emails/registration numbers are
  unique across presidents/students/members (signup code checks the UNION);
  phones match `^\+92-\d{3}-\d{7}$`, reg numbers match `^FA\d{2}-[A-Z]{3}-\d{3}$`.
- Seed events use `CURDATE() ± N days`, so the two upcoming events stay
  upcoming whenever the demo runs, and the third (past Game, −3 days) shows
  on the Winners page (`event_date <= CURDATE()`). Seed teams, one winner,
  one student registration, one member registration, and one team
  membership (trigger sets that team's `current_size` to 1).
- No upload files are seeded. Stored paths are the exact `/uploads/...`
  strings the code writes, so poster/card images show as broken images
  until a real file is uploaded through the UI. Login and listings work
  without them. Note the original code reuses folder
  `/uploads/verification/<id>/` for presidents, students, and members with
  the same id — preserved as-is; different filenames, same folder.

## 4. Overlay and patches (every hardcoded path)

- `overlay/backend/config.php` is the source `config.php` with only the four
  DB defines changed to `getenv(...) ?: <XAMPP fallback>`; every function,
  constant, `$SLOT_TIMINGS`, session/timezone/error settings, and security
  header is unchanged.
- Files that hardcode `/campus_event_management/...` (18 files, found by
  grep): the 7 overlay files below + 11 files fixed by `patches/apply_patches.sh`
  (listed in the script). `backend/config.php` is NOT stripped: its
  `campus_event_management` string is the DB_NAME fallback.
  Overlay files: `backend/config.php`, `app1/config_app.php`,
  `app2/config_app.php`, `app1/includes/header.php`,
  `app1/includes/sidebar.php`, `app2/includes/header.php`,
  `app2/includes/sidebar.php`, plus `backend/ajax/get_notifications.php`
  (bug fix, §5). Patch-script files: `app1/admin/event_details.php`,
  `app1/admin/events.php`, `app1/dashboard.php`,
  `app1/president/{assign_duty,assign_organizer,create_event,delete_event,edit_event,event_details,events}.php`,
  `app1/shared/change_password.php`.
- `getAppPath()`/`getAppUrl()` in the overlay `config_app.php` files strip a
  passed-in full prefix (so the doubled-prefix call sites work) and return
  `/uploads/...` and `/backend/...` unchanged (nginx serves them at root).
  The dead commented-out block at the top of app1 `config_app.php` was dropped.
- No other file hardcodes `localhost`, a filesystem path, or a host.
  `backend/config.php` uses `__DIR__ . '/uploads/'` (correct in-container)
  and the backend `*_functions.php` files use `require_once 'config.php'`
  (made `__DIR__`-based by the patch script, §5). CDN links (Bootstrap,
  Font Awesome, jQuery) are external and unchanged.

## 5. Bugs found in the source (fixed only in overlay/patch, never upstream)

1. `backend/ajax/get_notifications.php` contains three concatenated handlers
   with no `exit()` between them — one request outputs three JSON documents.
   Overlay keeps only the first handler. The other two already exist as
   separate files.
2. `backend/duty_winner_functions.php`: `$conn->insert_id()` (fatal: not a
   mysqli method) in `assignOrganizer()`. Patch script changes it to the
   `$conn->insert_id` property.
3. Fragile relative requires under php-fpm (`require_once 'config.php'`,
   `require_once 'config_app.php'` from sub-directories, `include
   '../includes/...'`): patch script rewrites them to `__DIR__`/`dirname()`
   forms. Root-level files that sit next to `config_app.php` are untouched.
4. `app2/student/event_details.php`, `app2/member/event_details.php`,
   `app2/member/update_timetable.php`, `app2/member/organizer_status.php`:
   `include __DIR__ . '/includes/header.php'` points at a folder that does
   not exist (warning + page without header/footer). Patch script points
   them at the app-level `includes/` folder. The `app2/shared/*` files that
   conditionally include app1 headers are dead branches (their
   `SCRIPT_FILENAME` always contains `app2_student_member`) and were left alone.
5. `includes/footer.php`: `<script src="assets/js/main.js">` 404s from
   sub-directory pages. Patch script uses `$app_base`. `assets/js/main.js`:
   `fetch('ajax/...')` has no matching directory under either portal;
   patch script uses `/backend/ajax/...`.
6. NOT fixed (preserved behaviour, verify in testing): `redirectTo('login.php')`
   / `redirectTo('index.php')` are relative, so a logged-out deep link can
   land on a wrong relative URL; `logActivity()`/`createNotification()`
   failures are silently ignored by the code; `updateEvent()` hardcodes
   `'approved'` as the previous status in history. None of these block the
   Phase 1 flows (login → dashboard → events → register/join).

## 6. Docker / nginx

- PHP 8.1 was chosen because the brief fixes it and the code uses only
  mysqli + core extensions (`get_result()`/`fetch_all()` need mysqlnd,
  which `php:8.1-fpm` + `docker-php-ext-install mysqli` provides). No GD,
  curl, or mbstring calls exist in the repo. `clear_env = no` is in a
  `zz-clear-env.conf` drop-in (stock `www.conf` clears env).
- Build context is the patched source tree; `docker/nginx.conf` is copied
  into the context root as `nginx.conf` by the build step (it lives in the
  DevOps repo, not the source tree). Dockerfiles use explicit `COPY`
  paths, never `COPY .`, so `.git` and stray files never enter an image and
  the frontend image contains no PHP files.
- nginx: `SCRIPT_FILENAME` is `/var/www/html$fastcgi_script_name` (the path
  inside php-fpm), never this container's root. `/backend/` is 403 except
  `/backend/ajax/`; PHP under `/uploads/` is 403; `config_app.php` /
  `.htaccess` / hidden files are 403; `try_files $uri` has no `$uri/`.
  `/` redirects to `/app1_admin_president/`. Upload limit 6 MB (code: 5 MB).
- Sessions are PHP files inside the single backend Pod (1 replica in the
  Deployment). Scaling backend without shared sessions would lose logins.

## 7. Kubernetes

- Namespace `campus` everywhere. Service names are `db` and `backend`
  (brief requirement); `DB_HOST=db` in the backend Deployment.
- `k8s/db-configmap.yaml` is GENERATED from `db/init.sql` (single source of
  truth); regenerate with the command in its header if `init.sql` changes.
  MySQL runs init scripts only on an empty data directory — to re-seed,
  delete the Pod AND empty `/data/campus-mysql` on the Minikube node first.
- hostPaths `/data/campus-mysql` and `/data/campus-uploads`
  (`DirectoryOrCreate`) are as specified; they survive a Minikube
  stop/start but not `minikube delete`. The backend initContainer uses the
  backend image itself (no extra image pull) and `chmod 777` on the uploads
  tree. The frontend mounts uploads read-only.
- DB readiness is a TCP probe with a long allowance (first MySQL 5.7 start:
  30–60 s). MySQL `--default-time-zone=+05:00` aligns `CURDATE()` with the
  PHP `Asia/Karachi` timezone. MySQL 5.7 (not 8) is used because the brief
  and the previous labs use it; `CHECK` constraints would be ignored in 5.7,
  so capacity is enforced by triggers instead.
- Image placeholders `BACKEND_IMAGE_PLACEHOLDER` / `FRONTEND_IMAGE_PLACEHOLDER`
  are replaced by Jenkins in Phase 3 with `v<BUILD_NUMBER>` tags;
  `imagePullPolicy: IfNotPresent` + `minikube image load` (no registry).
- The Secret holds the brief's lab values (`root` / `root_password`). It is
  the only place a password appears in this repo (plus the bcrypt hash in
  `init.sql`, which is not reversible). Do not reuse these values outside
  the lab.

## 8. Not verified in Phase 1 (no PHP/MySQL/Docker/kubectl on the build machine)

- `php -l` on every patched PHP file, `nginx -t`, `docker build`, a live
  MySQL 5.7 load of `init.sql`, and the four seeded logins. All are in the
  Phase 1 run order / verification commands in the chat reply and must be
  run on the target (Phase 2 installs Docker/Minikube there) or any Docker
  host before Phase 3 is trusted. Static checks done here: patch script
  runs twice cleanly on a fresh clone, all YAML parses, the ConfigMap
  round-trips byte-for-byte to `db/init.sql`, every INSERT/UPDATE column
  in the PHP code exists in the schema, and the bcrypt hash verifies
  (Python `crypt`, same Blowfish algorithm) for `Test@1234`.

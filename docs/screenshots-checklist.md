# Screenshots Checklist (Merged, Phases 1-6)

One numbered evidence list for the whole project, in phase order.
Each item names the file or screen to capture. Phase 1-3 items are
the evidence each of those phases specified (verification output or
service screen); Phases 4-6 are the checklists delivered with those
phases. Capture screenshots as the work is done — several items
(first-build failure, first Minikube start, the v1/v2 banner pair)
cannot be recreated afterwards without redoing the step. Mask or
crop any password that appears on screen; never screenshot
`ansible/group_vars/all.yml` with real passwords in it.

`<TARGET_PUBLIC_IP>` is the target's current public IP at the time
of the screenshot (it changes on restart; see
[runbook.md](runbook.md)). Record the IP and date with each
screenshot taken after a restart.

## Phase 1 — Schema, overlay, Dockerfiles, Kubernetes manifests

Files: `db/init.sql`, `overlay/`, `patches/apply_patches.sh`,
`docker/`, `k8s/`, `docs/phase1-assumptions.md`.

1. Terminal: `bash patches/apply_patches.sh source overlay` run
   twice, both runs printing `Patch OK`.
2. Terminal: `grep -rn "campus_event_management" source` (excluding
   `backend/config.php` and `config_app.php`) printing no output.
3. Terminal: `docker build` completing for both `campus-backend`
   and `campus-frontend` images.
4. Terminal: MySQL container log showing `ready for connections`,
   and `SHOW TABLES` returning 18 tables.
5. Terminal: seed query output showing the president with
   `approval_status = approved`, 3 events, and game team 1 with
   `current_size = 1`.
6. Terminal: `password_verify("Test@1234", ...)` printing
   `bool(true)` for the seed hash.
7. Terminal: `curl` on the admin login page returning HTTP `200`
   and on `backend/config.php` returning HTTP `403`.
8. Terminal: `nginx -t` printing `syntax is ok` / `test is
   successful`.
9. Terminal: `kubectl apply --dry-run=client -f k8s/` listing
   all 9 manifests as `created (dry run)`.
10. `docs/phase1-assumptions.md` open in an editor, showing the
    assumptions section (for the report appendix).

## Phase 2 — Terraform infrastructure

Files: `terraform/main.tf`, `terraform/variables.tf`,
`terraform/outputs.tf`, `terraform/versions.tf`, `.gitignore`
(updated for `ansible/inventory.ini`).

11. Terminal (control machine): `terraform init` completing
    successfully.
12. Terminal (control machine): `terraform plan` showing 6
    resources to add (8 with an Elastic IP) and no errors.
13. Terminal (control machine): `terraform apply` completing, and
    `terraform output` showing `instance_id`, `public_ip`,
    `ssh_command`, and all service URLs.
14. Terminal (control machine): `ansible/inventory.ini` contents
    showing the target host, `ansible_host` with the new public
    IP, `ansible_user=ubuntu`, and the key path.
15. Terminal (control machine): `ls -l
    terraform/campus-devops-key.pem` showing mode `0400`
    (`-r--------`).
16. Terminal: successful SSH login to the target as `ubuntu`
    (banner + prompt), from the control machine.
17. AWS console: EC2 instance `campus-devops-server` running in
    `eu-north-1`, type `m7i-flex.large`, 30 GiB gp3, with the
    `campus-devops-sg` security group.
18. AWS console: security group `campus-devops-sg` inbound rules
    showing ports 22, 8080, 8082, 3000, 9000, 9090 from
    `0.0.0.0/0`.
19. Optional: `scp` of the `.pem` file to the Windows laptop
    completing, for laptop SSH access.

## Phase 3 — Ansible provisioning

Files: `ansible/ansible.cfg`, `ansible/site.yml`,
`ansible/group_vars/all.yml.example`, `ansible/roles/` (common,
docker, minikube, jenkins, sonarqube, trivy, monitoring,
selenium).

20. Terminal (control machine): `ansible-playbook -i
    inventory.ini site.yml` recap showing `failed=0` and
    `unreachable=0` for the target host.
21. Terminal (control machine): playbook `post_tasks` output
    printing all service URLs with the target IP.
22. Browser: Jenkins login page at
    `http://<TARGET_PUBLIC_IP>:8080/login`, and the Jenkins
    dashboard after logging in as the admin user.
23. Browser: Jenkins job page for `Campus-DevOps-Pipeline`
    showing Pipeline-from-SCM configuration (Git URL, branch
    `main`, script path `Jenkinsfile`).
24. Browser or console: Jenkins Build #1 failing with
    `Jenkinsfile not found` (expected before Phase 4), proving
    the job, SCM checkout, and trigger wiring work.
25. Browser: SonarQube at `http://<TARGET_PUBLIC_IP>:9000/`
    showing the login page / system status `UP`.
26. Browser: Grafana at `http://<TARGET_PUBLIC_IP>:3000/`
    showing the login page, then the dashboard list containing
    **Node Exporter Full** (ID 1860) and **Campus Pods Stats**.
27. Browser: Grafana **Campus Pods Stats** dashboard showing the
    pod table, running-pods count, and CPU/memory panels (panels
    show data only after app pods exist, Phase 4).
28. Browser: Prometheus at `http://<TARGET_PUBLIC_IP>:9090/`
    showing targets `localhost:9090` and `localhost:9100` as UP.
29. Terminal (target, SSH): `minikube status` showing `host:
    Running`, and `kubectl get pods -n campus` (empty before
    Phase 4 is expected).
30. Terminal (target, SSH): `systemctl is-active docker jenkins
    grafana-server prometheus minikube socat-app` showing all
    `active`, and `curl` on port 8082 reaching the socat
    forwarder (connection accepted, even before pods exist).
31. Terminal (target, SSH): `trivy --version`, `google-chrome
    --version`, and Selenium importing as the `jenkins` user,
    each succeeding.

## Phase 4 — Jenkins pipeline, SonarQube, Trivy

Files: `Jenkinsfile`, `tests/selenium/test_smoke.py`.

32. GitHub: `Campus-Event-DevOps` repository root on `main`
    showing `Jenkinsfile`, and `tests/selenium/` showing
    `test_smoke.py`.
33. Jenkins: job page for `Campus-DevOps-Pipeline` showing the
    Pipeline-from-SCM configuration (Git URL, branch, `Jenkinsfile`
    script path).
34. Jenkins: Build Now click and the build's Stage View showing
    all 10 stages, with Stage 4 marked `SUCCESS` or `UNSTABLE`
    and the other stages green.
35. Jenkins console: Stage 2 output showing `Patch OK`, and
    Stage 3 output showing PHP lint lines with no syntax errors.
36. Jenkins console: Stage 4 SonarQube scanner result, and the
    SonarQube project dashboard for `campus-event-management` in
    the browser.
37. Jenkins console: Stage 5 and Stage 7 output showing both
    `v<N>` image tags built and loaded, plus `minikube image ls`
    listing them.
38. Jenkins console or archived artifact: Stage 6 Trivy report
    (`Build Artifacts > trivy-backend-image.txt`) showing the
    `HIGH,CRITICAL` table.
39. Jenkins console: Stage 8 output showing all nine `kubectl
    apply` results and the three `successfully rolled out` lines.
40. Jenkins console: Stage 9 output showing HTTP `200` for both
    login pages, and Stage 10 output showing the Selenium smoke
    test passing.
41. Jenkins console: `post` output showing `kubectl get pods`
    with all three pods `Running` and the printed app URLs.
42. Browser: both login pages open at
    `http://<TARGET_PUBLIC_IP>:8082/app1_admin_president/login.php`
    and `.../app2_student_member/login.php`, and the admin
    dashboard after logging in with the seed admin account
    (`admin@campus.edu` / `Test@1234`).
43. Optional, only if the webhook was set up: GitHub repository
    `Settings > Webhooks` showing the webhook with a green
    delivery tick, and Jenkins build history showing a build
    triggered by the push rather than by Build Now.

## Phase 5 — "Small patch" demonstration

Files: `patches/banner.txt`, `patches/apply_patches.sh` (Step 7),
`tests/selenium/test_campus.py`, `Jenkinsfile` (Stage 10 updated).

44. GitHub: `patches/banner.txt` open in the browser showing the
    one line `Campus Events - Release v1`, and the commit history
    showing the Phase 5 commit with its four files.
45. GitHub: edit view for the demo change, showing `banner.txt`
    changed to `Campus Events - Release v2`, and the resulting
    commit in the history.
46. Jenkins console: Stage 2 output showing both `Release banner
    inserted` lines with the v1 text (first build) and both
    `Release banner updated` lines with the v2 text (demo build).
47. Jenkins console: Stage 10 output showing `Expected banner
    text`, all five `PASS` lines (T1-T5), and `SUMMARY: 5/5 tests
    passed`, for the v1 build.
48. Jenkins console: Stage 10 output for the v2 demo build,
    showing the same five `PASS` lines with the v2 expected text.
49. Browser: admin login page with the Release v1 banner visible
    at the top, and the same page again with the Release v2
    banner after the demo build (a before/after pair).
50. Browser: student login page with the banner visible, for both
    v1 and v2 if the pair is being shown.
51. Browser: student dashboard after login showing `Welcome back,
    Sara Ali!`, and admin dashboard after login showing `Welcome
    back, System Admin!`.
52. Browser: student `Browse Events` page showing `AI in
    Education Seminar` listed among the upcoming events.
53. Jenkins console: `kubectl get pods` output from the build's
    `post` block, with all three pods `Running`, on the same
    build that produced the screenshots above.

## Phase 6 — Documentation and portfolio

Files: `README.md`, `docs/runbook.md`,
`docs/screenshots-checklist.md` (this file),
`docs/troubleshooting.md`, `docs/pre-push-checklist.md`,
`.gitignore` (reviewed/updated).

54. GitHub: repository home page rendering `README.md`, showing
    the title, the Mermaid architecture diagram, the tech stack
    table, and the repository layout.
55. GitHub: `README.md` sections for "How to run (from zero)",
    "URLs and ports", and "Team credits" rendering with working
    links (portfolio repo, both GitHub profiles, and the four
    docs pages).
56. GitHub: each docs page rendering correctly
    (`docs/runbook.md`, `docs/screenshots-checklist.md`,
    `docs/troubleshooting.md`, `docs/pre-push-checklist.md`),
    with no broken relative links.
57. Terminal (laptop or control machine): pre-push security check
    output showing `git status` clean of `.pem`, `.tfstate`,
    `inventory.ini`, and `all.yml`, and the secret-scan `grep`
    commands from `docs/pre-push-checklist.md` returning only the
    documented lab values and `REPLACE_ME` placeholders.
58. GitHub: repository file list showing the final layout from
    the README (no `source/`, `app-src/`, `k8s-rendered/`,
    `reports/`, `.pem`, or `.tfstate` files committed).

# Campus Event DevOps

Fully automated CI/CD for a 3-tier PHP/MySQL campus event management
web app, running on Minikube on a single AWS EC2 instance. Every push
to this repository builds, scans, deploys, and verifies the app with
no manual deployment step.

Phase 8 (after the viva) replaces Minikube with a kubeadm cluster
(1 control-plane node + 2 workers), moves Grafana, Prometheus,
SonarQube and Trivy to a separate monitoring instance, and enforces
the SonarQube quality gate and Trivy scan as build blockers. See
the Phase 8 section below. Phases 1-7 describe the original
Minikube build, kept as executed evidence.

The application itself lives in a separate, read-only portfolio
repository — this repository never modifies it. The pipeline clones
it, applies an overlay and a patch script to a staging copy, builds
Docker images from the patched tree, and deploys them to Kubernetes.

- Application (read-only source): [Campus-Event-Management](https://github.com/Ahmed-Rehman-360/Campus-Event-Management)
- This repository: [Campus-Event-DevOps](https://github.com/Ahmed-Rehman-360/Campus-Event-DevOps)

## What the app does

A PHP/MySQL platform where university societies create and manage
events, and students register for events, join game teams, and view
winners. It has two portals:

- **Admin / Society President portal** — approves events, presidents,
  and members; manages duties, organisers, and winners.
- **Student / Society Member portal** — browses and registers for
  events, joins teams, and views duties and winners.

Seed data (Phase 1, lab only) provides one admin, one approved
president, one approved member, one student, and three sample events.
All seeded accounts use the password `Test@1234`.

## Architecture

```mermaid
flowchart TB
    subgraph Laptop["Windows Laptop"]
        Dev["Git working copy<br/>Campus-Event-DevOps"]
    end
    subgraph GitHub["GitHub"]
        DevOpsRepo["Campus-Event-DevOps repo"]
        PortfolioRepo["Campus-Event-Management repo<br/>read-only portfolio source"]
    end
    subgraph Control["Control Machine - Terraform EC2"]
        TF["Terraform"]
        ANS["Ansible"]
    end
    subgraph AWS["AWS eu-north-1"]
        subgraph Target["EC2 campus-devops-server<br/>m7i-flex.large, Ubuntu 24.04"]
            JEN["Jenkins"]
            SON["SonarQube"]
            TRI["Trivy"]
            DOC["Docker"]
            SEL["Selenium + Chrome"]
            PROM["Prometheus - host"]
            GRA["Grafana"]
            SOC["socat forwarder<br/>:8082 to NodePort 30080"]
            subgraph MINI["Minikube - Docker driver"]
                FE["Frontend pod<br/>nginx"]
                BE["Backend pod<br/>PHP-FPM"]
                DB["DB pod<br/>MySQL 5.7"]
                PROMK["Prometheus - in-cluster"]
            end
        end
    end
    Dev -->|"git push"| DevOpsRepo
    DevOpsRepo -->|"SCM checkout"| JEN
    JEN -->|"git clone, read-only"| PortfolioRepo
    TF -->|"provisions"| Target
    ANS -->|"configures"| Target
    JEN -->|"docker build + minikube image load"| DOC
    DOC --> MINI
    JEN -->|"scan"| SON
    JEN -->|"scan"| TRI
    JEN -->|"kubectl apply"| MINI
    SEL -->|"HTTP tests via :8082"| SOC
    SOC --> FE
    FE -->|"fastcgi"| BE
    BE -->|"SQL"| DB
    PROM -->|"scrapes host"| Target
    GRA -->|"datasource"| PROM
    GRA -->|"datasource"| PROMK
```

How a change flows: push to this repo → Jenkins checks out the repo
and clones the portfolio repo read-only into `app-src/` → overlay and
patches are applied → PHP lint → SonarQube scan (report only) →
Docker images built with tags `v<BUILD_NUMBER>` → Trivy scan (report
only) → images loaded into Minikube with `minikube image load` (no
registry, no Docker Hub) → Kubernetes manifests applied → smoke test
→ Selenium tests → Trivy reports archived and URLs printed.

Everything runs on the one target instance as user `ubuntu`, with
Minikube using the Docker driver (never run as root). Jenkins runs
`kubectl` and `minikube` via `sudo -H -u ubuntu`. Systemd units start
Minikube and the socat forwarder on boot, so a stop/start needs no
manual work. See [docs/runbook.md](docs/runbook.md) for start, stop,
restart, rebuild, and destroy procedures.

## Tech stack

| Area | Technology |
| --- | --- |
| Cloud / infrastructure | AWS EC2 (`eu-north-1`), Terraform, Ansible |
| Operating system | Ubuntu 24.04 (latest AMI, Canonical owner `099720109477`) |
| CI/CD | Jenkins LTS (Java 21), declarative `Jenkinsfile`, GitHub SCM |
| Containers | Docker Engine, plain `docker build` (no Compose), `minikube image load` |
| Orchestration | Kubernetes via Minikube (Docker driver), Helm (in-cluster Prometheus) |
| Code quality / security | SonarQube Community (LTS, Docker), Trivy (image + filesystem, `HIGH,CRITICAL`) |
| Monitoring | Prometheus (host + in-cluster), Node Exporter, Grafana |
| Testing | Selenium (Python, headless Chrome), `curl` smoke tests |
| Application | PHP 8.1 (FPM), nginx (Alpine), MySQL 5.7 |
| Languages / scripting | PHP, Python 3, Bash, HCL (Terraform), YAML (Ansible/Kubernetes) |
| Version control | Git, GitHub |

Fixed infrastructure: region `eu-north-1`; target instance
`campus-devops-server`, type `m7i-flex.large` (8 GiB RAM, optional
`m7i-flex.xlarge` via the `instance_type` variable), 30 GiB gp3 root
volume, plus 4 GiB swap added by Ansible. Security group
`campus-devops-sg` allows inbound 22, 8080, 8082, 3000, 9000, and 9090
from `0.0.0.0/0`. Terraform generates the SSH key pair
(`campus-devops-key.pem`, mode `0400`, gitignored) and writes
`ansible/inventory.ini` automatically. Passwords live only in the
gitignored `ansible/group_vars/all.yml` (created from
`all.yml.example` on the control machine); see
[docs/pre-push-checklist.md](docs/pre-push-checklist.md) before every
push.

## Repository layout

```text
Campus-Event-DevOps/
├── Jenkinsfile                 # Declarative pipeline, 10 stages (Phase 4, updated Phase 5)
├── README.md                   # This file
├── .gitignore                  # Keys, state, secrets, and pipeline runtime artefacts
├── terraform/                  # Provisions campus-devops-server (Phase 2)
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── versions.tf
├── ansible/                    # Configures the target server (Phase 3)
│   ├── ansible.cfg
│   ├── site.yml
│   ├── group_vars/all.yml.example   # Copy to all.yml on the control machine only
│   └── roles/                  # common, docker, minikube, jenkins, sonarqube,
│                               # trivy, monitoring, selenium
├── docker/                     # Backend/frontend images + nginx config (Phase 1)
│   ├── backend.Dockerfile
│   ├── frontend.Dockerfile
│   └── nginx.conf
├── k8s/                        # Kubernetes manifests, namespace "campus" (Phase 1)
│   ├── namespace.yaml
│   ├── db-configmap.yaml       # Generated from db/init.sql; do not edit by hand
│   ├── db-secret.yaml
│   ├── db-deployment.yaml
│   ├── db-service.yaml
│   ├── backend-deployment.yaml
│   ├── backend-service.yaml
│   ├── frontend-deployment.yaml
│   └── frontend-service.yaml
├── db/
│   └── init.sql                # Schema derived from PHP queries + seed data (Phase 1)
├── overlay/                    # Files copied over the cloned source (Phase 1)
│   ├── backend/config.php      # DB settings from environment variables
│   ├── backend/ajax/get_notifications.php
│   └── app1_admin_president/ + app2_student_member/ (config, header, sidebar)
├── patches/
│   ├── apply_patches.sh        # Idempotent patch script (Phases 1 and 5)
│   └── banner.txt              # One line of release text for the Phase 5 demo
├── tests/
│   └── selenium/
│       ├── test_smoke.py       # Minimal login-page smoke test (Phase 4)
│       └── test_campus.py      # Banner, login, and events tests T1-T5 (Phase 5)
└── docs/
    ├── phase1-assumptions.md   # Schema, overlay, and patch decisions + open checks
    ├── runbook.md              # Start/stop, restart, rebuild, destroy, costs
    ├── screenshots-checklist.md # Merged evidence checklist, Phases 1-6
    ├── troubleshooting.md      # Symptom, cause, and fix, by area
    └── pre-push-checklist.md   # .gitignore review + security checks before pushing
```

Notes on the layout: there is no top-level `monitoring/` directory —
monitoring is provisioned by the Ansible `monitoring` role (host
Prometheus and Node Exporter, Grafana with provisioned datasources
and dashboards, and Helm-installed in-cluster Prometheus). The
portfolio repo is cloned by the pipeline and is never stored in this
repository; local `source/`, `app-src/`, `staging/`, `k8s-rendered/`,
and `reports/` directories are build artefacts and are gitignored.

## How to run (from zero)

Prerequisites: an AWS account with EC2 access in `eu-north-1`; the
existing control EC2 instance named `Terraform` (Ubuntu, user
`ubuntu`) with Terraform, AWS CLI (IAM user `terraform-user`), and
Ansible installed and configured; a GitHub account; Git on the laptop.
All Terraform and Ansible commands run on the control machine. The
target server is created by Terraform — do not create it by hand.

1. **Clone this repository** on the laptop and on the control
   machine, or copy it to the control machine. If the
   `Campus-Event-DevOps` repository does not exist on GitHub yet,
   create it empty (no README) first, then push this tree into it.

2. **Provision the target server** from the `terraform/` directory
   on the control machine. Review the plan (6 resources to add, 8
   with an Elastic IP) before applying. Terraform writes the SSH
   key to `terraform/campus-devops-key.pem` and the inventory to
   `ansible/inventory.ini`.

   ```bash
   cd terraform
   terraform init
   terraform plan -out=tfplan
   terraform apply tfplan
   terraform output
   ```

   Optional: set `use_elastic_ip = true` (variable default `false`)
   for a stable public IP across restarts. See
   [docs/runbook.md](docs/runbook.md) for what changes after a
   restart without an Elastic IP.

3. **Create the secrets file** on the control machine only, from
   the example, and set real passwords. Never commit this file and
   never create it on the laptop. Passwords must not contain a
   single quote (Jenkins Groovy and Grafana CLI quoting).

   ```bash
   cd ../ansible
   cp group_vars/all.yml.example group_vars/all.yml
   # Edit group_vars/all.yml: set jenkins_admin_password and
   # grafana_admin_password to real values (not REPLACE_ME).
   ```

4. **Configure the target server** with Ansible from the
   `ansible/` directory on the control machine. Expected duration
   is 25-45 minutes on the first run; re-runs are idempotent and
   faster. The play installs Docker, Minikube, Jenkins, SonarQube,
   Trivy, monitoring, and Selenium, creates the
   `Campus-DevOps-Pipeline` job, and prints all service URLs.

   ```bash
   ansible-playbook -i inventory.ini site.yml
   ```

5. **Run the pipeline.** Open Jenkins at
   `http://<TARGET_PUBLIC_IP>:8080`, log in with the Jenkins admin
   account from `all.yml`, open the `Campus-DevOps-Pipeline` job,
   and click **Build Now**. (The optional GitHub webhook, if
   configured, triggers builds on push instead; see
   [docs/troubleshooting.md](docs/troubleshooting.md) if pushes do
   not trigger builds.) The pipeline clones the portfolio repo,
   patches it, lints, scans, builds, deploys, and tests. The first
   build takes 10-25 minutes (image pulls, Trivy database download,
   MySQL first start); later builds take 5-10 minutes.

6. **Verify.** Open the app URLs from the `terraform output` (or
   the build's `post` output) and log in with a seeded account, for
   example `admin@campus.edu` / `Test@1234` on the Admin/President
   portal. See [URLs and ports](#urls-and-ports) below, and the
   full evidence list in
   [docs/screenshots-checklist.md](docs/screenshots-checklist.md).

To change the app's visible release text without touching code, edit
`patches/banner.txt` to one new line, commit, push, and rebuild —
Selenium tests T1 and T2 prove the new text went live (Phase 5).

## URLs and ports

`<TARGET_PUBLIC_IP>` is the target server's current public IP. It
changes on every stop/start unless an Elastic IP is used; always take
the current value from `terraform output` on the control machine or
from the latest build's `post` output. As of the last restart
recorded (9 December 2026) the target IP was `51.20.253.239` and the
control IP was `13.60.20.34` — verify before use, do not assume they
are still current.

| Service | URL | Port | Notes |
| --- | --- | --- | --- |
| App, Admin/President portal | `http://<TARGET_PUBLIC_IP>:8082/app1_admin_president/` | 8082 | Via socat to Minikube NodePort 30080 |
| App, Student/Member portal | `http://<TARGET_PUBLIC_IP>:8082/app2_student_member/` | 8082 | Via socat to Minikube NodePort 30080 |
| Jenkins | `http://<TARGET_PUBLIC_IP>:8080/` | 8080 | Pipeline job: `Campus-DevOps-Pipeline` |
| Grafana | `http://<TARGET_PUBLIC_IP>:3000/` | 3000 | Dashboards: Node Exporter Full (1860), Campus Pods Stats |
| SonarQube | `http://<TARGET_PUBLIC_IP>:9000/` | 9000 | Project: `campus-event-management` |
| Prometheus (host) | `http://<TARGET_PUBLIC_IP>:9090/` | 9090 | Jenkins server + Node Exporter metrics |
| Prometheus (in-cluster) | `http://<MINIKUBE_IP>:30900/` | 30900 | Pod metrics (kube-state-metrics, cAdvisor) |
| SSH (target) | `ubuntu@<TARGET_PUBLIC_IP>` | 22 | Key: `terraform/campus-devops-key.pem` |
| Kubernetes NodePort | `<MINIKUBE_IP>:30080` | 30080 | Frontend service; reached via the socat forwarder on 8082 |

Inside the cluster, services are named `db` (MySQL, port 3306) and
`backend` (PHP-FPM, port 9000), and the frontend service is named
`frontend`. The database credentials in `k8s/db-secret.yaml` and the
seed accounts in `db/init.sql` are lab values from the project brief
only — never reuse them for a real deployment.

## Pipeline stages

| Stage | What it does |
| --- | --- |
| 1. Checkout | Checks out this repo (SCM) and clones the portfolio repo read-only into `app-src/` |
| 2. Apply Overlay and Patches | Copies `overlay/` over `app-src/` and runs `patches/apply_patches.sh` (includes the Phase 5 release banner) |
| 3. PHP Lint | `php -l` on every PHP file in `php:8.1-cli` |
| 4. SonarQube Scan | `sonar-scanner-cli` with `--network host`, report only (never fails the build) |
| 5. Build Images | Backend and frontend images, tagged `v<BUILD_NUMBER>`, plain Docker |
| 6. Trivy Scan | Image + filesystem scans, `HIGH,CRITICAL`, exit code 0, reports archived |
| 7. Load Images into Minikube | `minikube image load` for both images |
| 8. Deploy to Kubernetes | Placeholder substitution, `kubectl apply` in namespace `campus`, 300 s rollouts |
| 9. Smoke Test | `curl` on both login pages through `localhost:8082`, up to 3 minutes of retries |
| 10. Selenium Tests | `tests/selenium/test_campus.py` (T1-T5), falling back to `test_smoke.py` |

## Operations and troubleshooting

- [docs/runbook.md](docs/runbook.md) — start/stop the instance,
  restart and IP behaviour, rebuild, `terraform destroy`, cost
  reminders.
- [docs/troubleshooting.md](docs/troubleshooting.md) — symptom,
  cause, and fix for Terraform, Ansible, Jenkins, SonarQube, Trivy,
  Docker/Kubernetes, the app and database, Selenium, monitoring,
  and webhooks.
- [docs/screenshots-checklist.md](docs/screenshots-checklist.md) —
  merged evidence checklist for Phases 1-6, in order, with file
  names.
- [docs/pre-push-checklist.md](docs/pre-push-checklist.md) —
  `.gitignore` review and the security checklist to run before
  every push (no `.pem`, no `.tfstate`, no passwords).
- [docs/phase1-assumptions.md](docs/phase1-assumptions.md) — how
  the schema was derived from the PHP queries, every overlay/patch
  decision, and the checks that were (and were not) run in Phase 1.

## Phase 8: Viva amendments (kubeadm cluster, enforced gate, separate monitoring)

After the viva, the instructor asked for four changes, delivered in
two packs that keep Phases 1-7 intact as executed evidence:

- **Phase 8A (Terraform + Ansible):** a real kubeadm cluster
  (`campus-k8s-master` + `campus-k8s-worker-1/2`, worker count as
  the `worker_count` variable, Kubernetes 1.30, Flannel, a private
  image registry on the control plane) and a separate
  `campus-monitoring-server` holding Grafana, Prometheus, SonarQube
  and the Trivy server. Provisioned with `ansible-playbook -i
  inventory.ini site-cluster.yml`. The old Minikube system on
  `campus-devops-server` is left running as the fallback until the
  first green Phase 8B build.
- **Phase 8B (Jenkinsfile + Ansible):** the pipeline pushes images
  to the private registry and deploys with a kubeconfig Ansible
  copies to the Jenkins host (`/var/lib/jenkins/.kube/config`, plus
  `/var/lib/jenkins/cluster.env` for the addresses). The SonarQube
  scan waits for the quality gate, a dedicated Quality Gate stage
  re-checks it through the API, and Trivy scans run against the
  Trivy server with exit code 1 on HIGH/CRITICAL. A failing gate or
  scan stops the build before any deploy stage. Trivy results are
  archived as table reports, JSON, and a severity-count summary
  (`reports/trivy-summary.md`).
- **New addresses:** the app is reached at
  `http://<WORKER_1_PUBLIC_IP>:30080/` (NodePort, no socat
  forwarder); Grafana, SonarQube and Prometheus live on the
  monitoring instance (`:3000`, `:9000`, `:9090`). Pipeline tests
  use the worker's private address from `cluster.env`; browsers use
  the public address.
- **Stateful pin (honest limitation):** MySQL data and the shared
  uploads directory are node-local `hostPath` volumes, so the db,
  backend and frontend Pods are pinned with `nodeSelector:
  campus-stateful=true` to the first worker, labelled by Ansible.
  Worker 2 hosts system Pods (Flannel, kube-proxy,
  kube-state-metrics) and is the failover node for stateless work.
  Removing the pin needs shared storage (NFS/CSI) first.

## Team credits

- **Ahmed Rehman** — DevOps pipeline, classifier-side FYP work, and
  this repository: <https://github.com/Ahmed-Rehman-360>
- **Junaid Mehmood** — co-author of the Campus-Event-Management
  application: <https://github.com/Junaidcodecrafter>

The application in the portfolio repository is a team project by
Ahmed Rehman and Junaid Mehmood. This DevOps repository documents
the CI/CD work around that application for a semester DevOps
project at COMSATS Institute of Information Technology (CIIT), Wah
campus.

## Limitations and honest status

- The pipeline has not been live-verified from the author's local
  machine: Docker, PHP, MySQL, and Jenkins runs were checked
  statically or by simulation, and the first real Jenkins build on
  the target is the live proof. Verification commands and expected
  outputs for every phase are in the phase deliveries and in
  [docs/screenshots-checklist.md](docs/screenshots-checklist.md).
- SonarQube and Trivy are report-only by design in this project:
  findings are visible in the console and in archived reports but
  do not fail the build. Turning them into hard quality gates is a
  later policy decision.
- All credentials, seed accounts, and database values in this
  repository are lab values for a university project. The security
  group allows the service ports from anywhere (`0.0.0.0/0`) for
  lab access; that is not a production configuration.
- The public IP changes on restart (no Elastic IP by default).
  Stop the instances when not in use to save cost; see
  [docs/runbook.md](docs/runbook.md).

# Pre-Push Checklist (Security)

Run this checklist before **every** push to the public
`Campus-Event-DevOps` repository. The repository is public, so
anything pushed is visible to everyone and cannot be reliably
un-published afterwards. The checklist has two parts: the
`.gitignore` review (what is protected, and what was fixed in
Phase 6), and the commands to run before pushing.

## 1. `.gitignore` review (Phase 6)

The reviewed `.gitignore` is at the repository root. The table
below states what each group protects and its status after the
Phase 6 review. "Protected" means the pattern was already present
and verified; "Added in Phase 6" means the pattern was missing
and was added, because the file it protects is created by normal
use of the project and would otherwise be committable by
accident.

| Pattern | Protects | Status |
| --- | --- | --- |
| `*.pem`, `terraform/*.pem` | SSH private keys, including the Terraform-generated `campus-devops-key.pem` | Protected |
| `*.tfstate`, `*.tfstate.*`, `terraform/terraform.tfstate*` | Terraform state, which can contain resource attributes and secrets | Protected |
| `.terraform/`, `terraform/.terraform/` | Provider plugins and local Terraform working files | Protected |
| `*.tfplan`, `tfplan`, `terraform/*.tfplan` | Saved plan files (can embed values from the configuration) | Added in Phase 6 |
| `ansible/inventory.ini` | Generated inventory containing the current public IP and key path | Protected |
| `ansible/group_vars/all.yml` | Real Jenkins/Grafana passwords (only `all.yml.example` is committed) | Protected |
| `ansible/group_vars/*.vault`, `*.vault` | Ansible Vault files | Protected |
| `ansible/*.retry` | Ansible retry files (can reveal hostnames/paths) | Protected |
| `source/`, `staging/` | Local portfolio-source clones and patched build contexts | Protected |
| `app-src/`, `k8s-rendered/`, `reports/` | Jenkins pipeline runtime artefacts created on the target (staging tree, rendered manifests, Trivy reports) | Added in Phase 6 |
| `__pycache__/`, `*.pyc`, `.pytest_cache/` | Python bytecode and test caches created by running the Selenium tests | Added in Phase 6 |
| `*.log`, `.env` | Log files and local environment/secret files | Added in Phase 6 |
| `.DS_Store`, `Thumbs.db`, `.vscode/`, `.idea/` | OS and editor noise | Protected |

Deliberately **not** ignored, and must stay committed:

- `.terraform.lock.hcl` — provider version lock file. Committing
  it makes Terraform runs reproducible. If it is ever added to
  `.gitignore` by mistake, remove that line.
- `ansible/group_vars/all.yml.example` — placeholder passwords
  only (`REPLACE_ME_...`). It is safe to commit precisely
  because it contains no real secret; see Section 3.
- `k8s/db-secret.yaml` and `db/init.sql` — lab values from the
  project brief (`root` / `root_password`, seed password
  `Test@1234`). These are intentional, documented lab values,
  not real credentials. They must never be replaced with real
  production credentials, and they must never be described as
  secure. See Section 3.

What `.gitignore` does **not** do: it cannot protect a file that
was already committed, and it cannot protect a secret typed into
a file that is not ignored (for example, a password pasted into
a `.md` file, a Jenkinsfile, or a YAML manifest). The commands
in Section 2 catch those cases before pushing.

## 2. Commands to run before pushing

Run these in the repository root on the laptop (or on the control
machine, if pushing from there). Every command must pass before
`git push`. If any command lists a file it should not, stop and
fix it — do not push around the failure.

Step 1 — See exactly what will be pushed. No `.pem`, `.tfstate`,
`.tfplan`, `inventory.ini`, `all.yml`, `source/`, `app-src/`,
`k8s-rendered/`, or `reports/` entry may appear here.

```bash
git status --short
git diff --cached --name-only
```

Step 2 — Confirm ignored files stay ignored, even if they exist
locally. Each of these paths must print its name (meaning "this
file is ignored") or "not ignored" must never appear for a
secret file. If a secret file prints as not ignored, add the
pattern to `.gitignore` and re-check before pushing.

```bash
git check-ignore -v terraform/campus-devops-key.pem terraform/terraform.tfstate ansible/inventory.ini ansible/group_vars/all.yml || true
git check-ignore -v app-src k8s-rendered reports tfplan || true
```

Step 3 — Scan the staged change for secrets and keys. The only
acceptable matches are the documented lab values and
placeholders listed in Section 3. Any other match stops the
push.

```bash
git diff --cached | grep -n -i "BEGIN.*PRIVATE KEY\|AKIA[0-9A-Z]\|password\s*=\s*['\"][^'\"]\|token\s*=\s*['\"][A-Za-z0-9]\|ghp_\|gho_\|-----BEGIN" || echo "No private keys or tokens in staged diff"
git diff --cached --name-only | grep -E "\.pem$|\.tfstate|inventory\.ini$|group_vars/all\.yml$" && echo "STOP: secret file staged" || echo "No secret file staged"
```

Step 4 — Scan the whole working tree (not just the diff) for
stray secrets that might be committed later. This is the same
scan used in the Phase 6 review; on 9 December 2026 it returned
only the documented lab values and `REPLACE_ME` placeholders.

```bash
grep -rn "BEGIN.*PRIVATE KEY" --exclude-dir=.git . || echo "No private keys found"
grep -rn "AKIA[0-9A-Z]\{16\}" --exclude-dir=.git . || echo "No AWS access keys found"
ls -la terraform/*.pem terraform/*.tfstate ansible/group_vars/all.yml 2>&1 | head -5
```

Step 5 — Only now, push.

```bash
git push
```

## 3. What is allowed to be in the repository

These values look like secrets but are intentional, documented,
lab-only values from the project brief. They may stay committed.
Anything stronger, real, or personal must never be added.

- `root` / `root_password` in `k8s/db-secret.yaml` and
  `ansible/group_vars/all.yml.example` (comment), and the
  matching `MYSQL_ROOT_PASSWORD` in Phase 1 verification
  commands. Lab database credentials only.
- Seed password `Test@1234` and its bcrypt hash in
  `db/init.sql`, `k8s/db-configmap.yaml`, and
  `docs/phase1-assumptions.md`. Lab seed accounts only.
- `REPLACE_ME_JENKINS_ADMIN_PASSWORD` and
  `REPLACE_ME_GRAFANA_ADMIN_PASSWORD` in
  `ansible/group_vars/all.yml.example`, and the matching
  comparisons in `ansible/site.yml`. Placeholders only; the
  real passwords live solely in the gitignored `all.yml` on the
  control machine.
- SonarQube default admin `admin` / `admin` mentioned in
  `all.yml.example` comments. Change it on first SonarQube
  login; the Jenkins `sonar-token` credential is created by
  Ansible at runtime and its value is never written to any file
  in this repository.
- Public IPs in documentation and screenshots. IPs are not
  secrets, but they change on restart; never present a
  screenshot IP as current without checking.

## 4. If a secret was already pushed

1. **Rotate it immediately.** Change the password, revoke the
   token, or delete the key pair in AWS — before doing anything
   else. Removing it from Git does not un-expose it; the old
   commit remains reachable on GitHub.
2. **Remove it from history.** Use `git filter-repo` (or BFG
   Repo-Cleaner) to rewrite every commit that contained the
   file, following that tool's own instructions. A plain
   `git rm` + new commit is not enough for a public repository.
3. **Force-push the cleaned history** (`git push --force`) and
   tell any collaborator to re-clone. Check GitHub's cached
   views and any forks afterwards.
4. **Verify.** Re-run the Section 2 scans on the cleaned tree
   and on `git log --all`, and confirm the secret no longer
   appears anywhere in history.
5. **Record it.** Note the rotation in the report so the
   incident is visible, and re-check `.gitignore` using the
   Section 1 table so the same class of file cannot be staged
   again.

## 5. Tick list (copy before each push)

- [ ] `git status` shows only the files I intend to push.
- [ ] No `.pem`, `.tfstate`, `.tfplan`, `inventory.ini`, or
      `all.yml` is staged.
- [ ] Secret scan (Section 2, Step 3) shows only documented
      lab values / placeholders.
- [ ] No password, token, or key was pasted into a `.md`,
      Jenkinsfile, YAML, or script file in this change.
- [ ] `.gitignore` was not weakened (no pattern removed) in
      this change.

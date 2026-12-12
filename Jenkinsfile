// Phase 8B: Campus Event DevOps CI/CD pipeline (declarative).
// Runs on the Jenkins built-in node on campus-devops-server. Every
// docker / kubectl command below therefore runs ON THE JENKINS HOST,
// as the jenkins user, against that host's Docker daemon and the
// kubeadm cluster built in Phase 8A. Plain docker commands only: no
// Compose file is used anywhere. Image tags are v<BUILD_NUMBER>,
// e.g. campus-backend:v12, prefixed with the private registry
// address from /var/lib/jenkins/cluster.env (written by Ansible in
// site-cluster-8b.yml; no address is hardcoded in this file).
// The portfolio repo (Campus-Event-Management) is cloned read-only
// and is NEVER pushed to: there is no `git push` in this file, on
// purpose. kubectl runs as jenkins with the kubeconfig Ansible
// copied to /var/lib/jenkins/.kube/config (no sudo, no Minikube).
// Images are PUSHED to the private registry on the control-plane
// node; workers pull them over the private VPC address.
// SonarQube and Trivy are ENFORCED in this version: the scanner
// waits for the quality gate, Stage 5 re-checks the gate through
// the SonarQube API, and Trivy exits 1 on any HIGH or CRITICAL
// finding. A failing gate or scan stops the build BEFORE any
// deploy stage runs, so a bad change can never reach the app.
// SonarQube and Trivy run on the separate monitoring instance
// (Phase 8A); Jenkins reaches them over private VPC addresses from
// cluster.env. The webhook is optional; without it, run the job
// with Build Now (see the Phase 4 delivery notes).
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timeout(time: 45, unit: 'MINUTES')
    }

    stages {
        stage('1 - Checkout') {
            steps {
                checkout scm
                sh '''
                    rm -rf app-src
                    git clone --depth 1 --branch main https://github.com/Ahmed-Rehman-360/Campus-Event-Management.git app-src
                    git -C app-src log --oneline -1
                    ls app-src
                '''
            }
        }

        stage('2 - Apply Overlay and Patches') {
            steps {
                sh '''
                    bash patches/apply_patches.sh app-src overlay
                '''
            }
        }

        stage('3 - PHP Lint') {
            steps {
                sh '''
                    docker run --rm -v "$PWD/app-src:/app-src" -w /app-src php:8.1-cli sh -c 'find . -name "*.php" -print0 | xargs -0 -n 1 php -l'
                '''
            }
        }

        stage('4 - SonarQube Scan') {
            steps {
                withCredentials([string(credentialsId: 'sonar-token', variable: 'SONAR_TOKEN')]) {
                    sh '''
                        set -e
                        [ -f /var/lib/jenkins/cluster.env ] || { echo "ERROR: /var/lib/jenkins/cluster.env is missing. Run site-cluster-8b.yml on the control machine first." >&2; exit 1; }
                        . /var/lib/jenkins/cluster.env
                        docker run --rm --network host -e SONAR_TOKEN="$SONAR_TOKEN" -v "$PWD/app-src:/usr/src" sonarsource/sonar-scanner-cli:latest -Dsonar.projectKey=campus-event-management -Dsonar.projectName="Campus Event Management" -Dsonar.sources=. -Dsonar.host.url="$SONAR_HOST_URL" -Dsonar.token="$SONAR_TOKEN" -Dsonar.sourceEncoding=UTF-8 -Dsonar.projectVersion="v$BUILD_NUMBER" -Dsonar.qualitygate.wait=true -Dsonar.qualitygate.timeout=300
                    '''
                }
            }
        }

        stage('5 - Quality Gate (Enforced)') {
            steps {
                withCredentials([string(credentialsId: 'sonar-token', variable: 'SONAR_TOKEN')]) {
                    sh '''
                        set -e
                        . /var/lib/jenkins/cluster.env
                        STATUS=$(curl -s -u "$SONAR_TOKEN:" "$SONAR_HOST_URL/api/qualitygates/project_status?projectKey=campus-event-management" | python3 -c "import json,sys; print(json.load(sys.stdin)['projectStatus']['status'])")
                        echo "SonarQube quality gate status: $STATUS"
                        if [ "$STATUS" != "OK" ]; then echo "ERROR: quality gate is $STATUS. Deployment is blocked; fix the new-code findings and rebuild." >&2; exit 1; fi
                    '''
                }
            }
        }

        stage('6 - Build Images') {
            steps {
                sh '''
                    set -e
                    [ -f /var/lib/jenkins/cluster.env ] || { echo "ERROR: /var/lib/jenkins/cluster.env is missing. Run site-cluster-8b.yml on the control machine first." >&2; exit 1; }
                    . /var/lib/jenkins/cluster.env
                    docker build -f docker/backend.Dockerfile -t "$REGISTRY_HOST/campus-backend:v$BUILD_NUMBER" app-src
                    cp docker/nginx.conf app-src/nginx.conf
                    docker build -f docker/frontend.Dockerfile -t "$REGISTRY_HOST/campus-frontend:v$BUILD_NUMBER" app-src
                    docker images | grep campus-
                '''
            }
        }

        stage('7 - Trivy Scan (Enforced)') {
            steps {
                                sh '''
                    set -e
                    [ -f /var/lib/jenkins/cluster.env ] || { echo "ERROR: /var/lib/jenkins/cluster.env is missing. Run site-cluster-8b.yml on the control machine first." >&2; exit 1; }
                    . /var/lib/jenkins/cluster.env
                    mkdir -p reports
                    TRIVY_FAIL=0
                    trivy image --server "$TRIVY_SERVER" --no-progress --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --format table -o reports/trivy-backend-image.txt "$REGISTRY_HOST/campus-backend:v$BUILD_NUMBER" || TRIVY_FAIL=1
                    trivy image --server "$TRIVY_SERVER" --no-progress --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --format json -o reports/trivy-backend-image.json "$REGISTRY_HOST/campus-backend:v$BUILD_NUMBER" || TRIVY_FAIL=1
                    trivy image --server "$TRIVY_SERVER" --no-progress --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --format table -o reports/trivy-frontend-image.txt "$REGISTRY_HOST/campus-frontend:v$BUILD_NUMBER" || TRIVY_FAIL=1
                    trivy image --server "$TRIVY_SERVER" --no-progress --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --format json -o reports/trivy-frontend-image.json "$REGISTRY_HOST/campus-frontend:v$BUILD_NUMBER" || TRIVY_FAIL=1
                    trivy fs --no-progress --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --format table -o reports/trivy-app-src-fs.txt app-src || TRIVY_FAIL=1
                    trivy fs --no-progress --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --format json -o reports/trivy-app-src-fs.json app-src || TRIVY_FAIL=1
                    python3 - <<'PY'
import json
targets = [
    ("Backend image", "reports/trivy-backend-image.json"),
    ("Frontend image", "reports/trivy-frontend-image.json"),
    ("Source tree", "reports/trivy-app-src-fs.json"),
]
lines = []
lines.append("# Trivy summary")
lines.append("")
lines.append("Scans used --severity HIGH,CRITICAL --ignore-unfixed, so this table counts only fixed HIGH/CRITICAL vulnerabilities. MEDIUM and LOW are not scanned in this stage.")
lines.append("")
lines.append("| Target | CRITICAL | HIGH | Total |")
lines.append("|---|---|---|---|")
missing = []
for name, path in targets:
    critical = 0
    high = 0
    try:
        data = json.load(open(path))
    except FileNotFoundError:
        missing.append(name)
        data = {"Results": []}
    for result in data.get("Results", []) or []:
        for vuln in result.get("Vulnerabilities") or []:
            severity = vuln.get("Severity", "UNKNOWN")
            if severity == "CRITICAL":
                critical += 1
            elif severity == "HIGH":
                high += 1
    lines.append("| " + name + " | " + str(critical) + " | " + str(high) + " | " + str(critical + high) + " |")
if missing:
    lines.append("")
    lines.append("Missing report files (scan did not complete; see console): " + ", ".join(missing) + ".")
lines.append("")
lines.append("Gate: the build fails if any HIGH or CRITICAL finding is present. A zero in this table means zero under the scan filter above, not zero of every severity.")
with open("reports/trivy-summary.md", "w") as out:
    out.write(chr(10).join(lines) + chr(10))
print(chr(10).join(lines))
PY
                    ls -l reports/
                    if [ "$TRIVY_FAIL" != "0" ]; then echo "ERROR: Trivy found HIGH/CRITICAL findings; deployment blocked." >&2; exit 1; fi
                '''
            }
        }

        stage('8 - Push Images to Registry') {
            steps {
                sh '''
                    set -e
                    . /var/lib/jenkins/cluster.env
                    docker push "$REGISTRY_HOST/campus-backend:v$BUILD_NUMBER"
                    docker push "$REGISTRY_HOST/campus-frontend:v$BUILD_NUMBER"
                    echo "Registry catalog:"
                    curl -s "http://$REGISTRY_HOST/v2/_catalog"
                    echo
                '''
            }
        }

        stage('9 - Deploy to Kubernetes') {
            steps {
                sh '''
                    set -e
                    . /var/lib/jenkins/cluster.env
                    export KUBECONFIG=/var/lib/jenkins/.kube/config
                    rm -rf k8s-rendered
                    mkdir -p k8s-rendered
                    cp k8s/*.yaml k8s-rendered/
                    sed -i "s|BACKEND_IMAGE_PLACEHOLDER|$REGISTRY_HOST/campus-backend:v$BUILD_NUMBER|g" k8s-rendered/backend-deployment.yaml
                    sed -i "s|FRONTEND_IMAGE_PLACEHOLDER|$REGISTRY_HOST/campus-frontend:v$BUILD_NUMBER|g" k8s-rendered/frontend-deployment.yaml
                    grep -n "campus-backend" k8s-rendered/backend-deployment.yaml
                    grep -n "campus-frontend" k8s-rendered/frontend-deployment.yaml
                    kubectl apply -f k8s-rendered/namespace.yaml
                    kubectl apply -f k8s-rendered/db-configmap.yaml
                    kubectl apply -f k8s-rendered/db-secret.yaml
                    kubectl apply -f k8s-rendered/db-deployment.yaml
                    kubectl apply -f k8s-rendered/db-service.yaml
                    kubectl apply -f k8s-rendered/backend-deployment.yaml
                    kubectl apply -f k8s-rendered/backend-service.yaml
                    kubectl apply -f k8s-rendered/frontend-deployment.yaml
                    kubectl apply -f k8s-rendered/frontend-service.yaml
                    kubectl rollout status deployment/db -n campus --timeout=300s
                    kubectl rollout status deployment/backend -n campus --timeout=300s
                    kubectl rollout status deployment/frontend -n campus --timeout=300s
                    kubectl get pods -n campus -o wide
                '''
            }
        }

        stage('10 - Smoke Test') {
            steps {
                sh '''
                    set -e
                    . /var/lib/jenkins/cluster.env
                    check_url() {
                      url="$1"
                      name="$2"
                      i=1
                      while [ "$i" -le 18 ]; do
                        code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$url" || echo "000")
                        echo "$name attempt $i: HTTP $code"
                        if [ "$code" = "200" ]; then
                          echo "$name OK (HTTP 200)"
                          return 0
                        fi
                        sleep 10
                        i=$((i + 1))
                      done
                      echo "ERROR: $name never returned HTTP 200 within 3 minutes" >&2
                      return 1
                    }
                    check_url "$APP_BASE_URL/app1_admin_president/login.php" "Admin/President login"
                    check_url "$APP_BASE_URL/app2_student_member/login.php" "Student/Member login"
                '''
            }
        }

        stage('11 - Selenium Tests') {
            steps {
                script {
                    // Phase 5: test_campus.py is the full suite (banner T1/T2,
                    // logins T3/T4, events T5). test_smoke.py is kept only as
                    // a fallback for checkouts that predate Phase 5. The
                    // base URL is the worker NodePort address from
                    // cluster.env (private VPC address, reachable from
                    // the Jenkins host); browsers use the public address.
                    if (fileExists('tests/selenium/test_campus.py')) {
                        sh 'set -e; . /var/lib/jenkins/cluster.env; BASE_URL="$APP_BASE_URL" python3 tests/selenium/test_campus.py'
                    } else if (fileExists('tests/selenium/test_smoke.py')) {
                        sh 'set -e; . /var/lib/jenkins/cluster.env; BASE_URL="$APP_BASE_URL" python3 tests/selenium/test_smoke.py'
                    } else {
                        currentBuild.result = 'UNSTABLE'
                        echo 'No Selenium test found in tests/selenium yet. Stage skipped; build stays green.'
                    }
                }
            }
        }
    }

    post {
        always {
            archiveArtifacts artifacts: 'reports/*', allowEmptyArchive: true, fingerprint: true
            sh '''
                export KUBECONFIG=/var/lib/jenkins/.kube/config
                kubectl get pods -n campus -o wide || true
                kubectl get svc -n campus || true
                . /var/lib/jenkins/cluster.env
                echo "App (Admin/President): $APP_URL_PUBLIC/app1_admin_president/"
                echo "App (Student/Member): $APP_URL_PUBLIC/app2_student_member/"
                echo "Grafana (monitoring instance): $GRAFANA_URL"
                echo "SonarQube (monitoring instance): $SONARQUBE_URL"
                echo "Prometheus (monitoring instance): $PROMETHEUS_URL"
                IP=$(curl -s --max-time 5 http://169.254.169.254/latest/meta-data/public-ipv4 || echo "TARGET_PUBLIC_IP")
                echo "Jenkins: http://$IP:8080/job/Campus-DevOps-Pipeline/"
            '''
            echo "Build v${env.BUILD_NUMBER} finished: ${currentBuild.currentResult}"
        }
    }
}

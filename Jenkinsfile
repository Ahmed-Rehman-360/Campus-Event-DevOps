// Phase 4: Campus Event DevOps CI/CD pipeline (declarative).
// Runs on the Jenkins built-in node on the target server
// (campus-devops-server). Every docker / kubectl / minikube command
// below therefore runs ON THE TARGET, as the jenkins user, against the
// target's Docker daemon and the Minikube cluster owned by ubuntu.
// Plain docker commands only: no Compose file is used anywhere.
// Image tags are v<BUILD_NUMBER>, e.g. campus-backend:v12. Images are
// loaded into Minikube with `minikube image load`; no registry is used.
// The portfolio repo (Campus-Event-Management) is cloned read-only and
// is NEVER pushed to: there is no `git push` in this file, on purpose.
// kubectl and minikube always run as ubuntu via
// `sudo -H -u ubuntu ...` (Phase 3 sudoers rule), because the kubeconfig
// and Minikube state live in /home/ubuntu. Docker runs directly as
// jenkins (docker group, Phase 3).
// SonarQube and Trivy are report-only: they never fail the build.
// The webhook is optional; without it, run the job with Build Now
// (see the Phase 4 delivery notes). First successful build needs the
// Jenkinsfile in the DevOps repo (this file) — Phase 3 Build #1
// correctly failed with "Jenkinsfile not found" before it existed.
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
                script {
                    try {
                        withCredentials([string(credentialsId: 'sonar-token', variable: 'SONAR_TOKEN')]) {
                            sh '''
                                docker run --rm --network host -e SONAR_TOKEN="$SONAR_TOKEN" -v "$PWD/app-src:/usr/src" sonarsource/sonar-scanner-cli:latest -Dsonar.projectKey=campus-event-management -Dsonar.projectName="Campus Event Management" -Dsonar.sources=. -Dsonar.host.url=http://localhost:9000 -Dsonar.token="$SONAR_TOKEN" -Dsonar.sourceEncoding=UTF-8
                            '''
                        }
                    } catch (err) {
                        currentBuild.result = 'UNSTABLE'
                        echo "SonarQube scan did not complete (report only, build continues): ${err.getMessage()}"
                        echo 'Check SonarQube at http://localhost:9000 and the sonar-token credential in Jenkins (Manage Jenkins > Credentials).'
                    }
                }
            }
        }

        stage('5 - Build Images') {
            steps {
                sh '''
                    docker build -f docker/backend.Dockerfile -t campus-backend:v$BUILD_NUMBER app-src
                    cp docker/nginx.conf app-src/nginx.conf
                    docker build -f docker/frontend.Dockerfile -t campus-frontend:v$BUILD_NUMBER app-src
                    docker images | grep campus-
                '''
            }
        }

        stage('6 - Trivy Scan') {
            steps {
                sh '''
                    mkdir -p reports
                    trivy image --no-progress --severity HIGH,CRITICAL --exit-code 0 --format table -o reports/trivy-backend-image.txt campus-backend:v$BUILD_NUMBER
                    trivy image --no-progress --severity HIGH,CRITICAL --exit-code 0 --format table -o reports/trivy-frontend-image.txt campus-frontend:v$BUILD_NUMBER
                    trivy fs --no-progress --severity HIGH,CRITICAL --exit-code 0 --format table -o reports/trivy-app-src-fs.txt app-src
                    ls -l reports/
                '''
            }
        }

        stage('7 - Load Images into Minikube') {
            steps {
                sh '''
                    sudo -H -u ubuntu minikube image load campus-backend:v$BUILD_NUMBER
                    sudo -H -u ubuntu minikube image load campus-frontend:v$BUILD_NUMBER
                    sudo -H -u ubuntu minikube image ls | grep campus-
                '''
            }
        }

        stage('8 - Deploy to Kubernetes') {
            steps {
                sh '''
                    rm -rf k8s-rendered
                    mkdir -p k8s-rendered
                    cp k8s/*.yaml k8s-rendered/
                    sed -i "s|BACKEND_IMAGE_PLACEHOLDER|campus-backend:v$BUILD_NUMBER|g" k8s-rendered/backend-deployment.yaml
                    sed -i "s|FRONTEND_IMAGE_PLACEHOLDER|campus-frontend:v$BUILD_NUMBER|g" k8s-rendered/frontend-deployment.yaml
                    grep -n "campus-backend" k8s-rendered/backend-deployment.yaml
                    grep -n "campus-frontend" k8s-rendered/frontend-deployment.yaml
                    sudo -H -u ubuntu kubectl apply -f k8s-rendered/namespace.yaml
                    sudo -H -u ubuntu kubectl apply -f k8s-rendered/db-configmap.yaml
                    sudo -H -u ubuntu kubectl apply -f k8s-rendered/db-secret.yaml
                    sudo -H -u ubuntu kubectl apply -f k8s-rendered/db-deployment.yaml
                    sudo -H -u ubuntu kubectl apply -f k8s-rendered/db-service.yaml
                    sudo -H -u ubuntu kubectl apply -f k8s-rendered/backend-deployment.yaml
                    sudo -H -u ubuntu kubectl apply -f k8s-rendered/backend-service.yaml
                    sudo -H -u ubuntu kubectl apply -f k8s-rendered/frontend-deployment.yaml
                    sudo -H -u ubuntu kubectl apply -f k8s-rendered/frontend-service.yaml
                    sudo -H -u ubuntu kubectl rollout status deployment/db -n campus --timeout=300s
                    sudo -H -u ubuntu kubectl rollout status deployment/backend -n campus --timeout=300s
                    sudo -H -u ubuntu kubectl rollout status deployment/frontend -n campus --timeout=300s
                '''
            }
        }

        stage('9 - Smoke Test') {
            steps {
                sh '''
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
                    check_url "http://localhost:8082/app1_admin_president/login.php" "Admin/President login"
                    check_url "http://localhost:8082/app2_student_member/login.php" "Student/Member login"
                '''
            }
        }

        stage('10 - Selenium Tests') {
            steps {
                script {
                    // Phase 5: test_campus.py is the full suite (banner T1/T2,
                    // logins T3/T4, events T5). test_smoke.py is kept only as
                    // a fallback for checkouts that predate Phase 5.
                    if (fileExists('tests/selenium/test_campus.py')) {
                        sh 'BASE_URL=http://localhost:8082 python3 tests/selenium/test_campus.py'
                    } else if (fileExists('tests/selenium/test_smoke.py')) {
                        sh 'BASE_URL=http://localhost:8082 python3 tests/selenium/test_smoke.py'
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
            archiveArtifacts artifacts: 'reports/*.txt', allowEmptyArchive: true, fingerprint: true
            sh '''
                sudo -H -u ubuntu kubectl get pods -n campus -o wide || true
                sudo -H -u ubuntu kubectl get svc -n campus || true
                IP=$(curl -s --max-time 5 http://169.254.169.254/latest/meta-data/public-ipv4 || echo "TARGET_PUBLIC_IP")
                echo "App (Admin/President): http://$IP:8082/app1_admin_president/"
                echo "App (Student/Member): http://$IP:8082/app2_student_member/"
                echo "Jenkins: http://$IP:8080/job/Campus-DevOps-Pipeline/"
            '''
            echo "Build v${env.BUILD_NUMBER} finished: ${currentBuild.currentResult}"
        }
    }
}

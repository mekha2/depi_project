pipeline {
    agent any

    environment {
        IMAGE_NAME = "depi_project-traffic-app"
    }

    stages {
        stage('1. Checkout Code') {
            steps {
                checkout scm
                script {
                    env.SHORT_SHA = sh(script: "git rev-parse --short HEAD", returnStdout: true).trim()
                    env.IMAGE_TAG = "${env.BUILD_NUMBER}-${env.SHORT_SHA}"
                }
                echo "Pulled latest code from GitHub (Commit: ${env.SHORT_SHA})..."
            }
        }

        stage('2. Build & Tag Docker Image') {
            steps {
                echo "Building Docker image tagged ${IMAGE_NAME}:${env.IMAGE_TAG}..."
                sh """
                    docker build -t ${IMAGE_NAME}:${env.IMAGE_TAG} ./app
                    docker tag ${IMAGE_NAME}:${env.IMAGE_TAG} ${IMAGE_NAME}:latest
                """
            }
        }

        stage('3. Unit Tests & Linting') {
            steps {
                echo 'Running unit tests inside isolated Python container...'
                sh """
                    if [ -d "tests" ]; then
                        docker run --rm -v "\$(pwd):/workspace" -w /workspace python:3.11-slim sh -c "pip install --no-cache-dir -q -r app/requirements.txt pytest && python3 -m pytest tests/"
                    else
                        echo "Running basic syntax check..."
                        docker run --rm ${IMAGE_NAME}:${env.IMAGE_TAG} python3 -m py_compile app.py
                    fi
                """
            }
        }

        stage('4. Integration & Metrics Smoke Test') {
            steps {
                echo 'Verifying container endpoints and /metrics...'
                sh """
                    docker rm -f test_traffic_app || true
                    docker run -d --name test_traffic_app ${IMAGE_NAME}:${env.IMAGE_TAG}
                    sleep 3
                    TEST_IP=\$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' test_traffic_app)
                    curl -f http://\${TEST_IP}:5000/
                    curl -f http://\${TEST_IP}:5000/metrics || echo "Warning: /metrics endpoint pending app update"
                """
            }
        }

        stage('5. Deploy & Health Check with Auto-Rollback') {
            steps {
                echo 'Deploying full stack and verifying health...'
                sh """
                    PREV_TAG=\$(docker inspect --format='{{index .Config.Image}}' traffic_dashboard 2>/dev/null || echo "${IMAGE_NAME}:stable")

                    if command -v kubectl >/dev/null 2>&1 && kubectl cluster-info >/dev/null 2>&1; then
                        echo "Deploying to Kubernetes..."
                        kubectl apply -f k8s/secret.yaml.example || true
                        kubectl apply -f k8s/
                        kubectl set image deployment/traffic-app-deployment traffic-app=${IMAGE_NAME}:${env.IMAGE_TAG}
                        if ! kubectl rollout status deployment/traffic-app-deployment --timeout=60s; then
                            echo "K8s deployment failed! Triggering automated rollback..."
                            kubectl rollout undo deployment/traffic-app-deployment
                            exit 1
                        fi
                    else
                        echo "Deploying full stack via Docker Compose (App + Nginx + Monitoring)..."
                        docker rm -f traffic_dashboard traffic-app || true
                        if ! (docker compose -f docker-compose.yml -f docker-compose.monitoring.yml up -d --build && sleep 3 && (curl -f http://localhost/ || curl -f http://localhost:5000/)); then
                            echo "Compose deployment or health check failed! Rolling back to \${PREV_TAG}..."
                            docker rm -f traffic_dashboard traffic-app || true
                            docker run -d --name traffic_dashboard --restart always -p 5000:5000 \${PREV_TAG}
                            exit 1
                        fi
                    fi
                """
            }
        }
    }

    post {
        success {
            sh "docker tag ${IMAGE_NAME}:${env.IMAGE_TAG} ${IMAGE_NAME}:stable || true"
            echo "Pipeline succeeded! Build ${env.IMAGE_TAG} is live and tagged as stable."
        }
        failure {
            echo "Pipeline failed! Automated rollback executed if deployment was reached."
        }
        always {
            sh 'docker rm -f test_traffic_app || true'
            sh 'docker image prune -f || true'
        }
    }
}

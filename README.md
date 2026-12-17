# 🚦 Cairo Smart Traffic Monitoring & DevOps Platform

An end-to-end containerized microservices, CI/CD, Kubernetes, Infrastructure-as-Code, and Observability platform built for the **DEPI DevOps Track Graduation Project**.

---

## 🌐 Live Deployment (AWS)

| Page / Endpoint | Live URL | Status |
| :--- | :--- | :--- |
| **Cairo Traffic Dashboard** | http://13.53.115.21 | Live on AWS EC2 (`Nginx` → `Flask`) |
| **Traffic Telemetry API (JSON)** | http://13.53.115.21/api/traffic | Live 5s simulated Cairo sensors |
| **Health Check** | http://13.53.115.21/health | Returns `200 healthy` |

---

## 🎯 Project Roadmap Infographic

![DEPI DevOps Project Infographic](Infographic/infographic.jpeg)

---

## 📖 What This Project Does

The **Cairo Smart Traffic Monitoring Platform** collects and simulates real-time vehicle density across 5 major Cairo traffic corridors (**October Bridge**, **Ring Road**, **Salah Salem**, **University St**, and **Airport Rd**), serves live telemetry through a REST API, and visualizes urban congestion on an interactive dark-themed web dashboard.

Around the core application, the platform implements a complete production-style DevOps lifecycle:
- **Live Backend Telemetry (`Flask`):** Background simulation thread with `threading.Lock()` thread safety, configurable `SIMULATION_INTERVAL_SEC`, health endpoint (`/health`), and native Prometheus metrics (`/metrics`).
- **Interactive UI (`HTML/CSS/SVG`):** Real-time Cairo road map + Nile River, overall congestion ring gauge, alerts feed, and 5-second polling.
- **Reverse Proxy & Security (`Nginx`):** Serves static UI assets on port `80`, proxies API traffic with rate limiting (`50r/s`), and locks `/metrics` to localhost and RFC1918 private networks (`deny all` externally).
- **CI/CD Automation (`Jenkins`):** 5-stage pipeline (`Checkout` → `Build & Tag` → `Isolated Pytest` → `Container /metrics Smoke Test` → `Kubernetes/Compose Deploy with Automated Rollback`).
- **Orchestration & Auto-Scaling (`Kubernetes`):** 3-replica `Deployment` with readiness/liveness probes, resource quotas, `ConfigMap`/`Secret` injection, `NodePort` (`30080`), and `HorizontalPodAutoscaler` (`2`–`6` pods at `70%` CPU).
- **Observability (`Prometheus` + `cAdvisor` + `Grafana`):** Auto-provisioned 10-panel Grafana dashboard and 8 Prometheus alert rules tracking application errors, p95 latency, sensor congestion (`>= 2000 veh/h`), and container CPU/memory.
- **Cloud IaC & Provisioning (`Terraform` + `Ansible`):** Provisions AWS (`eu-north-1`) VPC, hardened Security Groups, and IMDSv2 EC2 instances, auto-generating `ansible/inventory/aws.yml` for idempotent Ansible deployment and HTTP verification.

---

## 🏗️ Architecture Diagram

![System and Monitoring Architecture](docs/screenshots/architecture_diagram.png)

```mermaid
flowchart LR
    User["User / Browser (:80)"] --> Nginx["Nginx Reverse Proxy (:80)\nStatic UI + Rate Limit + /metrics ACL"]
    Nginx -->|"/ (static)"| UI["Cairo Traffic Dashboard\n(dashboard/index.html)"]
    Nginx -->|"/api/traffic"| Flask["Flask API (UID 1001 :5000)\n5s Sensor Sim + /health + /metrics"]
    Prom["Prometheus (:9090)\n15s Scrape + 8 Alert Rules"] -->|"/metrics"| Flask
    Prom -->|":8080"| cAdv["cAdvisor (:8080)\nContainer CPU & Memory"]
    Grafana["Grafana (:3000)\n10-Panel Live Dashboard"] --> Prom
    Jenkins["Jenkins 5-Stage CI/CD"] -->|"Build, Pytest, Smoke & Rollback"| Flask
    TF["Terraform (AWS eu-north-1)"] -->|"Generates aws.yml"| Ans["Ansible (common, docker, traffic_stack)"]
```

---

## 📁 Repository Structure

```text
depi_project/
├── app/                         # Flask API, live simulator, multi-stage non-root Dockerfile
├── dashboard/                   # Interactive Cairo Traffic web UI (HTML/CSS/SVG)
├── nginx/                       # Reverse proxy, rate limiting, and internal /metrics ACL
├── tests/                       # Pytest unit tests & concurrent load test script
├── k8s/                         # Deployment (probes), NodePort Service, HPA, ConfigMap, secret example
├── monitoring/                  # Prometheus config, 8 alert rules, provisioned Grafana dashboard
├── terraform/                   # AWS VPC, hardened Security Groups, EC2, dynamic Ansible inventory
├── ansible/                     # Playbooks & 3 roles (common, docker, traffic_stack + HTTP verify)
├── docs/                        # System planning, design PDFs, and deployment screenshots
├── Jenkinsfile                  # 5-stage CI/CD pipeline with automated rollback
├── docker-compose.yml           # Core stack (Flask App + Nginx)
├── docker-compose.monitoring.yml# Observability overlay (Prometheus + cAdvisor + Grafana)
└── deploy-k8s.sh                # Automated Minikube build, secret, manifest & rollout script
```

---

## 🚀 Quick Start & Deployment Guide

### 1. Run Full Stack + Monitoring (Docker Compose)
```bash
git clone https://github.com/mekha2/depi_project.git
cd depi_project
docker compose -f docker-compose.yml -f docker-compose.monitoring.yml up -d --build
```
Verify running containers and non-root execution:
```bash
docker ps
docker exec traffic_dashboard id   # Expected: uid=1001(appuser)
```

### 2. Run Automated Tests & Load Generator
```bash
# Unit tests
python3 -m pytest tests/

# Concurrent load test (100 requests across 10 worker threads)
python3 tests/load_test.py
```

### 3. Deploy to Kubernetes (Minikube)

> **⚠️ Prerequisite — Metrics Server (Required for HPA):**  
> `k8s/hpa.yaml` (`autoscaling/v2`) scales pods between `2` and `6` replicas when CPU exceeds `70%` of the `100m` request. Kubernetes **Metrics Server** must be running in the cluster for HPA to read pod CPU usage (without it, `kubectl get hpa` displays `<unknown>/70%`).
> - **Minikube:** `./deploy-k8s.sh` automatically runs `minikube addons enable metrics-server`.
> - **Other K8s clusters (if not pre-installed):**
>   ```bash
>   kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
>   ```

```bash
./deploy-k8s.sh
kubectl get pods,svc,hpa
minikube ip
```
Access the Kubernetes service at `http://<minikube-ip>:30080`.

### 4. Provision AWS & Deploy via Ansible
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # Set your admin_cidr (YOUR_IP/32) & key path
terraform init && terraform validate
terraform apply
cd ../ansible
ansible-playbook -i inventory/aws.yml playbooks/site.yml
```

### 5. Clean Teardown
```bash
docker compose -f docker-compose.yml -f docker-compose.monitoring.yml down
```

---

## 🔄 CI/CD Pipeline & Automated Rollback Strategy

The [`Jenkinsfile`](Jenkinsfile) automates testing, container verification, deployment, and recovery across **5 stages**:

1. **Checkout Code:** Extracts commit SHA (`IMAGE_TAG="${BUILD_NUMBER}-${SHORT_SHA}"`) for traceable immutable builds.
2. **Build & Tag Docker Image:** Builds `depi_project-traffic-app:${IMAGE_TAG}` and updates `:latest`.
3. **Unit Tests & Linting:** Runs `pytest tests/` inside an isolated `python:3.11-slim` container.
4. **Integration & Metrics Smoke Test:** Spins up an ephemeral container (`test_traffic_app`) and validates HTTP responses on `/` and `/metrics`.
5. **Deploy & Health Check with Automated Rollback:**
   - **Kubernetes Mode:** Applies `k8s/` manifests, updates the deployment image (`kubectl set image`), and verifies rollout with `kubectl rollout status deployment/traffic-app-deployment --timeout=60s`. If probes fail or timeout expires, it automatically triggers **`kubectl rollout undo deployment/traffic-app-deployment`**.
   - **Docker Compose Mode:** Records the currently running image in `PREV_TAG` (falling back to `:stable`). If `docker compose ... up -d --build` or post-deploy `curl` health checks (`http://localhost/` / `:5000/`) fail, it removes the failed container and immediately restores `${PREV_TAG}`.
   - **Post-Build Promotion:** On success (`post { success }`), promotes the verified image to `depi_project-traffic-app:stable` and cleans up temporary test artifacts (`post { always }`).

---

## 🌐 Service URLs & API Endpoints

| Service / Endpoint | Live AWS / Local URL | Notes |
| :--- | :--- | :--- |
| **Cairo Traffic Dashboard** | http://13.53.115.21 • `http://localhost` | Served by Nginx on port `80` |
| **Live Traffic Telemetry API** | http://13.53.115.21/api/traffic • `http://localhost/api/traffic` | Proxied to Flask `/api/traffic` & `/api/v1/telemetry` |
| **Health Check** | http://13.53.115.21/health • `http://localhost/health` | Used by Docker `HEALTHCHECK` & Kubernetes Probes |
| **Prometheus UI & Alerts** | `http://localhost:9090` | Targets status & 8 evaluation rules (`traffic_alerts.yml`) |
| **Grafana Dashboard** | `http://localhost:3000` | Default `admin` / `admin` → *Traffic Dashboard - Monitoring* |
| **Kubernetes NodePort API** | `http://192.168.49.2:30080` | Exposed across 3 pods managed by `traffic-app-hpa` |

---

## 📸 Proof of Deployment & Live Screenshots

### 1. Docker Compose Build, Non-Root Verification & Clean Lifecycle
![Docker Compose Build and Up](docs/screenshots/01_docker_compose_up.jpg)
![Docker ps Healthy and Non-Root UID 1001](docs/screenshots/02_docker_ps_non_root.jpg)

### 2. Live Cairo Traffic Web Dashboard (`http://localhost`)
![Cairo Traffic Web Dashboard](docs/screenshots/03_cairo_traffic_dashboard.jpg)

### 3. Grafana Live Monitoring Dashboard (`http://localhost:3000`)
![Grafana Live Monitoring Dashboard](docs/screenshots/04_grafana_live_monitoring.jpg)

### 4. Kubernetes Rollout, Service, HPA & Live NodePort Telemetry (`:30080`)
![Kubernetes Pods Service HPA](docs/screenshots/05_kubernetes_pods_svc_hpa.jpg)
![Kubernetes Live NodePort JSON](docs/screenshots/06_kubernetes_nodeport_json.jpg)

### 5. Clean Stack Teardown
![Docker Compose Down Cleanup](docs/screenshots/07_docker_compose_down.jpg)

---

## 🔐 Security Practices Implemented

- **Non-Root Container (`UID 1001`):** `app/Dockerfile` builds Python wheels in a builder stage and runs runtime as `appuser` (`USER 1001`).
- **Metrics Access Control:** Nginx blocks external requests to `/metrics`, allowing only `127.0.0.1` and private RFC1918 subnets.
- **Secret Hygiene:** `k8s/secret.yaml`, `*.tfvars`, `*.tfstate`, and `ansible/inventory/aws.yml` are git-ignored; safe templates (`secret.yaml.example`, `terraform.tfvars.example`) are committed instead.
- **Cloud Hardening:** Terraform rejects `admin_cidr = 0.0.0.0/0` for administrative ports (`22`, `3000`, `9090`, `8080`, `6443`, `30080`), enforces **IMDSv2**, and encrypts EBS root volumes (`gp3`).

---

## 👥 Team Contributions (Verified Git History)

| Member | Assigned Focus & Delivered Components |
| :--- | :--- |
| **Mohamed Mekhemar (`mekha2`)** | Backend API (`app/app.py`), Multi-stage Non-Root `app/Dockerfile`, Kubernetes (`k8s/*` + HPA + Probes + ConfigMap/Secret), `deploy-k8s.sh`, Compose & Repo integration |
| **Asmaa Hany** | Interactive Cairo Traffic Frontend (`dashboard/index.html`) with live SVG road map, congestion gauge, alerts feed, and initial Nginx PR integration |
| **Nagat** | Observability stack (`monitoring/*`, `docker-compose.monitoring.yml`: Prometheus + cAdvisor + Grafana + 8 Alerts) & Ansible 3-role automation (`ansible/*`) |
| **Mohamed Abdelhamed (`@mohamedacv`)** | 5-Stage `Jenkinsfile` CI/CD with isolated Pytest, `/metrics` smoke test & auto-rollback, production `nginx/nginx.conf` + ACL, `tests/test_app.py`, `tests/load_test.py` |
| **Marawan Elmadawy (`@marawan-elsayed-elmadawy`)** | AWS Cloud Infrastructure (`terraform/*`: VPC, Security Groups, IMDSv2 EC2, dynamic Ansible inventory) & Planning/Design Documentation (`docs/*.pdf`) |

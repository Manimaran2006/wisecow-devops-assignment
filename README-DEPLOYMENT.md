# Wisecow — containerized Kubernetes deployment

This repository packages the supplied Wisecow Bash application, publishes its image to GitHub Container Registry (GHCR), and provides Kubernetes deployment, service and TLS Ingress manifests.

## Included assessment deliverables

- `Dockerfile`: installs `fortune`, `cowsay` and netcat; runs the application as an unprivileged user.
- `k8s/`: namespace, two-replica Deployment, ClusterIP Service and HTTPS Ingress.
- `.github/workflows/ci-cd.yml`: builds on pull requests and pushes images on pushes to `main`; deploys when `KUBE_CONFIG` is configured.
- `scripts/system-health.sh`: Linux CPU, memory, root disk and process monitoring.
- `scripts/app-health-check.sh`: HTTP status-based application availability check.

## 1. Build and run locally

```bash
docker build -t wisecow:local .
docker run --rm -p 4499:4499 wisecow:local
```

Open `http://localhost:4499`. In another terminal, test it:

```bash
curl http://localhost:4499
```

## 2. Publish to GHCR

1. Push this project to a GitHub repository and use the `main` branch.
2. In repository **Settings → Actions → General**, allow the workflow to create and write packages (the workflow requests `packages: write`).
3. Push a commit to `main`. The workflow publishes `ghcr.io/OWNER/wisecow:latest` and a commit-SHA tag.
4. If the GHCR package is private, configure an `imagePullSecret` in the `wisecow` namespace or make the package public.

## 3. Deploy to Kubernetes

Requirements: a working Kubernetes cluster and `kubectl` access. Install an NGINX Ingress Controller in the cluster.

Update the image in `k8s/deployment.yaml` from `ghcr.io/your-github-username/wisecow:latest` to your lowercase GHCR image name, then:

```bash
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/ingress.yaml
kubectl get pods,svc,ingress -n wisecow
```

For a quick non-TLS test without an Ingress controller:

```bash
kubectl port-forward -n wisecow svc/wisecow 8080:80
```

Then open `http://localhost:8080`.

## 4. Enable TLS

The Ingress expects a TLS secret named `wisecow-tls` and host `wisecow.example.com`.

1. Point your DNS A/AAAA record for the host to the Ingress controller's external IP.
2. Obtain a certificate and private key for that exact host from your certificate authority.
3. Create the Kubernetes TLS secret:

```bash
kubectl create secret tls wisecow-tls \
  --cert=fullchain.pem --key=privkey.pem -n wisecow
```

4. Replace `wisecow.example.com` in `k8s/ingress.yaml` with your real DNS hostname and apply it:

```bash
kubectl apply -f k8s/ingress.yaml
kubectl describe ingress wisecow -n wisecow
```

TLS terminates at the Ingress controller; traffic from the Ingress to the in-cluster Service is HTTP. Do not expose the NodePort/Pod directly to the public internet.

## 5. Configure continuous deployment

The workflow always builds and pushes on `main`. To enable the deployment job:

1. Generate a base64-encoded kubeconfig for a dedicated deployment identity with only the permissions required to update the `wisecow` namespace.
2. In GitHub repository **Settings → Secrets and variables → Actions**, add secret `KUBE_CONFIG` containing the base64-encoded kubeconfig.
3. Ensure the GitHub runner can reach the Kubernetes API endpoint. For a private cluster, use a self-hosted runner inside the network.
4. The workflow applies manifests, updates the Deployment to the just-built commit image, and waits for rollout completion.

Example encoding command (Linux):

```bash
base64 -w 0 ~/.kube/config
```

Protect this secret carefully. Never commit kubeconfig, certificates, private keys or registry credentials to Git.

## 6. Problem Statement 2 — selected objectives

### Objective 1: System Health Monitoring

```bash
chmod +x scripts/system-health.sh
./scripts/system-health.sh
```

Thresholds default to CPU, memory and root disk usage above 80%. Override them with environment variables, for example:

```bash
CPU_THRESHOLD=70 MEM_THRESHOLD=75 DISK_THRESHOLD=85 ./scripts/system-health.sh
```

Alerts and measurements are printed and appended to `system-health.log`. The script samples CPU over one second and reads memory from `/proc/meminfo`.

### Objective 2: Application Health Checker

Install `curl`, then run:

```bash
chmod +x scripts/app-health-check.sh
./scripts/app-health-check.sh http://127.0.0.1:4499/
```

A 2xx HTTP response is reported as `UP` (exit code 0); connection failures, timeouts and non-2xx responses are `DOWN` (exit code 1). Logs are appended to `app-health.log`.

## Notes

- The assessment PDF asks for any two Problem Statement 2 objectives; the two scripts above implement system monitoring and HTTP application health checking.
- A successful image build is automated once pushed to GitHub. Kubernetes deployment and public HTTPS become operational only after a real cluster, DNS name, Ingress controller, TLS certificate and GitHub secret are configured. Those account- and infrastructure-specific steps cannot be completed from the source ZIP alone.
- Validate YAML and shell scripts in your target environment before production use.

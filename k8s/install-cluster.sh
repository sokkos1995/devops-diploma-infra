#!/usr/bin/env bash
# Ingress on port 80 and kube-prometheus-stack. Run after the node group is Ready.
set -euo pipefail

cd "$(dirname "$0")"

if ! command -v helm >/dev/null || ! command -v kubectl >/dev/null; then
  echo "Need helm and kubectl on PATH, and a kubeconfig for the diploma cluster." >&2
  exit 1
fi

TF_DIR="$(cd ../terraform/infra && pwd)"
INGRESS_IP="${INGRESS_IP:-}"
APP_FQDN="${APP_FQDN:-diploma.netology-kdsoko.com}"

if [[ -z "$INGRESS_IP" ]]; then
  if command -v terraform >/dev/null && [[ -d "$TF_DIR" ]]; then
    INGRESS_IP="$(cd "$TF_DIR" && terraform output -raw ingress_public_ip 2>/dev/null || true)"
  fi
fi

if [[ -z "$INGRESS_IP" ]]; then
  echo "Set INGRESS_IP to the static address from: terraform -chdir=$TF_DIR output -raw ingress_public_ip" >&2
  exit 1
fi

if command -v terraform >/dev/null && [[ -d "$TF_DIR" ]]; then
  APP_FQDN="$(cd "$TF_DIR" && terraform output -raw app_fqdn 2>/dev/null || echo "$APP_FQDN")"
fi

helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --create-namespace \
  --version 4.15.1 \
  --set controller.service.type=LoadBalancer \
  --set controller.service.loadBalancerIP="$INGRESS_IP" \
  --set controller.resources.requests.cpu=50m \
  --set controller.resources.requests.memory=128Mi \
  --set controller.resources.limits.memory=256Mi \
  --wait \
  --timeout 10m

helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --create-namespace \
  --version 94.5.0 \
  --values monitoring-values.yaml \
  --set "grafana.ingress.hosts[0]=${APP_FQDN}" \
  --wait \
  --timeout 15m

echo
echo "Load balancer:"
kubectl get svc -n ingress-nginx ingress-nginx-controller
echo
echo "Application: http://${APP_FQDN}/"
echo "Grafana:     http://${APP_FQDN}/grafana   admin / diploma-admin"

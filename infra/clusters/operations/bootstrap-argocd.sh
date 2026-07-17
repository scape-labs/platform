#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
EXTERNAL_SECRETS_OVERLAY="${ROOT_DIR}/applications/apps/external-secrets/operations"
ARGOCD_OVERLAY="${ROOT_DIR}/applications/apps/argocd/operations"
APP_OF_APPS="${ROOT_DIR}/applications/applications.yaml"

usage() {
  cat <<'EOF'
Usage: ./infra/clusters/operations/bootstrap-argocd.sh [--yes]

Bootstraps Argo CD onto the current kubectl context for the operations cluster.

The script applies the existing GitOps sources in dependency order:
  1. external-secrets, so ExternalSecret/ClusterSecretStore CRDs exist
  2. Argo CD operations overlay
  3. applications/applications.yaml app-of-apps root Application

Options:
  -y, --yes   Skip interactive kube-context confirmation.
  -h, --help  Show this help.

Environment:
  BOOTSTRAP_ARGOCD_YES=true   Also skips interactive confirmation.
EOF
}

ASSUME_YES="${BOOTSTRAP_ARGOCD_YES:-false}"
while [[ $# -gt 0 ]]; do
  case "$1" in
    -y|--yes)
      ASSUME_YES=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

require_command() {
  local command="$1"
  if ! command -v "${command}" >/dev/null 2>&1; then
    echo "Missing required command: ${command}" >&2
    exit 1
  fi
}

kustomize_build() {
  local path="$1"

  if command -v kustomize >/dev/null 2>&1; then
    kustomize build --enable-helm --load-restrictor=LoadRestrictionsNone "${path}"
  else
    kubectl kustomize --enable-helm --load-restrictor=LoadRestrictionsNone "${path}"
  fi
}

apply_bootstrap_overlay() {
  # External Secrets and Argo CD CRDs exceed the client-side apply annotation
  # limit. Force conflicts makes reruns idempotent after Argo CD owns fields.
  kubectl apply --server-side --force-conflicts -f -
}

require_command kubectl
require_command helm

for path in "${EXTERNAL_SECRETS_OVERLAY}" "${ARGOCD_OVERLAY}" "${APP_OF_APPS}"; do
  if [[ ! -e "${path}" ]]; then
    echo "Expected bootstrap input does not exist: ${path}" >&2
    exit 1
  fi
done

current_context="$(kubectl config current-context)"
echo "Current kubectl context: ${current_context}"

if [[ "${ASSUME_YES}" != "true" ]]; then
  read -r -p "Bootstrap Argo CD into this cluster? Type 'yes' to continue: " confirmation
  if [[ "${confirmation}" != "yes" ]]; then
    echo "Aborted."
    exit 1
  fi
fi

echo "Creating required namespaces"
kubectl create namespace external-secrets --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

echo "Installing External Secrets before Argo CD because the Argo CD overlay uses ExternalSecret CRDs"
kustomize_build "${EXTERNAL_SECRETS_OVERLAY}" | apply_bootstrap_overlay

echo "Waiting for External Secrets CRDs"
kubectl wait --for=condition=Established crd/externalsecrets.external-secrets.io --timeout=120s
kubectl wait --for=condition=Established crd/clustersecretstores.external-secrets.io --timeout=120s

echo "Waiting for External Secrets controller deployments"
kubectl -n external-secrets rollout status deployment/external-secrets --timeout=180s
kubectl -n external-secrets rollout status deployment/external-secrets-webhook --timeout=180s
kubectl -n external-secrets rollout status deployment/external-secrets-cert-controller --timeout=180s

echo "Installing Argo CD from applications/apps/argocd/operations"
kustomize_build "${ARGOCD_OVERLAY}" | apply_bootstrap_overlay

echo "Waiting for Argo CD CRDs"
kubectl wait --for=condition=Established crd/applications.argoproj.io --timeout=120s
kubectl wait --for=condition=Established crd/applicationsets.argoproj.io --timeout=120s
kubectl wait --for=condition=Established crd/appprojects.argoproj.io --timeout=120s

echo "Waiting for Argo CD workloads"
kubectl -n argocd rollout status deployment/argocd-server --timeout=300s
kubectl -n argocd rollout status deployment/argocd-repo-server --timeout=300s
kubectl -n argocd rollout status deployment/argocd-applicationset-controller --timeout=300s
kubectl -n argocd rollout status statefulset/argocd-application-controller --timeout=300s

echo "Applying app-of-apps root Application"
kubectl apply -f "${APP_OF_APPS}"

echo "Bootstrap complete."
echo "Argo CD should now reconcile applications/apps and generate environment Applications."
echo "Check status with: kubectl -n argocd get applications,applicationsets"

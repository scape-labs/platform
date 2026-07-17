#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# Vault Initialization Script
# Run ONCE after Vault is deployed by ArgoCD for the first time.
#
# Prerequisites:
#   - kubectl access to the operations cluster
#   - vault-0 pod running in namespace vault
#   - External Secrets Operator deployed
# =============================================================================

VAULT_NAMESPACE="vault"
VAULT_POD="vault-0"
ESO_NAMESPACE="external-secrets"
ESO_SA="external-secrets"

echo "=== Step 1: Initialize Vault ==="
kubectl exec -n ${VAULT_NAMESPACE} ${VAULT_POD} -- \
  vault operator init \
    -key-shares=1 \
    -key-threshold=1 \
    -format=json > vault-init-keys.json

VAULT_UNSEAL_KEY=$(jq -r '.unseal_keys_b64[0]' vault-init-keys.json)
VAULT_ROOT_TOKEN=$(jq -r '.root_token' vault-init-keys.json)

echo "=== Step 2: Unseal Vault ==="
kubectl exec -n ${VAULT_NAMESPACE} ${VAULT_POD} -- \
  vault operator unseal "${VAULT_UNSEAL_KEY}"

echo "=== Step 3: Login ==="
kubectl exec -n ${VAULT_NAMESPACE} ${VAULT_POD} -- \
  vault login "${VAULT_ROOT_TOKEN}"

echo "=== Step 4: Enable KV v2 secrets engine ==="
kubectl exec -n ${VAULT_NAMESPACE} ${VAULT_POD} -- \
  vault secrets enable -path=secret -version=2 kv

echo "=== Step 5: Enable Kubernetes auth ==="
kubectl exec -n ${VAULT_NAMESPACE} ${VAULT_POD} -- \
  vault auth enable kubernetes

echo "=== Step 6: Configure Kubernetes auth ==="
kubectl exec -n ${VAULT_NAMESPACE} ${VAULT_POD} -- \
  vault write auth/kubernetes/config \
    kubernetes_host="https://kubernetes.default.svc.cluster.local:443"

echo "=== Step 7: Create ESO policy ==="
kubectl exec -n ${VAULT_NAMESPACE} ${VAULT_POD} -- sh -c '
vault policy write external-secrets - <<POLICY
path "secret/data/clusters/*" {
  capabilities = ["read"]
}
path "secret/data/argocd/*" {
  capabilities = ["read"]
}
path "secret/metadata/clusters/*" {
  capabilities = ["read", "list"]
}
path "secret/metadata/argocd/*" {
  capabilities = ["read", "list"]
}
POLICY
'

echo "=== Step 8: Create Kubernetes auth role for ESO ==="
kubectl exec -n ${VAULT_NAMESPACE} ${VAULT_POD} -- \
  vault write auth/kubernetes/role/external-secrets \
    bound_service_account_names=${ESO_SA} \
    bound_service_account_namespaces=${ESO_NAMESPACE} \
    policies=external-secrets \
    ttl=1h

echo "=== Step 9: Write production cluster credentials ==="
echo ""
echo "Provide base64-encoded certificate data from the production kubeconfig."
echo "These are the values from certificate-authority-data, client-certificate-data,"
echo "and client-key-data in ~/.kube/config.scape-labs"
echo ""

read -rp "CA certificate (base64): " CA_DATA
read -rp "Client certificate (base64): " CERT_DATA
read -rp "Client key (base64): " KEY_DATA

kubectl exec -n ${VAULT_NAMESPACE} ${VAULT_POD} -- \
  vault kv put secret/clusters/production \
    ca="${CA_DATA}" \
    cert="${CERT_DATA}" \
    key="${KEY_DATA}"

echo ""
echo "=== Vault initialization complete ==="
echo ""
echo "IMPORTANT: Save vault-init-keys.json securely and delete from disk."
echo "The unseal key is required every time Vault restarts."
echo ""
echo "Verify:"
echo "  kubectl get externalsecret -n argocd cluster-production"
echo "  kubectl get secret -n argocd cluster-production"

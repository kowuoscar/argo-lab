#!/usr/bin/env bash
set -euo pipefail

VM_NAME=argo-lab
KUBECONFIG_FILE="$HOME/.kube/argo-lab.yaml"

# 1. VM + k3s (idempotent : ne relance pas si la VM existe déjà)
if ! multipass info "$VM_NAME" >/dev/null 2>&1; then
  multipass launch 24.04 --name "$VM_NAME" --cpus 2 --memory 4G --disk 20G
fi
if ! multipass exec "$VM_NAME" -- test -f /etc/rancher/k3s/k3s.yaml; then
  multipass exec "$VM_NAME" -- bash -c 'curl -sfL https://get.k3s.io | sh -'
fi

# 2. kubeconfig dédié (ne touche pas ~/.kube/config)
# exit : après k3s, la VM a plusieurs IPv4 (flannel, cni0) ; on garde la première
IP=$(multipass info "$VM_NAME" | awk '/IPv4/{print $2; exit}')
mkdir -p "$HOME/.kube"
multipass exec "$VM_NAME" -- sudo cat /etc/rancher/k3s/k3s.yaml \
  | sed "s/127.0.0.1/$IP/" > "$KUBECONFIG_FILE"
chmod 600 "$KUBECONFIG_FILE"
export KUBECONFIG="$KUBECONFIG_FILE"
kubectl wait --for=condition=Ready node --all --timeout=120s
kubectl get nodes

# 3. Argo CD (doc getting_started ; --server-side car le CRD ApplicationSet dépasse 262 KB)
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.4/manifests/install.yaml
command -v argocd >/dev/null || brew install argocd

echo
echo "Pour utiliser le cluster dans ton shell :"
echo "  export KUBECONFIG=$KUBECONFIG_FILE"
